// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title BlockVerify Certificate Registry
 * @notice Stores SHA-256 certificate hashes on-chain with IPFS CIDs,
 *         supports revocation, and emits rich events for live feeds.
 * @dev    Extends the original Certificate.sol — backward compatible.
 *         Existing `certificates(hash)` mapping getter still works.
 */
contract Certificate {

    // ─────────────────────────────────────────────────────────────
    // DATA STRUCTURES
    // ─────────────────────────────────────────────────────────────

    struct Cert {
        bool   issued;
        bool   revoked;
        string filename;
        string ipfsCID;      // NEW: IPFS CID of the PDF
        string issuedBy;     // NEW: institution identifier
        uint256 issuedAt;    // NEW: block timestamp
        uint256 revokedAt;   // NEW: revocation timestamp (0 if not revoked)
    }

    // ─────────────────────────────────────────────────────────────
    // STATE
    // ─────────────────────────────────────────────────────────────

    address public owner;
    mapping(string => Cert) public certificates;

    // Authorized issuers (owner can add/remove institutions)
    mapping(address => bool) public authorizedIssuers;

    // Revocation reason storage (separate to keep Cert struct lean)
    mapping(string => string) public revocationReasons;

    // Ordered list of hashes for event feed pagination
    string[] public certificateIndex;
    string[] public revokedIndex;

    // ─────────────────────────────────────────────────────────────
    // EVENTS  ← ethers.js listens to these for live feed
    // ─────────────────────────────────────────────────────────────

    event CertificateIssued(
        string  indexed hashValue,
        string  filename,
        string  ipfsCID,
        string  issuedBy,
        uint256 issuedAt
    );

    event CertificateRevoked(
        string  indexed hashValue,
        string  reason,
        address revokedBy,
        uint256 revokedAt
    );

    event IssuerAuthorized(address indexed issuer);
    event IssuerRevoked(address indexed issuer);

    // ─────────────────────────────────────────────────────────────
    // MODIFIERS
    // ─────────────────────────────────────────────────────────────

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier onlyAuthorized() {
        require(
            msg.sender == owner || authorizedIssuers[msg.sender],
            "Not authorized issuer"
        );
        _;
    }

    // ─────────────────────────────────────────────────────────────
    // CONSTRUCTOR
    // ─────────────────────────────────────────────────────────────

    constructor() {
        owner = msg.sender;
        authorizedIssuers[msg.sender] = true;
    }

    // ─────────────────────────────────────────────────────────────
    // ISSUER MANAGEMENT
    // ─────────────────────────────────────────────────────────────

    function addIssuer(address issuer) external onlyOwner {
        authorizedIssuers[issuer] = true;
        emit IssuerAuthorized(issuer);
    }

    function removeIssuer(address issuer) external onlyOwner {
        authorizedIssuers[issuer] = false;
        emit IssuerRevoked(issuer);
    }

    // ─────────────────────────────────────────────────────────────
    // CORE: ISSUE CERTIFICATE
    // ─────────────────────────────────────────────────────────────

    /**
     * @notice Issue a certificate. Backward-compatible with old signature.
     * @param hashValue SHA-256 hash of the certificate file (hex string)
     * @param filename  Original filename
     */
    function issueCertificate(
        string calldata hashValue,
        string calldata filename
    ) external onlyAuthorized {
        _issue(hashValue, filename, "", "");
    }

    /**
     * @notice Issue with IPFS CID and institution identifier (preferred).
     */
    function issueCertificateWithIPFS(
        string calldata hashValue,
        string calldata filename,
        string calldata ipfsCID,
        string calldata issuedBy
    ) external onlyAuthorized {
        _issue(hashValue, filename, ipfsCID, issuedBy);
    }

    function _issue(
        string calldata hashValue,
        string calldata filename,
        string memory   ipfsCID,
        string memory   issuedBy
    ) internal {
        require(!certificates[hashValue].issued, "Already issued");
        require(bytes(hashValue).length == 64, "Invalid SHA-256 hash");

        certificates[hashValue] = Cert({
            issued:    true,
            revoked:   false,
            filename:  filename,
            ipfsCID:   ipfsCID,
            issuedBy:  issuedBy,
            issuedAt:  block.timestamp,
            revokedAt: 0
        });

        certificateIndex.push(hashValue);

        emit CertificateIssued(
            hashValue,
            filename,
            ipfsCID,
            issuedBy,
            block.timestamp
        );
    }

    // ─────────────────────────────────────────────────────────────
    // CORE: REVOKE CERTIFICATE
    // ─────────────────────────────────────────────────────────────

    /**
     * @notice Revoke an issued certificate. Irreversible.
     * @param hashValue SHA-256 hash of the certificate to revoke
     * @param reason    Human-readable revocation reason
     */
    function revokeCertificate(
        string calldata hashValue,
        string calldata reason
    ) external onlyAuthorized {
        require(certificates[hashValue].issued,   "Certificate not found");
        require(!certificates[hashValue].revoked, "Already revoked");

        certificates[hashValue].revoked   = true;
        certificates[hashValue].revokedAt = block.timestamp;
        revocationReasons[hashValue]      = reason;

        revokedIndex.push(hashValue);

        emit CertificateRevoked(
            hashValue,
            reason,
            msg.sender,
            block.timestamp
        );
    }

    // ─────────────────────────────────────────────────────────────
    // VIEW: VERIFICATION
    // ─────────────────────────────────────────────────────────────

    /**
     * @notice Full verification result in one call.
     * @return issued    Was this hash ever issued?
     * @return revoked   Has it been revoked?
     * @return ipfsCID   IPFS CID of the PDF
     * @return issuedBy  Institution identifier
     * @return issuedAt  Unix timestamp of issuance
     * @return revokedAt Unix timestamp of revocation (0 if not revoked)
     */
    function verifyCertificate(string calldata hashValue)
        external
        view
        returns (
            bool   issued,
            bool   revoked,
            string memory ipfsCID,
            string memory issuedBy,
            uint256 issuedAt,
            uint256 revokedAt
        )
    {
        Cert storage c = certificates[hashValue];
        return (
            c.issued,
            c.revoked,
            c.ipfsCID,
            c.issuedBy,
            c.issuedAt,
            c.revokedAt
        );
    }

    // ─────────────────────────────────────────────────────────────
    // VIEW: PAGINATION HELPERS (for live feed)
    // ─────────────────────────────────────────────────────────────

    function getCertificateCount() external view returns (uint256) {
        return certificateIndex.length;
    }

    function getRevokedCount() external view returns (uint256) {
        return revokedIndex.length;
    }

    /// @notice Get the last N issued certificate hashes (newest first)
    function getRecentCertificates(uint256 count)
        external
        view
        returns (string[] memory)
    {
        uint256 total  = certificateIndex.length;
        uint256 length = count > total ? total : count;
        string[] memory result = new string[](length);
        for (uint256 i = 0; i < length; i++) {
            result[i] = certificateIndex[total - 1 - i];
        }
        return result;
    }

    /// @notice Get the last N revoked certificate hashes (newest first)
    function getRecentRevocations(uint256 count)
        external
        view
        returns (string[] memory)
    {
        uint256 total  = revokedIndex.length;
        uint256 length = count > total ? total : count;
        string[] memory result = new string[](length);
        for (uint256 i = 0; i < length; i++) {
            result[i] = revokedIndex[total - 1 - i];
        }
        return result;
    }

    // ─────────────────────────────────────────────────────────────
    // VIEW: UPDATE IPFS CID (if upload delayed)
    // ─────────────────────────────────────────────────────────────

    function updateIPFSCID(
        string calldata hashValue,
        string calldata ipfsCID
    ) external onlyAuthorized {
        require(certificates[hashValue].issued, "Certificate not found");
        certificates[hashValue].ipfsCID = ipfsCID;
    }
}
