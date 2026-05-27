const Certificate = artifacts.require("Certificate");

module.exports = async function (deployer) {
    await deployer.deploy(Certificate);
};
