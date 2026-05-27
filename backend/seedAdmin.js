// import mongoose from "mongoose";
// import bcrypt from "bcrypt";
// import User from "./models/User.js";

// const MONGO_URI = "mongodb://127.0.0.1:27017/blockverify";

// mongoose.connect(MONGO_URI)
//     .then(async () => {
//         const hashed = await bcrypt.hash("admin123", 10);
//         const admin = new User({ username: "admin", password: hashed, role: "issuer" });
//         await admin.save();
//         console.log("✅ Admin user created");
//         process.exit();
//     })
//     .catch(err => console.error(err));
