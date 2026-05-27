// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

contract Certificate {
    struct Cert {
        string filename;
        bool issued;
    }

    mapping(string => Cert) public certificates;

    event CertificateIssued(string hash, string filename);

    function issueCertificate(string memory hash, string memory filename) public {
        require(!certificates[hash].issued, "Already issued");
        certificates[hash] = Cert(filename, true);
        emit CertificateIssued(hash, filename);
    }

    function verifyCertificate(string memory hash) public view returns (bool, string memory) {
        Cert memory cert = certificates[hash];
        return (cert.issued, cert.filename);
    }
}
