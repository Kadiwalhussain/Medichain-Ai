import hre from "hardhat";
import * as fs from "fs";
import * as path from "path";

const { ethers } = hre;

/**
 * Deploy MediChain protocol contracts.
 *
 * Env (never hardcode secrets):
 *   AMOY_RPC_URL / SEPOLIA_RPC_URL
 *   DEPLOYER_PRIVATE_KEY
 *
 * Usage:
 *   npx hardhat run scripts/deploy.ts --network polygonAmoy
 *   npx hardhat run scripts/deploy.ts --network hardhat
 */
async function main() {
  const [deployer] = await ethers.getSigners();
  const network = await ethers.provider.getNetwork();

  console.log("Deploying with:", deployer.address);
  console.log("Network:", network.name, "chainId:", network.chainId.toString());
  console.log(
    "Balance:",
    ethers.formatEther(await ethers.provider.getBalance(deployer.address)),
    "ETH"
  );

  const AuditLog = await ethers.getContractFactory("AuditLog");
  const auditLog = await AuditLog.deploy();
  await auditLog.waitForDeployment();
  const auditLogAddress = await auditLog.getAddress();
  console.log("AuditLog:", auditLogAddress);

  const AccessControl = await ethers.getContractFactory("AccessControlRegistry");
  const accessControl = await AccessControl.deploy(auditLogAddress);
  await accessControl.waitForDeployment();
  const accessControlAddress = await accessControl.getAddress();
  console.log("AccessControlRegistry:", accessControlAddress);

  const PatientRecords = await ethers.getContractFactory("PatientRecords");
  const patientRecords = await PatientRecords.deploy(
    auditLogAddress,
    accessControlAddress
  );
  await patientRecords.waitForDeployment();
  const patientRecordsAddress = await patientRecords.getAddress();
  console.log("PatientRecords:", patientRecordsAddress);

  // Authorize protocol contracts as AuditLog writers
  const tx1 = await auditLog.setWriter(accessControlAddress, true);
  await tx1.wait();
  const tx2 = await auditLog.setWriter(patientRecordsAddress, true);
  await tx2.wait();
  console.log("AuditLog writers configured");

  const deployment = {
    network: network.name,
    chainId: Number(network.chainId),
    deployer: deployer.address,
    deployedAt: new Date().toISOString(),
    contracts: {
      AuditLog: auditLogAddress,
      AccessControl: accessControlAddress,
      AccessControlRegistry: accessControlAddress,
      PatientRecords: patientRecordsAddress,
    },
  };

  const outDir = path.join(__dirname, "..", "deployments");
  fs.mkdirSync(outDir, { recursive: true });
  const file = path.join(outDir, `${network.chainId}.json`);
  fs.writeFileSync(file, JSON.stringify(deployment, null, 2));
  console.log("Wrote", file);

  // Frontend-friendly env snippet
  const envSnippet = `
# MediChain contracts (chain ${network.chainId})
NEXT_PUBLIC_AUDIT_LOG_ADDRESS=${auditLogAddress}
NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS=${accessControlAddress}
NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS=${patientRecordsAddress}
`.trim();
  console.log("\nAdd to .env:\n" + envSnippet);

  const frontendAddresses = path.join(
    __dirname,
    "..",
    "lib",
    "contracts",
    "deployed-addresses.json"
  );
  fs.mkdirSync(path.dirname(frontendAddresses), { recursive: true });
  fs.writeFileSync(
    frontendAddresses,
    JSON.stringify(
      {
        [String(network.chainId)]: deployment.contracts,
      },
      null,
      2
    )
  );
  console.log("Updated lib/contracts/deployed-addresses.json");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
