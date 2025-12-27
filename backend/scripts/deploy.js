// scripts/deploy.js
import hre from "hardhat"; // Import par défaut obligatoire en ES modules

import fs from "fs";

async function main() {
  // Récupération des comptes
  const [deployer] = await hre.ethers.getSigners();

  console.log("Deploying contracts with the account:", deployer.address);

  // Récupération de la factory du contrat
  const HealthRecord = await hre.ethers.getContractFactory("HealthRecord");

  // Déploiement du contrat
  const healthRecord = await HealthRecord.deploy();

  // Attendre la confirmation
  await healthRecord.waitForDeployment();

  // Adresse du contrat
  const contractAddress = await healthRecord.getAddress();

  console.log("✅ HealthRecord deployed to:", contractAddress);

  // Save address to file
  // Save address to frontend for auto-update
  const frontendDir = "../frontend/src/contracts";
  if (!fs.existsSync(frontendDir)) {
    fs.mkdirSync(frontendDir, { recursive: true });
  }

  fs.writeFileSync(
    `${frontendDir}/contract-address.json`,
    JSON.stringify({ address: contractAddress }, null, 2)
  );

  // Copy ABI artifact to frontend
  const artifactPath = "./artifacts/contracts/HealthRecord.sol/HealthRecord.json";
  const frontendArtifactPath = `${frontendDir}/HealthRecord.json`;
  if (fs.existsSync(artifactPath)) {
    fs.copyFileSync(artifactPath, frontendArtifactPath);
    console.log("✅ ABI copied to frontend");
  } else {
    console.warn("⚠️ ABI file not found at " + artifactPath);
  }
}
// Exécution du script
main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error("❌ Error during deployment:", err);
    process.exit(1);
  });

