import express from "express";
import jwt from "jsonwebtoken";
import Announcement from "../../models/Announcement.js";

const router = express.Router();
const JWT_SECRET = process.env.JWT_SECRET || "supersecretkey";

// Auth middleware (issuer only for create/delete)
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

// 👉 GET ALL ACTIVE ANNOUNCEMENTS (Public — no auth needed)
router.get("/", async (req, res) => {
    try {
        const now = new Date();
        const announcements = await Announcement.find({
            active: true,
            $or: [
                { expiresAt: null },
                { expiresAt: { $gt: now } }
            ]
        }).sort({ priority: -1, createdAt: -1 }).limit(20);

        res.json({ success: true, announcements });
    } catch (err) {
        console.error("[ANNOUNCEMENT LIST] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});

// 👉 GET ALL ANNOUNCEMENTS (Admin — includes inactive)
router.get("/all", authMiddleware, async (req, res) => {
    try {
        const announcements = await Announcement.find().sort({ createdAt: -1 }).limit(50);
        res.json({ success: true, announcements });
    } catch (err) {
        console.error("[ANNOUNCEMENT ALL] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});

// 👉 CREATE ANNOUNCEMENT (Admin only)
router.post("/", authMiddleware, async (req, res) => {
    try {
        if (req.user.role !== "issuer") {
            return res.status(403).json({ success: false, message: "Only admin/issuer can create announcements" });
        }

        const { message, message_hi, message_mr, priority, expiresAt } = req.body;
        if (!message) {
            return res.status(400).json({ success: false, message: "Message is required" });
        }

        const announcement = new Announcement({
            message,
            message_hi: message_hi || "",
            message_mr: message_mr || "",
            priority: priority || "normal",
            expiresAt: expiresAt || null
        });
        await announcement.save();

        res.json({ success: true, message: "Announcement created!", announcement });
    } catch (err) {
        console.error("[ANNOUNCEMENT CREATE] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});

// 👉 TOGGLE ANNOUNCEMENT ACTIVE/INACTIVE
router.patch("/:id/toggle", authMiddleware, async (req, res) => {
    try {
        if (req.user.role !== "issuer") {
            return res.status(403).json({ success: false, message: "Only admin/issuer can modify announcements" });
        }

        const announcement = await Announcement.findById(req.params.id);
        if (!announcement) return res.status(404).json({ success: false, message: "Not found" });

        announcement.active = !announcement.active;
        await announcement.save();

        res.json({ success: true, message: `Announcement ${announcement.active ? 'activated' : 'deactivated'}`, announcement });
    } catch (err) {
        console.error("[ANNOUNCEMENT TOGGLE] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});

// 👉 DELETE ANNOUNCEMENT
router.delete("/:id", authMiddleware, async (req, res) => {
    try {
        if (req.user.role !== "issuer") {
            return res.status(403).json({ success: false, message: "Only admin/issuer can delete announcements" });
        }

        await Announcement.findByIdAndDelete(req.params.id);
        res.json({ success: true, message: "Announcement deleted!" });
    } catch (err) {
        console.error("[ANNOUNCEMENT DELETE] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});

export default router;