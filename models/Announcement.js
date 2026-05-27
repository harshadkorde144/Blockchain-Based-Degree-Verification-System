import mongoose from "mongoose";

const announcementSchema = new mongoose.Schema({
    message: { type: String, required: true },
    message_hi: { type: String, default: "" },
    message_mr: { type: String, default: "" },
    priority: { type: String, enum: ["normal", "important", "urgent"], default: "normal" },
    active: { type: Boolean, default: true },
    createdAt: { type: Date, default: Date.now },
    expiresAt: { type: Date, default: null }
}, { collection: "announcements" });

const Announcement = mongoose.models.Announcement || mongoose.model("Announcement", announcementSchema);
export default Announcement;