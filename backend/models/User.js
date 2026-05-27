import mongoose from "mongoose";

const userSchema = new mongoose.Schema({
    username: { type: String, required: true, unique: true },
    password: { type: String, required: true }, // hashed password
    role: { type: String, default: "issuer" }  // roles: issuer, viewer
}, { collection: "users" });

export default mongoose.models.User || mongoose.model("User", userSchema);
