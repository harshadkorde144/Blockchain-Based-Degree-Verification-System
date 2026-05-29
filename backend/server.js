import express from "express";
import { ethers } from "ethers";
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
import PDFDocument from "pdfkit";
import QRCode from "qrcode";
import mongoose from "mongoose";
import jwt from "jsonwebtoken";
import { spawn } from "child_process";
import dotenv from "dotenv";
import http from "http";
import { Server as SocketIOServer } from "socket.io";
import multer from "multer";

import ipfsService from "./services/ipfsService.js";
import fraudService from "./services/fraudDetectionService.js";
import blockchainEvents from "./services/blockchainEventService.js";
import authRoutes from "./routes/authRoutes.js";

dotenv.config({ path: path.join(path.dirname(fileURLToPath(import.meta.url)), "..", ".env") });

// ── Filter ethers.js warnings
const FILTER = "JsonRpcProvider failed";
const _log = console.log.bind(console);
const _warn = console.warn.bind(console);
const _err = console.error.bind(console);
const _out = process.stdout.write.bind(process.stdout);
const _errW = process.stderr.write.bind(process.stderr);

console.log = (...a) => { if (a[0]?.includes?.(FILTER)) return; _log(...a); };
console.warn = (...a) => { if (a[0]?.includes?.(FILTER)) return; _warn(...a); };
console.error = (...a) => { if (a[0]?.includes?.(FILTER)) return; _err(...a); };
process.stdout.write = (d, ...a) => { if (typeof d === "string" && d.includes(FILTER)) return true; return _out(d, ...a); };
process.stderr.write = (d, ...a) => { if (typeof d === "string" && d.includes(FILTER)) return true; return _errW(d, ...a); };

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const JWT_SECRET = process.env.JWT_SECRET || "supersecretkey";
const QR_SECRET = process.env.QR_SECRET || JWT_SECRET;
const QR_ISSUER = "blockverify";
const QR_EXPIRY = "10y";
const MONGO_URI = process.env.MONGO_URI || "mongodb://127.0.0.1:27017/blockverify";
const PRIVATE_KEY = process.env.ISSUER_PK ?? "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";
const SEPOLIA_RPC = process.env.SEPOLIA_RPC_URL;
const USE_SEPOLIA = !!SEPOLIA_RPC;
const RPC_URL = USE_SEPOLIA ? SEPOLIA_RPC : "http://127.0.0.1:8545";

const contractJsonPath = path.join(__dirname, "..", "artifacts", "contracts", "Certificate.sol", "Certificate.json");
const addrFile = path.join(__dirname, ".deployedAddress");
const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: 10 * 1024 * 1024 },

    fileFilter: (req, file, cb) => {
        const allowed = [
            "image/jpeg",
            "image/png",
            "image/tiff",
            "application/pdf"
        ];

        cb(null, allowed.includes(file.mimetype));
    },
});
// ----------------- Auth Middleware -----------------
const authMiddleware = (req, res, next) => {
    const authHeader = req.headers["authorization"];
    if (!authHeader) return res.status(401).json({ success: false, message: "No token provided" });
    const token = authHeader.split(" ")[1];
    try {
        const decoded = jwt.verify(token, JWT_SECRET);
        req.user = decoded;
        next();
    } catch (err) {
        return res.status(401).json({ success: false, message: "Invalid token" });
    }
};

// ----------------- Express App -----------------
const app = express();
const httpServer = http.createServer(app);

const io = new SocketIOServer(httpServer, {
    cors: {
        origin: "*",
        methods: ["GET", "POST"]
    }
});

io.on("connection", (socket) => {
    socket.emit(
        "blockchain:history",
        blockchainEvents.getRecentEvents(20)
    );
});
app.use(express.json());
app.use("/api/auth", authRoutes);

const publicDir = path.join(__dirname, "public");
app.get("/", (req, res) => res.sendFile(path.join(publicDir, "index.html")));
app.use(express.static(publicDir));

const certDir = path.join(__dirname, "certificates");
if (!fs.existsSync(certDir)) fs.mkdirSync(certDir, { recursive: true });
app.use("/certificates", express.static(certDir));



const certSchema = new mongoose.Schema({
    filename: String,
    studentName: String,
    courseName: String,
    hash: String,
    txHash: String,
    pdf: String,
    verified: { type: Boolean, default: false },
    issuedBy: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
    issuedByName: String,
    signedQRToken: String,
    verifyUrl: String,
    qrDataUrl: String,
    issuedAt: Date,
    createdAt: { type: Date, default: Date.now },

    
    ipfsCID: { type: String, default: null },
    ipfsGateways: { type: [String], default: [] },

    // ✅ PHASE 3 REVOCATION
    revoked: { type: Boolean, default: false },
    revokedAt: { type: Date, default: null },
    revokedReason: { type: String, default: null },
    revokeTxHash: { type: String, default: null }
}, { collection: "certificates" });

const CertModel = mongoose.models.Certificate || mongoose.model("Certificate", certSchema);

// ----------------- Contract Instance -----------------
let contract = null;
async function generateSignedQR(certData, baseUrl) {
    const payload = {
        hash: certData.hash,
        studentName: certData.studentName,
        courseName: certData.courseName,
        issuedBy: certData.issuedBy,       // institution username
        issuedByName: certData.issuedByName,
        issuedAt: certData.issuedAt || new Date().toISOString(),
        iss: QR_ISSUER,
        // NOTE: 'hash' is the primary trust anchor — it must match blockchain
        // The signature proves this QR was generated by THIS server, not cloned
    };

    const signedToken = jwt.sign(payload, QR_SECRET, {
        algorithm: "HS256",
        expiresIn: QR_EXPIRY,
    });

    const verifyUrl = `${baseUrl}/student.html?qr=${signedToken}`;

    const qrDataUrl = await QRCode.toDataURL(verifyUrl, {
        errorCorrectionLevel: "H", // High — survives up to 30% damage (important for printed certs)
        margin: 2,
        width: 300,
        color: {
            dark: "#1a1a2e",
            light: "#ffffff",
        },
    });

    return { qrDataUrl, signedToken, verifyUrl };
}

// ─────────────────────────────────────────────
// HELPER: Verify a signed QR token
// ─────────────────────────────────────────────
function verifyQRToken(token) {
    try {
        const decoded = jwt.verify(token, QR_SECRET, {
            algorithms: ["HS256"],
            issuer: QR_ISSUER,
        });
        return { valid: true, payload: decoded };
    } catch (err) {
        if (err.name === "TokenExpiredError") {
            return { valid: false, reason: "QR code has expired" };
        }
        if (err.name === "JsonWebTokenError") {
            return { valid: false, reason: "QR signature invalid — possible forgery" };
        }
        return { valid: false, reason: "QR verification failed" };
    }
}

// Auto: MongoDB Start
async function startMongoDB() {
    try {
        await mongoose.connect(MONGO_URI, { serverSelectionTimeoutMS: 2000 });
        console.log("✅ MongoDB connected!");
        return;
    } catch { }

    console.log("🗄️ MongoDB start ho raha hai...");
    const mongod = spawn("mongod", [], {
        stdio: "pipe", shell: true, detached: false,
    });
    mongod.stdout.on("data", d => {
        if (d.toString().includes("Waiting for connections"))
            console.log("✅ MongoDB ready!");
    });
    mongod.on("error", err => console.error("MongoDB error:", err));

    for (let i = 0; i < 30; i++) {
        await new Promise(r => setTimeout(r, 1000));
        try {
            await mongoose.connect(MONGO_URI, { serverSelectionTimeoutMS: 1000 });
            console.log("✅ MongoDB connected!");
            return;
        } catch { }
    }
    throw new Error("❌ MongoDB start nahi hua!");
}
// ----------------- Auto: Hardhat Start -----------------
async function startHardhatNode() {
    if (USE_SEPOLIA) {
        console.log("🌐 Sepolia Testnet use ho raha hai — Hardhat skip!");
        return;
    }

    // Pehle se warnings suppress karo
    const originalError = console.error;
    console.error = () => { };

    // Already running check
    try {
        const p = new ethers.JsonRpcProvider("http://127.0.0.1:8545");
        await p.getBlockNumber();
        console.error = originalError;
        console.log("✅ Hardhat already running!");
        return;
    } catch { }

    console.log("🔗 Hardhat node start ho raha hai...");
    const rootDir = path.join(__dirname, "..");

    const hardhat = spawn("npx", ["hardhat", "node"], {
        cwd: rootDir,
        stdio: "pipe",
        shell: true,
        detached: false,
    });
    hardhat.on("error", (err) => {
        console.error = originalError;
        console.error("❌ Hardhat error:", err);
    });

    // Max 60 seconds wait
    for (let i = 0; i < 60; i++) {
        await new Promise(r => setTimeout(r, 1000));
        try {
            const p = new ethers.JsonRpcProvider("http://127.0.0.1:8545");
            await p.getBlockNumber();
            console.error = originalError;
            console.log("✅ Hardhat ready!");
            return;
        } catch { }
    }

    console.error = originalError;
    throw new Error("❌ Hardhat 60 seconds mein start nahi hua!");
}

// ----------------- Auto: Compile + Deploy -----------------
async function autoDeployContract() {
    const rootDir = path.join(__dirname, "..");

    if (!fs.existsSync(contractJsonPath)) {
        console.log("⚙️  Contracts compile ho rahe hain...");
        await new Promise((resolve, reject) => {
            const compile = spawn("npx", ["hardhat", "compile"], {
                cwd: rootDir,
                stdio: "inherit",
                shell: true,
            });
            compile.on("close", code =>
                code === 0 ? resolve() : reject(new Error("❌ Compile failed!"))
            );
        });
    }

    const tempProvider = new ethers.JsonRpcProvider(RPC_URL);
    const tempSigner = new ethers.Wallet(PRIVATE_KEY, tempProvider);
    const tempJson = JSON.parse(fs.readFileSync(contractJsonPath, "utf8"));

    if (fs.existsSync(addrFile)) {
        const savedAddr = fs.readFileSync(addrFile, "utf8").trim();
        const code = await tempProvider.getCode(savedAddr);
        if (code !== "0x") {
            console.log("✅ Contract already deployed:", savedAddr);
            return savedAddr;
        }
        console.log("⚠️  Saved address pe contract nahi mila, dobara deploy...");
    }

    console.log(USE_SEPOLIA
        ? "📦 Sepolia pe Contract deploy ho raha hai... (thoda time lagega)"
        : "📦 Localhost pe Contract deploy ho raha hai..."
    );

    const factory = new ethers.ContractFactory(tempJson.abi, tempJson.bytecode, tempSigner);
    const deployed = await factory.deploy();
    await deployed.waitForDeployment();
    const address = await deployed.getAddress();

    fs.writeFileSync(addrFile, address);
    console.log("✅ Contract deployed:", address);
    if (USE_SEPOLIA) {
        console.log(`🔍 Etherscan: https://sepolia.etherscan.io/address/${address}`);
    }
    return address;
}

// ----------------- Routes -----------------

// 👉 ISSUE CERTIFICATE
app.post("/api/certificate/issue", authMiddleware, async (req, res) => {
    try {
        if (req.user.role !== "issuer") {
            return res.status(403).json({ success: false, message: "Only issuer can issue certificates" });
        }

        const { filename, studentName, courseName, hash } = req.body;
        if (!filename || !studentName || !courseName || !hash) {
            return res.status(400).json({ success: false, message: "All fields are required" });
        }

        const tx = await contract.issueCertificate(hash, filename);
        await tx.wait();

        

        // QR Code
        const BASE_URL = process.env.BASE_URL || `http://localhost:${PORT}`;

        const certData = {
            hash,
            studentName,
            courseName,
            issuedBy: req.user.username,
            issuedByName: req.user.username,
            issuedAt: new Date().toISOString(),
        };

        const { qrDataUrl, signedToken, verifyUrl } =
            await generateSignedQR(certData, BASE_URL);

      
        const cert = new CertModel({
            filename,
            studentName,
            courseName,
            hash,
            txHash: tx.hash,
            pdf: `/certificates/${hash}.pdf`,
            verified: false,
            issuedBy: req.user.id,
            issuedByName: req.user.username,

            signedQRToken: signedToken,
            verifyUrl,
            qrDataUrl,
            issuedAt: new Date()
        });
       
        await cert.save();
        // ✅ LIVE SOCKET EVENT EMIT
        io.emit("blockchain:event", {
            event: "CertificateIssued",
            hash,
            student: studentName,
            issuedBy: req.user.username,
            txHash: tx.hash,
            timestamp: new Date().toISOString()
        });
        // PDF
        // PDF Generation
        const pdfPath = path.join(certDir, `${hash}.pdf`);
        const doc = new PDFDocument({ size: 'A4', margin: 0 });
        const pdfStream = fs.createWriteStream(pdfPath);
        doc.pipe(pdfStream);

        const W = 595.28, H = 841.89;

        // ── Background
        doc.rect(0, 0, W, H).fill('#0f172a');

        // ── Gold border outer
        doc.rect(20, 20, W - 40, H - 40).lineWidth(3).stroke('#d4af37');
        // ── Gold border inner
        doc.rect(28, 28, W - 56, H - 56).lineWidth(1).stroke('#d4af37');

        // ── Top accent bar
        doc.rect(20, 20, W - 40, 8).fill('#d4af37');
        // ── Bottom accent bar
        doc.rect(20, H - 28, W - 40, 8).fill('#d4af37');

        // ── Header background strip
        doc.rect(28, 28, W - 56, 110).fill('#1e3a6b');

        // ── Logo circle
        doc.circle(W / 2, 83, 38).fill('#d4af37');
        doc.circle(W / 2, 83, 32).fill('#1e3a6b');
        doc.fontSize(22).fillColor('#d4af37').font('Helvetica-Bold')
            .text('BV', W / 2 - 14, 72);

        // ── Portal name
        doc.fontSize(11).fillColor('#93c5fd').font('Helvetica')
            .text('NATIONAL CERTIFICATE VERIFICATION PORTAL', 0, 140, { align: 'center' });

        // ── Decorative line
        doc.moveTo(80, 160).lineTo(W - 80, 160).lineWidth(0.5).stroke('#d4af37');

        // ── Certificate of Achievement
        doc.fontSize(28).fillColor('#d4af37').font('Helvetica-Bold')
            .text('Certificate of Achievement', 0, 175, { align: 'center' });

        // ── Subtext
        doc.fontSize(11).fillColor('#94a3b8').font('Helvetica')
            .text('This is to certify that', 0, 215, { align: 'center' });

        // ── Student Name box
        doc.rect(100, 235, W - 200, 50).fill('#1e293b').stroke('#d4af37');
        doc.fontSize(22).fillColor('#f1f5f9').font('Helvetica-Bold')
            .text(studentName, 100, 251, { width: W - 200, align: 'center' });

        // ── Has successfully completed
        doc.fontSize(11).fillColor('#94a3b8').font('Helvetica')
            .text('has successfully completed the course / degree program', 0, 302, { align: 'center' });

        // ── Course Name box
        doc.rect(120, 322, W - 240, 44).fill('#1e3a6b').stroke('#3b82f6');
        doc.fontSize(18).fillColor('#93c5fd').font('Helvetica-Bold')
            .text(courseName, 120, 336, { width: W - 240, align: 'center' });

        // ── Divider
        doc.moveTo(80, 382).lineTo(W - 80, 382).lineWidth(0.5).stroke('#334155');

        // ── Details grid
        const col1 = 60, col2 = W / 2 + 10;
        const rowY = 400;

        // University
        doc.fontSize(8).fillColor('#64748b').font('Helvetica')
            .text('ISSUED BY UNIVERSITY', col1, rowY);
        doc.fontSize(11).fillColor('#e2e8f0').font('Helvetica-Bold')
            .text(req.user.username || 'BlockVerify', col1, rowY + 14);

        // Issue Date
        doc.fontSize(8).fillColor('#64748b').font('Helvetica')
            .text('ISSUE DATE', col2, rowY);
        doc.fontSize(11).fillColor('#e2e8f0').font('Helvetica-Bold')
            .text(new Date().toLocaleDateString('en-IN'), col2, rowY + 14);

        // Hash
        doc.fontSize(8).fillColor('#64748b').font('Helvetica')
            .text('CERTIFICATE HASH', col1, rowY + 44);
        doc.fontSize(7.5).fillColor('#94a3b8').font('Helvetica')
            .text(hash, col1, rowY + 58, { width: W - 120 });

        // Tx Hash
        doc.fontSize(8).fillColor('#64748b').font('Helvetica')
            .text('BLOCKCHAIN TRANSACTION HASH', col1, rowY + 84);
        doc.fontSize(7.5).fillColor('#94a3b8').font('Helvetica')
            .text(tx.hash, col1, rowY + 98, { width: W - 120 });

        // ── Divider
        doc.moveTo(80, rowY + 122).lineTo(W - 80, rowY + 122).lineWidth(0.5).stroke('#334155');

        // ── QR Code section
        const qrBuffer = Buffer.from(qrDataUrl.split(",")[1], "base64");
        doc.fontSize(8).fillColor('#64748b').font('Helvetica')
            .text('SCAN QR CODE TO VERIFY AUTHENTICITY', 0, rowY + 135, { align: 'center' });
        doc.image(qrBuffer, W / 2 - 55, rowY + 152, { width: 110, height: 110 });

        // ── QR label
        doc.fontSize(8).fillColor('#475569').font('Helvetica')
            .text('Powered by Ethereum Blockchain', 0, rowY + 268, { align: 'center' });

        // ── Bottom seal
        doc.circle(W / 2, H - 80, 30).fill('#1e3a6b').stroke('#d4af37');
        doc.fontSize(7).fillColor('#d4af37').font('Helvetica-Bold')
            .text('VERIFIED', W / 2 - 15, H - 87)
            .text('OFFICIAL', W / 2 - 14, H - 78);

        // ── Footer
        doc.fontSize(8).fillColor('#475569').font('Helvetica')
            .text('blockverify.gov.in | helpdesk@blockverify.gov.in | 1800-XXX-XXXX', 0, H - 50, { align: 'center' });

        doc.end();

        await new Promise((resolve, reject) => {
            pdfStream.on("finish", resolve);
            pdfStream.on("error", reject);
        });
        // ✅ PHASE 2 — NON-BLOCKING IPFS UPLOAD
        (async () => {

            try {

                const pdfBuffer = fs.readFileSync(pdfPath);

                const ipfsResult =
                    await ipfsService.uploadToIPFS(
                        pdfBuffer,
                        `${hash}.pdf`,
                        {
                            studentName,
                            courseName
                        }
                    );

                if (ipfsResult && ipfsResult.cid) {

                    await CertModel.findOneAndUpdate(
                        { hash },
                        {
                            ipfsCID: ipfsResult.cid,
                            ipfsGateways: ipfsResult.gateways || []
                        }
                    );

                    console.log(
                        `[IPFS] Uploaded ${hash} -> ${ipfsResult.cid}`
                    );
                }

            } catch (ipfsErr) {

                console.warn(
                    "[IPFS] Upload failed:",
                    ipfsErr.message
                );

            }

        })();
        res.json({
            success: true,
            message: "Certificate issued!",

            hash,
            txHash: tx.hash,

            pdf: `/certificates/${hash}.pdf`,

            // ✅ NEW
            qrDataUrl,
            verifyUrl,

            certificate: {
                studentName,
                courseName,
            },

            etherscan: USE_SEPOLIA
                ? `https://sepolia.etherscan.io/tx/${tx.hash}`
                : null
        });
    } catch (error) {
        console.error("[ISSUE ERROR]", error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// 👉 VERIFY CERTIFICATE (public)
app.get("/api/certificate/verify/:hash", async (req, res) => {
    try {
        const hash = req.params.hash;
        const certInDB = await CertModel.findOne({ hash });

        const certOnChain = await contract.certificates(hash);

        // ✅ NEW REVOCATION CHECK
        if (certOnChain.revoked) {
            return res.json({
                valid: false,
                revoked: true,
                message: "This certificate has been revoked."
            });
        }

        if (certOnChain.issued && certInDB) {

            if (!certInDB.verified) {
                certInDB.verified = true;
                await certInDB.save();
            }

            res.json({
                valid: true,

                // ✅ IPFS
                ipfsCID: certInDB.ipfsCID || null,
                ipfsGateways: certInDB.ipfsGateways || [],

                // ✅ REVOCATION META
                revoked: false,
                revokedAt: null,
                revokedReason: null,
                revokeTxHash: null,

                certificate: certInDB,
                pdf: `/certificates/${hash}.pdf`,
                etherscan: USE_SEPOLIA
                    ? `https://sepolia.etherscan.io/tx/${certInDB.txHash}`
                    : null
            });

        } else {

            res.json({ valid: false });

        }

    } catch (error) {

        console.error("[VERIFY ERROR]", error);

        res.status(500).json({
            valid: false,
            error: error.message
        });

    }
});
app.post("/api/certificate/verify-qr", async (req, res) => {
    try {
        const { qrToken } = req.body;
        if (!qrToken) {
            return res.status(400).json({ valid: false, error: "No QR token provided" });
        }

        // Step 1: Verify JWT signature (anti-clone check)
        const qrResult = verifyQRToken(qrToken);
        if (!qrResult.valid) {
            return res.status(200).json({
                valid: false,
                tampered: true,
                error: qrResult.reason,
                message: "⚠️ This QR code has been tampered with or cloned.",
            });
        }

        const { hash } = qrResult.payload;

        // Step 2: Verify on blockchain (same as existing verify/:hash logic)
        let onChain = false;
        let chainData = null;
        try {
            chainData = await contract.certificates(hash);
            onChain = chainData.issued;
        } catch (chainErr) {
            console.error("Chain lookup failed:", chainErr);
        }

        // Step 3: Check MongoDB
        const certInDB = await CertModel.findOne({ hash });

        if (!onChain || !certInDB) {
            return res.json({
                valid: false,
                tampered: false,
                qrSignatureValid: true,   // QR was genuine, but cert not found
                error: "Certificate not found on blockchain or database",
            });
        }

        // Step 4: Cross-check QR payload vs DB (detect data mismatch)
        const payloadMatchesDB =
            qrResult.payload.studentName?.trim().toLowerCase() ===
            certInDB.studentName?.trim().toLowerCase() &&

            qrResult.payload.courseName?.trim().toLowerCase() ===
            certInDB.courseName?.trim().toLowerCase();

        // if (!payloadMatchesDB) {
        //     return res.json({
        //         valid: false,
        //         tampered: true,
        //         qrSignatureValid: true,
        //         error: "QR payload data does not match issued certificate — possible manipulation",
        //     });
        // }

        // All checks passed
        certInDB.verified = true;
        await certInDB.save();

        res.json({
            valid: true,
            tampered: false,
            qrSignatureValid: true,
            onChain: true,
            certificate: {
                studentName: certInDB.studentName,
                courseName: certInDB.courseName,
                issuedBy: certInDB.issuedByName,
                issuedAt: certInDB.issuedAt,
                txHash: certInDB.txHash,
                hash: certInDB.hash,
                filename: certInDB.filename,
                verifiedAt: new Date().toISOString(),
            },
        });
    } catch (err) {
        console.error("QR verify error:", err);
        res.status(500).json({ valid: false, error: err.message });
    }
});

// 👉 CERTIFICATE STATS (university-wise filter)
app.get("/api/certificate/stats", authMiddleware, async (req, res) => {
    try {
        const filter = req.user.role === "superadmin"
            ? {}
            : { issuedBy: req.user.id };

        const totalCertificates = await CertModel.countDocuments(filter);
        const verifiedCertificates = await CertModel.countDocuments({ ...filter, verified: true });
        const pendingRequests = totalCertificates - verifiedCertificates;

        res.json({ success: true, totalCertificates, verifiedCertificates, pendingRequests });
    } catch (error) {
        console.error("[STATS ERROR]", error);
        res.status(500).json({ success: false, message: "Failed to load stats" });
    }
});

// 👉 LIST CERTIFICATES (university-wise filter)
app.get("/api/certificate/list", authMiddleware, async (req, res) => {
    try {
        const filter = req.user.role === "superadmin"
            ? {}
            : { issuedBy: req.user.id };

        const certs = await CertModel.find(filter).sort({ createdAt: -1 }).limit(50);
        res.json({ success: true, certificates: certs });
    } catch (error) {
        console.error("[LIST ERROR]", error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// 👉 PUBLIC STATS (index.html ke liye — no auth)
app.get("/api/certificate/public-stats", async (req, res) => {
    try {
        const totalCertificates = await CertModel.countDocuments();
        const verifiedCertificates = await CertModel.countDocuments({ verified: true });
        res.json({ success: true, totalCertificates, verifiedCertificates });
    } catch (error) {
        res.status(500).json({ success: false });
    }
});
// ✅ PHASE 2 — FRAUD DETECTION
app.post(
    "/api/certificate/fraud-check",

    authMiddleware,

    upload.single("file"),

    async (req, res) => {

        try {

            if (!req.file) {

                return res.status(400).json({
                    error: "No file uploaded"
                });

            }

            const { hash } = req.body;

            let certRecord = null;

            if (hash) {

                certRecord =
                    await CertModel.findOne({ hash });

                if (!certRecord) {

                    return res.status(404).json({
                        error: "Certificate not found"
                    });

                }
            }

            const analysis =
                await fraudService.analyzeCertificate(
                    req.file.buffer,
                    certRecord
                );

            return res.json({
                success: true,
                hash: hash || null,
                fraudAnalysis: analysis
            });

        } catch (err) {

            console.error(
                "[FraudCheck]",
                err
            );

            return res.status(500).json({
                error: "Fraud analysis failed",
                detail: err.message
            });

        }

    }
);
// ─── PHASE 3: Certificate Revocation ─────────────────────────────────────
app.post("/api/certificate/revoke", authMiddleware, async (req, res) => {

    try {

        const { hash, reason } = req.body;

        if (!hash) {

            return res.status(400).json({
                error: "Hash is required."
            });

        }

        // 1. Verify cert exists
        const cert = await CertModel.findOne({ hash });

        if (!cert) {

            return res.status(404).json({
                error: "Certificate not found."
            });

        }

        // Already revoked
        if (cert.revoked) {

            return res.status(409).json({
                error: "Certificate is already revoked.",
                revokedAt: cert.revokedAt,
                revokedReason: cert.revokedReason
            });

        }

        // 2. Blockchain revoke
        const revokeReason =
            reason?.trim() || "Revoked by issuer";

        const tx =
            await contract.revokeCertificate(
                hash,
                revokeReason
            );

        const receipt = await tx.wait();

        const revokeTxHash =
            receipt.hash ??
            receipt.transactionHash;

        // 3. Update MongoDB
        const revokedAt = new Date();

        await CertModel.findOneAndUpdate(
            { hash },
            {
                revoked: true,
                revokedAt,
                revokedReason: revokeReason,
                revokeTxHash
            }
        );

        // 4. LIVE SOCKET EVENT
        io.emit("blockchain:event", {

            event: "CertificateRevoked",

            hash,

            student: cert.studentName,

            issuedBy: cert.issuedBy,

            reason: revokeReason,

            txHash: revokeTxHash,

            timestamp: revokedAt.toISOString()

        });

        return res.json({

            success: true,

            hash,

            revokeTxHash,

            revokedAt: revokedAt.toISOString(),

            revokedReason: revokeReason,

            student: cert.studentName,

            course: cert.courseName

        });

    } catch (err) {

        console.error("[Revoke]", err.message);

        return res.status(500).json({

            error: "Revocation failed.",

            detail: err.message

        });

    }

});
// ─── END PHASE 3: Revocation ──────────────────────────────────────────────
// ----------------- Start Server -----------------
const PORT = process.env.PORT || 5001;

async function startAll() {
    try {
        console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
        console.log("🚀 BlockVerify starting...");
        console.log(`🌐 Network: ${USE_SEPOLIA ? "Sepolia Testnet" : "Localhost (Hardhat)"}`);
        console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");

        await startMongoDB();   // ← MongoDB auto-start
        await startHardhatNode();

        const deployedAddress = await autoDeployContract();

        const finalJson = JSON.parse(fs.readFileSync(contractJsonPath, "utf8"));
        const provider = new ethers.JsonRpcProvider(RPC_URL);
        const signer = new ethers.Wallet(PRIVATE_KEY, provider);
        contract = new ethers.Contract(deployedAddress, finalJson.abi, signer);
blockchainEvents.initEventListener(contract, provider, io);

blockchainEvents
    .loadHistoricalEvents(10000)
    .catch(console.error);
        httpServer.listen(PORT, () => {
            console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
            console.log(`✅ Server:    http://localhost:${PORT}`);
            console.log(`✅ Contract:  ${deployedAddress}`);
            console.log(`✅ MongoDB:   ${MONGO_URI}`);
            console.log(`✅ Website:   http://localhost:${PORT}`);

            if (USE_SEPOLIA) {
                console.log(
                    `✅ Etherscan: https://sepolia.etherscan.io/address/${deployedAddress}`
                );
            }

            console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
        });

    } catch (err) {
        console.error("❌ Startup failed:", err.message);
        process.exit(1);
    }
}
// 👉 PUBLIC STATS — index.html ke liye (no auth needed)
app.get("/api/public/stats", async (req, res) => {
    try {
        const totalCertificates = await CertModel.countDocuments();
        const verifiedCertificates = await CertModel.countDocuments({ verified: true });
        const fakeCertificates = 0; // blockchain pe fake ho nahi sakta
        const verificationAccuracy = totalCertificates > 0
            ? ((verifiedCertificates / totalCertificates) * 100).toFixed(1)
            : 100.0;

        // Universities count
        const User = mongoose.models.User || mongoose.model("User",
            new mongoose.Schema({ username: String, role: String }, { collection: "users" })
        );
        const totalInstitutions = await User.countDocuments({ role: "issuer" });

        const networkName = USE_SEPOLIA ? "sepolia" : "local";

        res.json({
            success: true,
            totalCertificates,
            verifiedCertificates,
            totalInstitutions,
            verificationAccuracy,
            fakeCertificates,

            // Phase 4
            contractAddress: contract?.target ?? contract?.address ?? null,
            network: networkName
        });
    } catch (error) {
        console.error("[PUBLIC STATS ERROR]", error);
        res.status(500).json({ success: false });
    }
});
// 👉 ANNOUNCEMENTS — ticker ke liye
app.get("/api/announcements", async (req, res) => {
    res.json({ success: true, announcements: [] }); // DB se baad mein add kar sakte ho
});
app.get("/api/events/recent", (req, res) => {

    const limit = Math.min(
        parseInt(req.query.limit) || 20,
        50
    );

    res.json({
        events: blockchainEvents.getRecentEvents(limit)
    });

});
startAll();