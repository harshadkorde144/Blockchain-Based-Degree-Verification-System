import express from "express";
import User from "../models/User.js";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";

const router = express.Router();
const JWT_SECRET = process.env.JWT_SECRET || "supersecretkey";


// 👉 REGISTER USER (Admin / Student)
router.post("/register", async (req, res) => {
    try {
        const { username, password, role } = req.body;

        if (!username || !password) {
            return res.status(400).json({ success: false, message: "Username and password required" });
        }

        // check existing user
        const existing = await User.findOne({ username });
        if (existing) {
            return res.status(400).json({ success: false, message: "User already exists" });
        }

        // hash password
        const hashed = await bcrypt.hash(password, 10);

        // save user
        const user = new User({ username, password: hashed, role: role || "student" });
        await user.save();

        return res.json({ success: true, message: "User registered successfully", user: { username, role: user.role } });
    } catch (err) {
        console.error("[REGISTER] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});


// 👉 LOGIN USER
router.post("/login", async (req, res) => {
    try {
        const { username, password } = req.body;

        if (!username || !password) {
            return res.status(400).json({ success: false, message: "Username and password required" });
        }

        const user = await User.findOne({ username });
        if (!user) return res.status(401).json({ success: false, message: "Invalid username or password" });

        const match = await bcrypt.compare(password, user.password);
        if (!match) return res.status(401).json({ success: false, message: "Invalid username or password" });

        const token = jwt.sign(
            { id: user._id, role: user.role, username: user.username }, // ✅ username add
            JWT_SECRET,
            { expiresIn: "1h" }
        );

        res.json({
            success: true,
            message: "Login successful",
            token,
            role: user.role
        });
    } catch (err) {
        console.error("[LOGIN] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});


// 👉 LIST ALL REGISTERED USERS (for dashboard institutions count)
router.get("/list", async (req, res) => {
    try {
        const users = await User.find({}, "-password"); // password exclude
        res.json({ success: true, users });
    } catch (err) {
        console.error("[LIST USERS] error:", err);
        res.status(500).json({ success: false, message: "Server error" });
    }
});


export default router;
