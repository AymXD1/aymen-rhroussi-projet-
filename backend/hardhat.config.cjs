require("@nomicfoundation/hardhat-toolbox");    // Contient chai-matchers, ethers, coverage, typechain, etc.
require("hardhat-gas-reporter");

/** @type import('hardhat/config').HardhatUserConfig */
const config = {
  solidity: "0.8.24",

  networks: {
    ganache: {
      url: "http://127.0.0.1:7545",
      // accounts: { mnemonic: "..." }  // si tu veux importer un wallet
    }
  },

  gasReporter: {
    enabled: false,
    currency: "USD",
  },

  paths: {
    sources: "./contracts",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts",
  },

  typechain: {
    outDir: "typechain",
    target: "ethers-v6",      // compatible avec ethers v6 uniquement
  },

  mocha: {
    timeout: 40000,
  },
};

module.exports = config;
