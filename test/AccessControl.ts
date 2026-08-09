import { expect } from "chai";
import hre from "hardhat";
import { time } from "@nomicfoundation/hardhat-network-helpers";
import {
  AccessControlRegistry,
  AuditLog,
  PatientRecords,
} from "../typechain-types";
import { HardhatEthersSigner } from "@nomicfoundation/hardhat-ethers/signers";

const { ethers } = hre;

describe("MediChain AccessControl + PatientRecords + AuditLog", function () {
  let auditLog: AuditLog;
  let accessControl: AccessControlRegistry;
  let patientRecords: PatientRecords;
  let patient: HardhatEthersSigner;
  let provider: HardhatEthersSigner;
  let stranger: HardhatEthersSigner;

  const RECORD_A = ethers.id("lab-report-001");
  const RECORD_B = ethers.id("imaging-002");
  const ALL_RECORDS = ethers.ZeroHash;
  const CID_HASH = ethers.id("ipfs-QmExampleCid");

  beforeEach(async function () {
    [, patient, provider, stranger] = await ethers.getSigners();

    const AuditLogFactory = await ethers.getContractFactory("AuditLog");
    auditLog = await AuditLogFactory.deploy();
    await auditLog.waitForDeployment();

    const AccessFactory = await ethers.getContractFactory(
      "AccessControlRegistry"
    );
    accessControl = await AccessFactory.deploy(await auditLog.getAddress());
    await accessControl.waitForDeployment();

    const RecordsFactory = await ethers.getContractFactory("PatientRecords");
    patientRecords = await RecordsFactory.deploy(
      await auditLog.getAddress(),
      await accessControl.getAddress()
    );
    await patientRecords.waitForDeployment();

    await auditLog.setWriter(await accessControl.getAddress(), true);
    await auditLog.setWriter(await patientRecords.getAddress(), true);
  });

  describe("grant / revoke / hasAccess", function () {
    it("grants access and reports hasAccess true", async function () {
      const expiry = (await time.latest()) + 7 * 24 * 60 * 60;

      await expect(
        accessControl
          .connect(patient)
          .grantAccess(provider.address, RECORD_A, expiry)
      )
        .to.emit(accessControl, "AccessGranted")
        .withArgs(patient.address, provider.address, RECORD_A, expiry);

      expect(
        await accessControl.hasAccess(
          provider.address,
          patient.address,
          RECORD_A
        )
      ).to.equal(true);

      expect(
        await accessControl.hasAccess(
          stranger.address,
          patient.address,
          RECORD_A
        )
      ).to.equal(false);
    });

    it("revokes access", async function () {
      await accessControl
        .connect(patient)
        .grantAccess(provider.address, RECORD_A, 0);

      await expect(
        accessControl.connect(patient).revokeAccess(provider.address, RECORD_A)
      )
        .to.emit(accessControl, "AccessRevoked")
        .withArgs(patient.address, provider.address, RECORD_A);

      expect(
        await accessControl.hasAccess(
          provider.address,
          patient.address,
          RECORD_A
        )
      ).to.equal(false);
    });

    it("expires grants after expiryTimestamp", async function () {
      const expiry = (await time.latest()) + 100;
      await accessControl
        .connect(patient)
        .grantAccess(provider.address, RECORD_A, expiry);

      expect(
        await accessControl.hasAccess(
          provider.address,
          patient.address,
          RECORD_A
        )
      ).to.equal(true);

      await time.increaseTo(expiry + 1);

      expect(
        await accessControl.hasAccess(
          provider.address,
          patient.address,
          RECORD_A
        )
      ).to.equal(false);
    });

    it("rejects past expiry on grant", async function () {
      const past = (await time.latest()) - 10;
      await expect(
        accessControl
          .connect(patient)
          .grantAccess(provider.address, RECORD_A, past)
      ).to.be.revertedWith("AccessControl: expiry past");
    });

    it("ALL_RECORDS grant covers specific recordIds", async function () {
      await accessControl
        .connect(patient)
        .grantAccess(provider.address, ALL_RECORDS, 0);

      expect(
        await accessControl.hasAccess(
          provider.address,
          patient.address,
          RECORD_A
        )
      ).to.equal(true);
      expect(
        await accessControl.hasAccess(
          provider.address,
          patient.address,
          RECORD_B
        )
      ).to.equal(true);
    });

    it("lists permissions for patient", async function () {
      await accessControl
        .connect(patient)
        .grantAccess(provider.address, RECORD_A, 0);
      await accessControl
        .connect(patient)
        .grantAccess(stranger.address, RECORD_B, 0);
      await accessControl
        .connect(patient)
        .revokeAccess(stranger.address, RECORD_B);

      const active = await accessControl.getPermissionsForPatient(
        patient.address,
        false
      );
      expect(active.length).to.equal(1);
      expect(active[0].provider).to.equal(provider.address);

      const all = await accessControl.getPermissionsForPatient(
        patient.address,
        true
      );
      expect(all.length).to.equal(2);
    });
  });

  describe("PatientRecords authorization", function () {
    it("patient can add their own record", async function () {
      await expect(
        patientRecords
          .connect(patient)
          .addRecord(patient.address, RECORD_A, CID_HASH)
      ).to.emit(patientRecords, "RecordUploaded");

      const count = await patientRecords.getRecordCount(patient.address);
      expect(count).to.equal(1n);

      const rec = await patientRecords.getRecord(patient.address, RECORD_A);
      expect(rec.ipfsCidHash).to.equal(CID_HASH);
      expect(rec.uploader).to.equal(patient.address);
    });

    it("unauthorized provider cannot add record", async function () {
      await expect(
        patientRecords
          .connect(provider)
          .addRecord(patient.address, RECORD_A, CID_HASH)
      ).to.be.revertedWith("PatientRecords: not authorized");
    });

    it("authorized provider can add record after grant", async function () {
      await accessControl
        .connect(patient)
        .grantAccess(provider.address, RECORD_A, 0);

      await patientRecords
        .connect(provider)
        .addRecord(patient.address, RECORD_A, CID_HASH);

      const rec = await patientRecords.getRecord(patient.address, RECORD_A);
      expect(rec.uploader).to.equal(provider.address);
    });
  });

  describe("AuditLog", function () {
    it("records grant and revoke actions", async function () {
      await accessControl
        .connect(patient)
        .grantAccess(provider.address, RECORD_A, 0);
      await accessControl
        .connect(patient)
        .revokeAccess(provider.address, RECORD_A);

      const total = await auditLog.totalEntries();
      expect(total).to.equal(2n);

      const grantEntry = await auditLog.getEntry(0);
      expect(grantEntry.patient).to.equal(patient.address);
      expect(grantEntry.actor).to.equal(patient.address);
      expect(grantEntry.action).to.equal(await accessControl.ACTION_GRANT());

      const revokeEntry = await auditLog.getEntry(1);
      expect(revokeEntry.action).to.equal(await accessControl.ACTION_REVOKE());
    });

    it("rejects unauthenticated writers", async function () {
      await expect(
        auditLog
          .connect(stranger)
          .logAction(
            stranger.address,
            patient.address,
            ethers.id("HACK"),
            RECORD_A,
            ethers.ZeroHash
          )
      ).to.be.revertedWith("AuditLog: not writer");
    });
  });
});
