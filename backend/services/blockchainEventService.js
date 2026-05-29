// backend/services/blockchainEventService.js
import { ethers } from "ethers";

let _io = null;
let _contract = null;
let _provider = null;
let _isRunning = false;

const EVENT_LOG_SIZE = 50;
const recentEvents = [];

// ─────────────────────────────────────────────────────────────
// INIT
// ─────────────────────────────────────────────────────────────
function initEventListener(contract, provider, io) {
    _contract = contract;
    _provider = provider;
    _io = io;

    if (_isRunning) return;
    _isRunning = true;

    // ── CertificateIssued ──────────────────────────────────────
    _contract.on(
        "CertificateIssued",
        (hashValue, filename, ipfsCID, issuedBy, issuedAt, event) => {
            const entry = {
                type: "ISSUED",
                event: "CertificateIssued",
                hashValue: hashValue.slice(0, 16) + "…",
                fullHash: hashValue,
                hash: hashValue,
                filename,
                ipfsCID: ipfsCID || null,
                issuedBy,
                student: null,
                issuedAt: Number(issuedAt),
                txHash: event.log?.transactionHash || null,
                blockNumber: event.log?.blockNumber || null,
                timestamp: new Date().toISOString(),
                etherscanTx: event.log?.transactionHash
                    ? `https://sepolia.etherscan.io/tx/${event.log.transactionHash}`
                    : null,
            };
            pushEvent(entry);
            console.log(`[EventFeed] CertificateIssued: ${hashValue.slice(0, 12)}…`);
        }
    );

    // ── CertificateRevoked ─────────────────────────────────────
    _contract.on(
        "CertificateRevoked",
        (hashValue, reason, revokedBy, revokedAt, event) => {
            const entry = {
                type: "REVOKED",
                event: "CertificateRevoked",
                hashValue: hashValue.slice(0, 16) + "…",
                fullHash: hashValue,
                hash: hashValue,
                reason,
                revokedBy,
                issuedBy: revokedBy,
                revokedAt: Number(revokedAt),
                txHash: event.log?.transactionHash || null,
                blockNumber: event.log?.blockNumber || null,
                timestamp: new Date().toISOString(),
                etherscanTx: event.log?.transactionHash
                    ? `https://sepolia.etherscan.io/tx/${event.log.transactionHash}`
                    : null,
            };
            pushEvent(entry);
            console.log(`[EventFeed] CertificateRevoked: ${hashValue.slice(0, 12)}…`);
        }
    );

    console.log("[EventFeed] Blockchain event listener started.");
}

// ─────────────────────────────────────────────────────────────
// PUSH + BROADCAST
// ─────────────────────────────────────────────────────────────
function pushEvent(entry) {
    recentEvents.unshift(entry);
    if (recentEvents.length > EVENT_LOG_SIZE) recentEvents.pop();
    if (_io) _io.emit("blockchain:event", entry);
}

// ─────────────────────────────────────────────────────────────
// HISTORICAL LOAD  (chunked — safe for Alchemy free tier)
// ─────────────────────────────────────────────────────────────
async function loadHistoricalEvents(blocksBack = 9) {
    if (!_contract || !_provider) return;

    try {
        const currentBlock = await _provider.getBlockNumber();
        const CHUNK = 9;   // Alchemy free tier: max 10 blocks per eth_getLogs
        const totalBack = Math.min(blocksBack, 9);
        const fromBlock = Math.max(0, currentBlock - totalBack);

        console.log(`[EventFeed] Loading events from block ${fromBlock} to ${currentBlock}...`);

        const issuedFilter = _contract.filters.CertificateIssued();
        const revokedFilter = _contract.filters.CertificateRevoked();

        const issuedEvents = [];
        const revokedEvents = [];

        for (let start = fromBlock; start <= currentBlock; start += CHUNK) {
            const end = Math.min(start + CHUNK - 1, currentBlock);
            try {
                const i = await _contract.queryFilter(issuedFilter, start, end);
                const r = await _contract.queryFilter(revokedFilter, start, end);
                issuedEvents.push(...i);
                revokedEvents.push(...r);
            } catch (chunkErr) {
                console.warn(`[EventFeed] Chunk ${start}-${end} skipped:`, chunkErr.message?.slice(0, 80));
            }
        }

        const allEvents = [
            ...issuedEvents.map((e) => ({
                type: "ISSUED",
                event: "CertificateIssued",
                hashValue: e.args.hashValue?.slice(0, 16) + "…",
                fullHash: e.args.hashValue,
                hash: e.args.hashValue,
                filename: e.args.filename,
                ipfsCID: e.args.ipfsCID || null,
                issuedBy: e.args.issuedBy,
                issuedAt: Number(e.args.issuedAt),
                txHash: e.transactionHash,
                blockNumber: e.blockNumber,
                timestamp: new Date(Number(e.args.issuedAt) * 1000).toISOString(),
                etherscanTx: `https://sepolia.etherscan.io/tx/${e.transactionHash}`,
                historical: true,
            })),
            ...revokedEvents.map((e) => ({
                type: "REVOKED",
                event: "CertificateRevoked",
                hashValue: e.args.hashValue?.slice(0, 16) + "…",
                fullHash: e.args.hashValue,
                hash: e.args.hashValue,
                reason: e.args.reason,
                revokedBy: e.args.revokedBy,
                revokedAt: Number(e.args.revokedAt),
                txHash: e.transactionHash,
                blockNumber: e.blockNumber,
                timestamp: new Date(Number(e.args.revokedAt) * 1000).toISOString(),
                etherscanTx: `https://sepolia.etherscan.io/tx/${e.transactionHash}`,
                historical: true,
            })),
        ].sort((a, b) => b.blockNumber - a.blockNumber);

        for (const ev of allEvents.slice(0, EVENT_LOG_SIZE)) {
            if (!recentEvents.find((e) => e.txHash === ev.txHash)) {
                recentEvents.push(ev);
            }
        }

        console.log(`[EventFeed] Loaded ${allEvents.length} historical events.`);

    } catch (err) {
        if (
            err?.message?.includes("block range") ||
            err?.error?.code === -32600 ||
            err?.code === -32600
        ) {
            console.warn("[EventFeed] Free RPC tier — historical load skipped. Live events still work ✅");
        } else {
            console.error("[EventFeed] Historical load failed:", err.message);
        }
    }
}

// ─────────────────────────────────────────────────────────────
// API HELPERS
// ─────────────────────────────────────────────────────────────
function getRecentEvents(limit = 20) {
    return recentEvents.slice(0, limit);
}

function stopListener() {
    if (_contract) {
        _contract.removeAllListeners();
        _isRunning = false;
        console.log("[EventFeed] Listener stopped.");
    }
}

const blockchainEvents = {
    initEventListener,
    loadHistoricalEvents,
    getRecentEvents,
    stopListener,
};

export default blockchainEvents;