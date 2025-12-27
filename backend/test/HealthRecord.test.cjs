const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("HealthRecord", function () {
    let HealthRecord;
    let healthRecord;
    let owner;
    let patient;
    let doctor;
    let stranger;

    beforeEach(async function () {
        [owner, patient, doctor, stranger] = await ethers.getSigners();
        HealthRecord = await ethers.getContractFactory("HealthRecord");
        healthRecord = await HealthRecord.deploy();
    });

    it("Should allow a patient to add a record", async function () {
        await healthRecord.connect(patient).addRecord(patient.address, "Hash1");
        const count = await healthRecord.connect(patient).getRecordCount(patient.address);
        expect(count).to.equal(1);

        const record = await healthRecord.connect(patient).getRecord(patient.address, 0);
        expect(record.dataHash).to.equal("Hash1");
        expect(record.addedBy).to.equal(patient.address);
    });

    it("Should allow a patient to modify their own record", async function () {
        await healthRecord.connect(patient).addRecord(patient.address, "Hash1");
        await healthRecord.connect(patient).updateRecord(patient.address, 0, "Hash1-Modified");

        const record = await healthRecord.connect(patient).getRecord(patient.address, 0);
        expect(record.dataHash).to.equal("Hash1-Modified");
    });

    it("Should NOT allow a doctor to modify without authorization", async function () {
        await healthRecord.connect(patient).addRecord(patient.address, "Hash1");
        await expect(
            healthRecord.connect(doctor).updateRecord(patient.address, 0, "Hash1-Hacked")
        ).to.be.revertedWith("Not authorized");
    });

    it("Should allow a doctor to modify AFTER authorization", async function () {
        await healthRecord.connect(patient).addRecord(patient.address, "Hash1");

        // Authorize
        await healthRecord.connect(patient).authorizeDoctor(doctor.address);

        // Doctor modifies
        await healthRecord.connect(doctor).updateRecord(patient.address, 0, "Hash1-ByDoctor");

        const record = await healthRecord.connect(patient).getRecord(patient.address, 0);
        expect(record.dataHash).to.equal("Hash1-ByDoctor");
        expect(record.addedBy).to.equal(doctor.address);
    });

    it("Should allow revoking authorization", async function () {
        await healthRecord.connect(patient).authorizeDoctor(doctor.address);
        await healthRecord.connect(patient).revokeDoctor(doctor.address);

        await expect(
            healthRecord.connect(doctor).addRecord(patient.address, "Hash2")
        ).to.be.revertedWith("Not authorized");
    });
});
