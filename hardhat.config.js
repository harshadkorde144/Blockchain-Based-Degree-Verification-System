import "@nomicfoundation/hardhat-toolbox";
import dotenv from "dotenv";
dotenv.config();

export default {
  solidity: {
    version: "0.8.21",
    settings: {
      optimizer: { enabled: true, runs: 200 },
    },
  },
  networks: {
    localhost: {
      url: "http://127.0.0.1:8545",
    },
    // Sepolia sirf tab add hoga jab .env mein values hongi
    ...(process.env.SEPOLIA_RPC_URL && process.env.ISSUER_PK ? {
      sepolia: {
        url: process.env.SEPOLIA_RPC_URL,
        accounts: [process.env.ISSUER_PK],
      }
    } : {})
  },
};