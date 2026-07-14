// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AccessControl.sol";
import "./AuditLog.sol";

/**
 * @title PatientRecords
 * @notice On-chain index of patient medical record metadata (never clinical content).
 * @dev Stores recordId, IPFS CID hash, timestamp, uploader.
 *      Writes allowed only for the patient or an AccessControl-authorized address.
 */
contract PatientRecords {
    bytes32 public constant ACTION_UPLOAD = keccak256("UPLOAD_RECORD");

    struct Record {
        bytes32 recordId;
        bytes32 ipfsCidHash;
        uint256 uploadTimestamp;
        address uploader;
    }

    AuditLog public immutable auditLog;
    AccessControlRegistry public immutable accessControl;

    /// patient => records
    mapping(address => Record[]) private _records;

    /// patient => recordId => index+1 (0 = missing)
    mapping(address => mapping(bytes32 => uint256)) private _recordIndex;

    event RecordUploaded(
        address indexed patient,
        bytes32 indexed recordId,
        bytes32 ipfsCidHash,
        address indexed uploader,
        uint256 timestamp
    );

    constructor(address auditLogAddress, address accessControlAddress) {
        require(auditLogAddress != address(0), "PatientRecords: zero audit");
        require(
            accessControlAddress != address(0),
            "PatientRecords: zero access"
        );
        auditLog = AuditLog(auditLogAddress);
        accessControl = AccessControlRegistry(accessControlAddress);
    }

    modifier canWrite(address patient, bytes32 recordId) {
        require(
            msg.sender == patient ||
                accessControl.hasAccess(msg.sender, patient, recordId),
            "PatientRecords: not authorized"
        );
        _;
    }

    /**
     * @notice Add a new record metadata entry for `patient`.
     * @param patient Vault owner
     * @param recordId Unique record id (e.g. keccak256 of off-chain id)
     * @param ipfsCidHash keccak256 of the IPFS CID (not the CID string in clear if preferred)
     */
    function addRecord(
        address patient,
        bytes32 recordId,
        bytes32 ipfsCidHash
    ) external canWrite(patient, recordId) {
        require(patient != address(0), "PatientRecords: zero patient");
        require(recordId != bytes32(0), "PatientRecords: zero recordId");
        require(ipfsCidHash != bytes32(0), "PatientRecords: zero cid");
        require(
            _recordIndex[patient][recordId] == 0,
            "PatientRecords: exists"
        );

        Record memory rec = Record({
            recordId: recordId,
            ipfsCidHash: ipfsCidHash,
            uploadTimestamp: block.timestamp,
            uploader: msg.sender
        });

        _records[patient].push(rec);
        _recordIndex[patient][recordId] = _records[patient].length;

        emit RecordUploaded(
            patient,
            recordId,
            ipfsCidHash,
            msg.sender,
            block.timestamp
        );

        auditLog.logAction(
            msg.sender,
            patient,
            ACTION_UPLOAD,
            recordId,
            ipfsCidHash
        );
    }

    /**
     * @notice Update IPFS hash for an existing record (re-encrypt / re-pin).
     */
    function updateRecordCid(
        address patient,
        bytes32 recordId,
        bytes32 newIpfsCidHash
    ) external canWrite(patient, recordId) {
        require(newIpfsCidHash != bytes32(0), "PatientRecords: zero cid");
        uint256 idx = _recordIndex[patient][recordId];
        require(idx > 0, "PatientRecords: missing");

        Record storage rec = _records[patient][idx - 1];
        rec.ipfsCidHash = newIpfsCidHash;
        rec.uploadTimestamp = block.timestamp;
        rec.uploader = msg.sender;

        emit RecordUploaded(
            patient,
            recordId,
            newIpfsCidHash,
            msg.sender,
            block.timestamp
        );

        auditLog.logAction(
            msg.sender,
            patient,
            ACTION_UPLOAD,
            recordId,
            newIpfsCidHash
        );
    }

    function getRecordCount(address patient) external view returns (uint256) {
        return _records[patient].length;
    }

    function getRecord(
        address patient,
        bytes32 recordId
    ) external view returns (Record memory) {
        uint256 idx = _recordIndex[patient][recordId];
        require(idx > 0, "PatientRecords: missing");
        return _records[patient][idx - 1];
    }

    function getRecordAt(
        address patient,
        uint256 index
    ) external view returns (Record memory) {
        return _records[patient][index];
    }

    function getRecords(
        address patient
    ) external view returns (Record[] memory) {
        return _records[patient];
    }

    function recordExists(
        address patient,
        bytes32 recordId
    ) external view returns (bool) {
        return _recordIndex[patient][recordId] != 0;
    }
}
