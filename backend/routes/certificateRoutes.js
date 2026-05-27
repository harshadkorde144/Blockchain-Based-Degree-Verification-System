import express from "express";
import Certificate from "../models/Certificate.js";
import { ethers } from "ethers";
import fs from "fs";
import path from "path";
import { generateCertificate } from "./pdfGenerator.js";

const router = express.Router();

// ---- load ABI (adjust path if needed) ----
const __dirname = path.resolve();
const contractJsonPath = path.join(__dirname, "../artifacts/contracts/Certificate.sol/Certificate.json");

if (!fs.existsSync(contractJsonPath)) {
    console.error("ABI file not found at:", contractJsonPath);
    throw new Error("Contract ABI not found — compile & deploy and update path");
}

const contractJson = JSON.parse(fs.readFileSync(contractJsonPath, "utf8"));

// ---- provider / signer ----
const RPC = process.env.HARDHAT_RPC ?? "http://127.0.0.1:8545";
const provider = new ethers.JsonRpcProvider(RPC);
const PRIVATE_KEY = process.env.ISSUER_PK ?? "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";

let signer;
try {
    signer = new ethers.Wallet(PRIVATE_KEY, provider);
} catch (err) {
    console.error("Invalid private key for signer:", err.message);
    throw err;
}

function CONTRACT_ADDR_CORRECTED(addr) {
    if (!addr || typeof addr !== "string" || !addr.match(/^0x[a-fA-F0-9]{40}$/)) {
        console.error("Invalid contract address:", addr);
        throw new Error("Invalid deployed contract address. Set CONTRACT_ADDR (0x...) in env or in file.");
    }
    return addr;
}

const CONTRACT_ADDRESS = process.env.CONTRACT_ADDR ?? "0x5FbDB2315678afecb367f032d93F642f64180aa3";

const contract = new ethers.Contract(
    CONTRACT_ADDR_CORRECTED(CONTRACT_ADDRESS),
    contractJson.abi,
    signer
);

// ---- Issue certificate ----
router.post("/issue", async (req, res) => {
    try {
        const { studentName, courseName, hash } = req.body;

        const timestamp = Date.now();
        const filename = `${studentName.replace(/\s+/g, "_")}_${timestamp}.pdf`;

        const pdfPath = await generateCertificate({ studentName, courseName, filename, hash });

        const tx = await contract.issueCertificate(hash, filename);
        await tx.wait();

        const cert = new Certificate({
            filename,
            hash,
            studentName,
            courseName,
            txHash: tx.hash,
            pdf: `/certificates/${filename}`
        });
        await cert.save();

        return res.json({
            success: true,
            message: "Certificate issued successfully",
            txHash: tx.hash,
            pdf: `/certificates/${filename}`
        });
    } catch (error) {
        console.error("[ISSUE] error:", error);
        return res.status(500).json({ success: false, error: error.message || String(error) });
    }
});

// ---- List latest certs (Admin panel) ----
router.get("/list", async (req, res) => {
    const certs = await Certificate.find().sort({ createdAt: -1 });
    res.json({ success: true, certificates: certs });
});


// ---- Dashboard stats endpoint ----
router.get("/stats", async (req, res) => {
    try {
        const totalCertificates = await Certificate.countDocuments();
        const verifiedCertificates = await Certificate.countDocuments({ txHash: { $exists: true } });
        const pendingRequests = totalCertificates - verifiedCertificates;

        res.json({
            success: true,
            totalCertificates,
            verifiedCertificates,
            pendingRequests
        });
    } catch (err) {
        console.error("[STATS] error:", err);
        res.status(500).json({ success: false, message: err.message });
    }
});

// ---- Verify certificate ----
router.get("/verify/:hash", async (req, res) => {
    try {
        const hash = req.params.hash;

        const blockNumber = await provider.getBlockNumber().catch(e => {
            console.error("[VERIFY] provider failed:", e.message);
            throw new Error("RPC unreachable (" + RPC + ")");
        });

        let certOnChain;
        try {
            certOnChain = await contract.certificates(hash);
        } catch (e) {
            console.error("[VERIFY] contract call failed:", e);
            return res.status(500).json({ valid: false, error: "Contract call failed: " + (e.message || e) });
        }

        const certInDB = await Certificate.findOne({ hash });
        const issuedFlag = (certOnChain && (certOnChain.issued !== undefined)) ? certOnChain.issued : false;

        if (issuedFlag && certInDB) {
            return res.json({ valid: true, certificate: certInDB });
        } else {
            return res.json({
                valid: false,
                reason: {
                    onChain: certOnChain ? { filename: certOnChain.filename ?? null, issued: issuedFlag } : null,
                    inDB: !!certInDB
                }
            });
        }
    } catch (error) {
        console.error("[VERIFY] error:", error);
        return res.status(500).json({ valid: false, error: error.message || String(error) });
    }
});

export default router;



