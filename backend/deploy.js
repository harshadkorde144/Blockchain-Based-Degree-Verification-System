// deploy.js
import Web3 from "web3";
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";

// For ES module path fix
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Ganache RPC (make sure Ganache is running)
const web3 = new Web3("http://127.0.0.1:7545");

// Certificate.json ka correct build path
const buildPath = path.resolve(__dirname, "../build/contracts/Certificate.json");
const { abi, bytecode } = JSON.parse(fs.readFileSync(buildPath, "utf-8"));

async function main() {
    try {
        const accounts = await web3.eth.getAccounts();
        console.log("🚀 Deploying from account:", accounts[0]);

        const contract = new web3.eth.Contract(abi);

        const deployed = await contract
            .deploy({ data: bytecode }) // No constructor args needed
            .send({ from: accounts[0], gas: 6000000 });

        console.log("✅ Contract deployed successfully!");
        console.log("📜 Contract Address:", deployed.options.address);

        // Save deployed address in a file for backend/frontend use
        const savePath = path.resolve(__dirname, "deployedAddress.json");
        fs.writeFileSync(savePath, JSON.stringify({ address: deployed.options.address }, null, 2));
        console.log("💾 Saved deployed address at:", savePath);

    } catch (err) {
        console.error("❌ Deployment error:", err);
    }
}

main();
