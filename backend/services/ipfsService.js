// backend/services/ipfsService.js
// Pinata IPFS upload service — free tier (1GB, unlimited pins)
// npm install @pinata/sdk axios form-data
import dotenv from "dotenv";
dotenv.config();
import axios from "axios";
import FormData from "form-data";
import fs from "fs";
import path from "path";



const PINATA_BASE = "https://api.pinata.cloud";

// Public IPFS gateways (use multiple for resilience)
const IPFS_GATEWAYS = [
    "https://gateway.pinata.cloud/ipfs",
    "https://ipfs.io/ipfs",
    "https://cloudflare-ipfs.com/ipfs",
];

/**
 * Upload a file (Buffer or path) to IPFS via Pinata.
 * @param {Buffer|string} fileData  - File buffer or local path
 * @param {string}        filename  - Display name for the pin
 * @param {Object}        metadata  - Extra metadata stored with pin
 * @returns {{ cid, ipfsUrl, gateways }}
 */
async function uploadToIPFS(fileData, filename, metadata = {}) {
    const PINATA_JWT = process.env.PINATA_JWT;
    const PINATA_API_KEY = process.env.PINATA_API_KEY;
    const PINATA_API_SECRET = process.env.PINATA_API_SECRET;

    console.log("PINATA_API_KEY =", !!PINATA_API_KEY);
    console.log("PINATA_API_SECRET =", !!PINATA_API_SECRET);
    if (!PINATA_JWT && !(PINATA_API_KEY && PINATA_API_SECRET)) {
        console.warn("[IPFS] No Pinata credentials — skipping IPFS upload");
        return { cid: null, ipfsUrl: null, gateways: [] };
    }

    try {
        const form = new FormData();

        // Attach file
        if (Buffer.isBuffer(fileData)) {
            form.append("file", fileData, {
                filename,
                contentType: "application/pdf"
            });
        } else if (typeof fileData === "string" && fs.existsSync(fileData)) {
            form.append("file", fs.createReadStream(fileData), {
                filename: path.basename(fileData),
                contentType: "application/pdf"
            });
        } else {
            throw new Error("fileData must be a Buffer or valid file path");
        }

        // Attach metadata
        const pinMetadata = {
            name: filename,
            keyvalues: {
                source: "blockverify",
                createdAt: new Date().toISOString(),
                ...metadata,
            },
        };
        form.append("pinataMetadata", JSON.stringify(pinMetadata));

        // Pin options
        const pinOptions = {
            cidVersion: 1,
        };
        form.append("pinataOptions", JSON.stringify(pinOptions));

        // Auth headers
        const headers = {
            ...form.getHeaders(),
            ...(PINATA_JWT
                ? { Authorization: `Bearer ${PINATA_JWT}` }
                : {
                    pinata_api_key: PINATA_API_KEY,
                    pinata_secret_api_key: PINATA_API_SECRET,
                }),
        };

        const response = await axios.post(
            `${PINATA_BASE}/pinning/pinFileToIPFS`,
            form,
            { headers, maxBodyLength: Infinity }
        );

        const cid = response.data.IpfsHash;

        const gateways = IPFS_GATEWAYS.map((gw) => `${gw}/${cid}`);

        console.log(`[IPFS] Pinned: ${cid} (${filename})`);
        return {
            cid,
            ipfsUrl: `ipfs://${cid}`,
            gateways, // first gateway is Pinata (fastest for pinned content)
        };
    } catch (err) {
        console.error("[IPFS] Upload failed:", err.response?.data || err.message);
        // Non-fatal: return nulls so cert issuance still succeeds without IPFS
        return { cid: null, ipfsUrl: null, gateways: [] };
    }
}

/**
 * Upload certificate metadata as JSON to IPFS (like NFT metadata).
 * This gives a permanent, human-readable record even if the PDF is lost.
 */
async function uploadMetadataToIPFS(certData) {
    const PINATA_JWT = process.env.PINATA_JWT;
    const PINATA_API_KEY = process.env.PINATA_API_KEY;
    const PINATA_API_SECRET = process.env.PINATA_API_SECRET;
    if (!PINATA_JWT && !(PINATA_API_KEY && PINATA_API_SECRET)) {
        return { cid: null, ipfsUrl: null };
    }

    try {
        const metadata = {
            name: `${certData.studentName} — ${certData.courseName}`,
            description: `BlockVerify Certificate issued by ${certData.issuedByName}`,
            attributes: [
                { trait_type: "Student Name", value: certData.studentName },
                { trait_type: "Course Name", value: certData.courseName },
                { trait_type: "Issued By", value: certData.issuedByName },
                { trait_type: "Issued At", value: certData.issuedAt || new Date().toISOString() },
                { trait_type: "SHA-256 Hash", value: certData.hash },
                { trait_type: "Tx Hash", value: certData.txHash || "" },
            ],
            // Link to the PDF CID if available
            ...(certData.pdfCID ? { image: `ipfs://${certData.pdfCID}` } : {}),
        };

        const headers = {
            "Content-Type": "application/json",
            ...(PINATA_JWT
                ? { Authorization: `Bearer ${PINATA_JWT}` }
                : {
                    pinata_api_key: PINATA_API_KEY,
                    pinata_secret_api_key: PINATA_API_SECRET,
                }),
        };

        const body = {
            pinataContent: metadata,
            pinataMetadata: { name: `cert-meta-${certData.hash.slice(0, 8)}.json` },
        };

        const response = await axios.post(
            `${PINATA_BASE}/pinning/pinJSONToIPFS`,
            body,
            { headers }
        );

        const cid = response.data.IpfsHash;
        console.log(`[IPFS] Metadata pinned: ${cid}`);
        return { cid, ipfsUrl: `ipfs://${cid}` };
    } catch (err) {
        console.error("[IPFS] Metadata upload failed:", err.message);
        return { cid: null, ipfsUrl: null };
    }
}

/**
 * Check if Pinata credentials are configured.
 */
function isIPFSConfigured() {
    const PINATA_JWT = process.env.PINATA_JWT;
    const PINATA_API_KEY = process.env.PINATA_API_KEY;
    const PINATA_API_SECRET = process.env.PINATA_API_SECRET;

    return !!(PINATA_JWT || (PINATA_API_KEY && PINATA_API_SECRET));
}

/**
 * Get a public gateway URL for a CID.
 */
function getGatewayUrl(cid, gatewayIndex = 0) {
    if (!cid) return null;
    const gw = IPFS_GATEWAYS[gatewayIndex] || IPFS_GATEWAYS[0];
    return `${gw}/${cid}`;
}
const ipfsService = {
    uploadToIPFS,
    uploadMetadataToIPFS,
    isIPFSConfigured,
    getGatewayUrl,
    IPFS_GATEWAYS,
};

export default ipfsService;