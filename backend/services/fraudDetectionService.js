// backend/services/fraudDetectionService.js
// OCR + AI-powered certificate fraud detection
// 
// Strategy:
//   1. Tesseract.js  — local OCR (no API key, fully free)
//   2. String match  — compare extracted text vs DB record
//   3. OpenRouter    — free LLM for semantic analysis + confidence scoring
//
// npm install tesseract.js axios sharp pdf-poppler
// (sharp for image preprocessing; pdf-poppler for PDF→image conversion)

import Tesseract from "tesseract.js";
import axios from "axios";
import path from "path";
import fs from "fs";

const OPENROUTER_KEY = process.env.OPENROUTER_API_KEY;
const OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions";
// Free model on OpenRouter (no credits needed):
const FREE_MODEL = "google/gemma-3-4b-it:free";

// ─────────────────────────────────────────────────────────────
// OCR: Extract text from image/PDF buffer
// ─────────────────────────────────────────────────────────────

/**
 * Extract text from an image buffer using Tesseract.js (local, free).
 * @param {Buffer} imageBuffer  PNG/JPEG/TIFF buffer
 * @returns {string} Extracted text
 */
async function extractTextFromImage(imageBuffer) {
    try {
        const { data: { text } } = await Tesseract.recognize(
            imageBuffer,
            "eng",
            {
                // Suppress Tesseract console noise
                logger: () => { },
            }
        );
        return text.trim();
    } catch (err) {
        console.error("[OCR] Tesseract failed:", err.message);
        return "";
    }
}

// ─────────────────────────────────────────────────────────────
// STRING ANALYSIS: Rule-based fraud checks
// ─────────────────────────────────────────────────────────────

/**
 * Normalize text for fuzzy comparison (lowercase, collapse whitespace).
 */
function normalize(str) {
    return (str || "")
        .toLowerCase()
        .replace(/[^a-z0-9\s]/g, " ")
        .replace(/\s+/g, " ")
        .trim();
}

/**
 * Simple word-overlap similarity (0–1).
 * Good enough for name/course matching without ML.
 */
function wordSimilarity(a, b) {
    const wordsA = new Set(normalize(a).split(" ").filter(Boolean));
    const wordsB = new Set(normalize(b).split(" ").filter(Boolean));
    if (wordsA.size === 0 || wordsB.size === 0) return 0;
    const intersection = [...wordsA].filter((w) => wordsB.has(w));
    return intersection.length / Math.max(wordsA.size, wordsB.size);
}

/**
 * Run deterministic fraud checks (no AI needed).
 * @param {string} extractedText  Raw OCR output
 * @param {Object} certRecord     MongoDB certificate record
 * @returns {{ checks, suspicionScore }}
 */
function runRuleBasedChecks(extractedText, certRecord) {
    const checks = [];
    let suspicionScore = 0;

    const text = normalize(extractedText);

    // Allow OCR-only mode when no blockchain record is provided
    if (!certRecord) {
        return {
            checks: [
                {
                    id: "ocr_only",
                    label: "OCR Extraction",
                    passed: true,
                    detail: "No blockchain hash supplied. OCR-only analysis mode.",
                    weight: 0
                }
            ],
            suspicionScore: 0
        };
    }

    // ── Check 1: Student name present ─────────────────────────
    const nameSimilarity = wordSimilarity(certRecord.studentName, text);
    const nameFound = nameSimilarity > 0.6;
    checks.push({
        id: "student_name",
        label: "Student Name Match",
        passed: nameFound,
        detail: nameFound
            ? `"${certRecord.studentName}" found in document`
            : `"${certRecord.studentName}" NOT found — possible name substitution`,
        weight: 40,
    });
    if (!nameFound) suspicionScore += 40;

    // ── Check 2: Course name present ──────────────────────────
    const courseSimilarity = wordSimilarity(certRecord.courseName, text);
    const courseFound = courseSimilarity > 0.5;
    checks.push({
        id: "course_name",
        label: "Course Name Match",
        passed: courseFound,
        detail: courseFound
            ? `"${certRecord.courseName}" found in document`
            : `"${certRecord.courseName}" NOT found — possible course substitution`,
        weight: 35,
    });
    if (!courseFound) suspicionScore += 35;

    // ── Check 3: Institution name present ─────────────────────
    const institutionFound = certRecord.issuedByName
        ? wordSimilarity(certRecord.issuedByName, text) > 0.4
        : true; // skip if not stored
    checks.push({
        id: "institution",
        label: "Institution Name Match",
        passed: institutionFound,
        detail: institutionFound
            ? "Institution name found in document"
            : "Institution name NOT found",
        weight: 15,
    });
    if (!institutionFound) suspicionScore += 15;

    // ── Check 4: No suspicious keywords ───────────────────────
    const suspiciousPatterns = [
        /photoshop/i, /edited/i, /copy\s*of/i, /duplicate/i,
        /not\s*valid/i, /specimen/i, /sample/i, /template/i,
    ];
    const suspiciousFound = suspiciousPatterns.some((p) => p.test(extractedText));
    checks.push({
        id: "suspicious_keywords",
        label: "No Suspicious Keywords",
        passed: !suspiciousFound,
        detail: suspiciousFound
            ? "⚠ Document contains suspicious keywords"
            : "No suspicious keywords detected",
        weight: 10,
    });
    if (suspiciousFound) suspicionScore += 10;

    return { checks, suspicionScore: Math.min(suspicionScore, 100) };
}

// ─────────────────────────────────────────────────────────────
// AI ANALYSIS: OpenRouter LLM for semantic understanding
// ─────────────────────────────────────────────────────────────

/**
 * Use a free LLM to analyze the extracted text for fraud signals.
 * Falls back gracefully if OPENROUTER_API_KEY is not set.
 */
async function runAIAnalysis(extractedText, certRecord) {
    if (!OPENROUTER_KEY) {
        return {
            available: false,
            aiVerdict: null,
            aiReasoning: "AI analysis unavailable (no OPENROUTER_API_KEY)",
        };
    }

    const prompt = `You are a certificate fraud detection system. Analyze this extracted text from a scanned certificate and determine if it matches the expected record.

EXPECTED RECORD:
- Student Name: ${certRecord.studentName}
- Course Name: ${certRecord.courseName}
- Issued By: ${certRecord.issuedByName || "Unknown"}

EXTRACTED TEXT FROM UPLOADED DOCUMENT:
"""
${extractedText.slice(0, 1500)}
"""

Respond ONLY with valid JSON (no markdown, no explanation outside JSON):
{
  "verdict": "AUTHENTIC" | "SUSPICIOUS" | "FRAUDULENT",
  "confidence": 0-100,
  "reasoning": "brief explanation",
  "anomalies": ["list", "of", "specific", "issues"] 
}`;

    try {
        const response = await axios.post(
            OPENROUTER_URL,
            {
                model: FREE_MODEL,
                messages: [{ role: "user", content: prompt }],
                max_tokens: 300,
            },
            {
                headers: {
                    Authorization: `Bearer ${OPENROUTER_KEY}`,
                    "Content-Type": "application/json",
                    "HTTP-Referer": process.env.BASE_URL || "http://localhost:5001",
                    "X-Title": "BlockVerify Fraud Detection",
                },
                timeout: 15000,
            }
        );

        const raw = response.data.choices[0]?.message?.content || "{}";
        // Strip markdown fences if model wrapped JSON
        const clean = raw.replace(/```json|```/g, "").trim();
        const parsed = JSON.parse(clean);

        return {
            available: true,
            aiVerdict: parsed.verdict || "UNKNOWN",
            aiConfidence: parsed.confidence || 0,
            aiReasoning: parsed.reasoning || "",
            aiAnomalies: parsed.anomalies || [],
        };
    } catch (err) {
        console.error("[FraudAI] OpenRouter call failed:", err.message);
        return {
            available: false,
            aiVerdict: null,
            aiReasoning: "AI analysis failed: " + err.message,
        };
    }
}

// ─────────────────────────────────────────────────────────────
// MAIN EXPORT: Full fraud detection pipeline
// ─────────────────────────────────────────────────────────────

/**
 * Run the full fraud detection pipeline on an uploaded file.
 *
 * @param {Buffer} fileBuffer     - The uploaded certificate file bytes
 * @param {Object} certRecord     - MongoDB certificate record to compare against
 * @returns {Object}              - Full fraud report
 */
async function analyzeCertificate(fileBuffer, certRecord) {
    const startTime = Date.now();

    // Step 1: OCR
    const extractedText = await extractTextFromImage(fileBuffer);
    const ocrSuccess = extractedText.length > 20;

    if (!ocrSuccess) {
        return {
            success: false,
            extractedText: "",
            error: "OCR could not extract sufficient text from document",
            fraudScore: 0,
            verdict: "UNREADABLE",
        };
    }

    // Step 2: Rule-based checks
    const { checks, suspicionScore } = runRuleBasedChecks(extractedText, certRecord);

    // Step 3: AI analysis (parallel, non-blocking)
    const aiResult = await runAIAnalysis(extractedText, certRecord);

    // Step 4: Final verdict
    // Weight: 60% rule-based suspicion, 40% AI confidence (if available)
    let finalFraudScore = suspicionScore;
    let verdict = "AUTHENTIC";

    if (aiResult.available && aiResult.aiVerdict) {
        const aiSuspicion =
            aiResult.aiVerdict === "FRAUDULENT" ? aiResult.aiConfidence :
                aiResult.aiVerdict === "SUSPICIOUS" ? aiResult.aiConfidence * 0.5 :
                    0;
        finalFraudScore = Math.round(suspicionScore * 0.6 + aiSuspicion * 0.4);
    }

    if (finalFraudScore >= 60) verdict = "FRAUDULENT";
    else if (finalFraudScore >= 30) verdict = "SUSPICIOUS";
    else verdict = "AUTHENTIC";

    const elapsed = Date.now() - startTime;

    return {
        success: true,
        verdict,                        // "AUTHENTIC" | "SUSPICIOUS" | "FRAUDULENT"
        fraudScore: finalFraudScore, // 0 = clean, 100 = definite fraud
        authenticityScore: 100 - finalFraudScore,
        extractedText: extractedText.slice(0, 500) + (extractedText.length > 500 ? "..." : ""),
        checks,                         // Individual rule check results
        ai: aiResult,                   // AI analysis results
        elapsedMs: elapsed,
    };
}

const fraudService = {
    analyzeCertificate,
    extractTextFromImage
};

export default fraudService;