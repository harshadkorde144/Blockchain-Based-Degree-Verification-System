import pkg from "hardhat";
const { ethers } = pkg;

async function main() {
  console.log("🚀 Deploying contract...");
  const Certificate = await ethers.getContractFactory("Certificate");
  const certificate = await Certificate.deploy();
  await certificate.waitForDeployment();
  console.log("✅ Certificate deployed to:", await certificate.getAddress());
}
main().catch((error) => {
  console.error("❌ Deployment failed:", error);
  process.exitCode = 1;
});
