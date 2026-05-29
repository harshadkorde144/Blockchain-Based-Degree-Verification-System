// ═══════════════════════════════════════════════════════════════
// hardhat.config.ts  —  REPLACE YOUR ENTIRE FILE
//
// Fixes:
//   1. Etherscan V2 API via customChains (fixes deprecated V1 error)
//   2. Keeps your ESM import/export style
//   3. Keeps ISSUER_PK (your env variable name)
//   4. Keeps solidity 0.8.21
// ═══════════════════════════════════════════════════════════════
import "@nomicfoundation/hardhat-toolbox";
import dotenv from "dotenv";

dotenv.config();

const SEPOLIA_RPC = process.env.SEPOLIA_RPC_URL || "";
const DEPLOYER_KEY = process.env.ISSUER_PK || "";
const ETHERSCAN_KEY = process.env.ETHERSCAN_API_KEY || "";

export default {
  solidity: {
    version: "0.8.21",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200,
      },
    },
  },

  networks: {
    hardhat: {
      chainId: 31337,
    },
    localhost: {
      url: "http://127.0.0.1:8545",
      chainId: 31337,
    },
    ...(SEPOLIA_RPC && DEPLOYER_KEY
      ? {
        sepolia: {
          url: SEPOLIA_RPC,
          accounts: [DEPLOYER_KEY],
          chainId: 11155111,
        },
      }
      : {}),
  },

  // ── Etherscan V2 unified API ──────────────────────────────────
  // Overrides the built-in Sepolia entry that points at the old V1 URL.
  // The new endpoint is: https://api.etherscan.io/v2/api?chainid=<id>
  etherscan: {
    apiKey: {
      sepolia: ETHERSCAN_KEY,
    },
    customChains: [
      {
        network: "sepolia",
        chainId: 11155111,
        urls: {
          apiURL: "https://api.etherscan.io/v2/api?chainid=11155111",
          browserURL: "https://sepolia.etherscan.io",
        },
      },
    ],
  },

  gasReporter: {
    enabled: process.env.REPORT_GAS === "true",
    currency: "USD",
  },

  paths: {
    sources: "./contracts",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts",
  },
};