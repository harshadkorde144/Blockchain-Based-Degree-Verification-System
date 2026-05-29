import mongoose from "mongoose";

const certificateSchema = new mongoose.Schema({
    filename: { type: String, required: true },
    hash: { type: String, required: true, unique: true },
    studentName: { type: String, required: true },
    courseName: { type: String, required: true },

    txHash: String,
    pdf: String,

    verified: { type: Boolean, default: false },

    issuedBy: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true
    },

    issuedByName: { type: String },

    // ✅ NEW
    signedQRToken: { type: String, default: null },
    verifyUrl: { type: String, default: null },
    issuedAt: { type: Date, default: Date.now },

    createdAt: { type: Date, default: Date.now }

}, { collection: "certificates" });

export default mongoose.model("Certificate", certificateSchema);