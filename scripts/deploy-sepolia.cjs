// ═══════════════════════════════════════════════════════════════
// scripts/deploy-sepolia.js  —  REPLACE YOUR ENTIRE FILE
//
// Fixes:
//   1. Uses ISSUER_PK (your env variable name)
//   2. Retry logic for Etherscan (contract not indexed immediately)
//   3. V2 verification works via hardhat.config.ts customChains
//   4. Kept CommonJS require() because Hardhat scripts run as CJS
//      even when hardhat.config is ESM (.ts)
// ═══════════════════════════════════════════════════════════════
const { ethers, run, network } = require("hardhat");
const fs = require("fs");
const path = require("path");

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function main() {
    console.log(`\n🚀 Deploying BlockVerify Certificate to ${network.name}...\n`);

    // ── Deployer info ─────────────────────────────────────────────
    const [deployer] = await ethers.getSigners();
    console.log(`Deployer address : ${deployer.address}`);

    const balance = await ethers.provider.getBalance(deployer.address);
    console.log(`Deployer balance : ${ethers.formatEther(balance)} ETH`);

    if (balance === 0n) {
        console.error("\n❌ Deployer has 0 ETH. Get Sepolia test ETH from:");
        console.error("   https://sepoliafaucet.com");
        console.error("   https://faucets.chain.link/sepolia\n");
        process.exit(1);
    }

    // ── Deploy ────────────────────────────────────────────────────
    const CertFactory = await ethers.getContractFactory("Certificate");
    const cert = await CertFactory.deploy();
    await cert.waitForDeployment();

    const contractAddress = await cert.getAddress();
    const deployTx = cert.deploymentTransaction();

    console.log(`\n✅ Certificate deployed!`);
    console.log(`   Contract address : ${contractAddress}`);
    console.log(`   Transaction hash : ${deployTx.hash}`);
    console.log(`   Etherscan        : https://sepolia.etherscan.io/address/${contractAddress}`);
    console.log(`   Tx               : https://sepolia.etherscan.io/tx/${deployTx.hash}\n`);

    // ── Persist address ───────────────────────────────────────────
    const addrFile = path.join(__dirname, "../backend/.deployedAddress");
    fs.writeFileSync(addrFile, contractAddress);
    console.log(`💾 Address saved to backend/.deployedAddress`);

    const manifest = {
        network: network.name,
        contractAddress,
        deployerAddress: deployer.address,
        txHash: deployTx.hash,
        deployedAt: new Date().toISOString(),
        etherscanUrl: `https://sepolia.etherscan.io/address/${contractAddress}`,
    };
    fs.writeFileSync(
        path.join(__dirname, "../backend/.deploymentManifest.json"),
        JSON.stringify(manifest, null, 2)
    );
    console.log(`💾 Manifest saved to backend/.deploymentManifest.json\n`);

    // ── Etherscan verification (V2 via customChains in hardhat.config) ──
    if (network.name !== "sepolia") {
        console.log("ℹ  Local network — skipping Etherscan verification.\n");
        printEnvInstructions(contractAddress);
        return;
    }

    if (!process.env.ETHERSCAN_API_KEY) {
        console.log("ℹ  No ETHERSCAN_API_KEY found — skipping verification.");
        console.log(`   Verify manually:\n   npx hardhat verify --network sepolia ${contractAddress}\n`);
        printEnvInstructions(contractAddress);
        return;
    }

    // Wait for Etherscan to index the contract (6 confirmations + extra time)
    console.log("⏳ Waiting 6 block confirmations before Etherscan verification...");
    await deployTx.wait(6);
    // Extra buffer — Etherscan indexing can lag behind confirmations
    console.log("⏳ Extra 20s for Etherscan indexing...");
    await sleep(20000);

    // Retry up to 3 times
    let verified = false;
    for (let attempt = 1; attempt <= 3; attempt++) {
        console.log(`   Verification attempt ${attempt}/3...`);
        try {
            await run("verify:verify", {
                address: contractAddress,
                constructorArguments: [],
            });
            console.log("✅ Contract verified on Etherscan!\n");
            verified = true;
            break;
        } catch (err) {
            const msg = err.message || "";

            if (
                msg.toLowerCase().includes("already verified") ||
                msg.toLowerCase().includes("already been verified")
            ) {
                console.log("✅ Already verified on Etherscan.\n");
                verified = true;
                break;
            }

            if (
                msg.toLowerCase().includes("does not have bytecode") ||
                msg.toLowerCase().includes("contract code could not be found") ||
                msg.toLowerCase().includes("unable to locate")
            ) {
                console.log(`   Not indexed yet — waiting 15s before retry...`);
                await sleep(15000);
                continue;
            }

            // Any other error — print first line only (avoids giant stacktrace)
            console.warn(`\n⚠  Verification attempt ${attempt} failed:`);
            console.warn(`   ${msg.split("\n")[0]}`);
            if (attempt < 3) {
                console.log("   Retrying in 10s...");
                await sleep(10000);
            }
        }
    }

    if (!verified) {
        console.log("\n📋 Verify manually (run this in your terminal):");
        console.log(`   npx hardhat verify --network sepolia ${contractAddress}\n`);
    }

    printEnvInstructions(contractAddress);
}

function printEnvInstructions(address) {
    console.log("─────────────────────────────────────────");
    console.log("Add to your .env:");
    console.log(`CONTRACT_ADDRESS=${address}`);
    console.log(`NETWORK=sepolia`);
    console.log("─────────────────────────────────────────\n");
}

main().catch((err) => {
    console.error(err);
    process.exitCode = 1;
});