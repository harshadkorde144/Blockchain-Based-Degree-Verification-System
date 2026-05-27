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
const MONGO_URI = process.env.MONGO_URI || "mongodb://127.0.0.1:27017/blockverify";
const PRIVATE_KEY = process.env.ISSUER_PK ?? "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";
const SEPOLIA_RPC = process.env.SEPOLIA_RPC_URL;
const USE_SEPOLIA = !!SEPOLIA_RPC;
const RPC_URL = USE_SEPOLIA ? SEPOLIA_RPC : "http://127.0.0.1:8545";

const contractJsonPath = path.join(__dirname, "..", "artifacts", "contracts", "Certificate.sol", "Certificate.json");
const addrFile = path.join(__dirname, ".deployedAddress");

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
    createdAt: { type: Date, default: Date.now }
}, { collection: "certificates" });

const CertModel = mongoose.models.Certificate || mongoose.model("Certificate", certSchema);

// ----------------- Contract Instance -----------------
let contract = null;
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

        const cert = new CertModel({
            filename,
            studentName,
            courseName,
            hash,
            txHash: tx.hash,
            pdf: `/certificates/${hash}.pdf`,
            verified: false,
            issuedBy: req.user.id,
            issuedByName: req.user.username
        });
        await cert.save();

        // QR Code
        const verifyURL = `http://localhost:5001/api/certificate/verify/${hash}`;
        const qrDataURL = await QRCode.toDataURL(`${verifyURL}?tx=${tx.hash}`);

        // PDF
        // PDF Generation
        const pdfPath = path.join(certDir, `${hash}.pdf`);
        const doc = new PDFDocument({ size: 'A4', margin: 0 });
        doc.pipe(fs.createWriteStream(pdfPath));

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
        const qrBuffer = Buffer.from(qrDataURL.split(",")[1], "base64");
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

        res.json({
            success: true,
            message: "Certificate issued!",
            hash,
            pdf: `/certificates/${hash}.pdf`,
            txHash: tx.hash,
            etherscan: USE_SEPOLIA ? `https://sepolia.etherscan.io/tx/${tx.hash}` : null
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

        if (certOnChain.issued && certInDB) {
            if (!certInDB.verified) {
                certInDB.verified = true;
                await certInDB.save();
            }
            res.json({
                valid: true,
                certificate: certInDB,
                pdf: `/certificates/${hash}.pdf`,
                etherscan: USE_SEPOLIA ? `https://sepolia.etherscan.io/tx/${certInDB.txHash}` : null
            });
        } else {
            res.json({ valid: false });
        }
    } catch (error) {
        console.error("[VERIFY ERROR]", error);
        res.status(500).json({ valid: false, error: error.message });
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

        app.listen(PORT, () => {
            console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
            console.log(`✅ Server:    http://localhost:${PORT}`);
            console.log(`✅ Contract:  ${deployedAddress}`);
            console.log(`✅ MongoDB:   ${MONGO_URI}`);
            console.log(`✅ Website:   http://localhost:${PORT}`);
            if (USE_SEPOLIA) {
                console.log(`✅ Etherscan: https://sepolia.etherscan.io/address/${deployedAddress}`);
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

        res.json({
            success: true,
            totalCertificates,
            verifiedCertificates,
            totalInstitutions,
            verificationAccuracy,
            fakeCertificates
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

startAll();