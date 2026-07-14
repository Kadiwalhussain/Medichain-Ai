// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title AuditLog
 * @notice Append-only, queryable trail of MediChain state changes.
 * @dev Only authorized writers (AccessControl / PatientRecords) can append.
 *      Never store sensitive medical content — metadata / hashes only.
 */
contract AuditLog {
    struct Entry {
        uint256 id;
        address actor;
        address patient;
        bytes32 action;
        bytes32 recordId;
        bytes32 dataHash;
        uint256 timestamp;
    }

    address public owner;
    mapping(address => bool) public isWriter;

    Entry[] private _entries;

    event WriterUpdated(address indexed writer, bool allowed);
    event ActionLogged(
        uint256 indexed id,
        address indexed actor,
        address indexed patient,
        bytes32 action,
        bytes32 recordId,
        bytes32 dataHash,
        uint256 timestamp
    );

    modifier onlyOwner() {
        require(msg.sender == owner, "AuditLog: not owner");
        _;
    }

    modifier onlyWriter() {
        require(isWriter[msg.sender] || msg.sender == owner, "AuditLog: not writer");
        _;
    }

    constructor() {
        owner = msg.sender;
        isWriter[msg.sender] = true;
    }

    function setWriter(address writer, bool allowed) external onlyOwner {
        require(writer != address(0), "AuditLog: zero address");
        isWriter[writer] = allowed;
        emit WriterUpdated(writer, allowed);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "AuditLog: zero address");
        owner = newOwner;
    }

    /**
     * @notice Append an audit entry. Called by protocol contracts on every state change.
     * @param actor Address that initiated the action
     * @param patient Patient whose vault is affected
     * @param action Short action tag (e.g. keccak256("GRANT_ACCESS"))
     * @param recordId Record identifier (bytes32(0) for vault-wide)
     * @param dataHash Optional content/metadata hash
     */
    function logAction(
        address actor,
        address patient,
        bytes32 action,
        bytes32 recordId,
        bytes32 dataHash
    ) external onlyWriter returns (uint256 id) {
        id = _entries.length;
        uint256 ts = block.timestamp;
        _entries.push(
            Entry({
                id: id,
                actor: actor,
                patient: patient,
                action: action,
                recordId: recordId,
                dataHash: dataHash,
                timestamp: ts
            })
        );
        emit ActionLogged(id, actor, patient, action, recordId, dataHash, ts);
    }

    function totalEntries() external view returns (uint256) {
        return _entries.length;
    }

    function getEntry(uint256 id) external view returns (Entry memory) {
        require(id < _entries.length, "AuditLog: invalid id");
        return _entries[id];
    }

    function getEntries(
        uint256 offset,
        uint256 limit
    ) external view returns (Entry[] memory page) {
        uint256 total = _entries.length;
        if (offset >= total) {
            return new Entry[](0);
        }
        uint256 end = offset + limit;
        if (end > total) end = total;
        uint256 size = end - offset;
        page = new Entry[](size);
        for (uint256 i = 0; i < size; i++) {
            page[i] = _entries[offset + i];
        }
    }

    function getEntriesForPatient(
        address patient,
        uint256 maxCount
    ) external view returns (Entry[] memory) {
        uint256 total = _entries.length;
        uint256 count = 0;
        for (uint256 i = 0; i < total && count < maxCount; i++) {
            if (_entries[total - 1 - i].patient == patient) {
                count++;
            }
        }
        Entry[] memory result = new Entry[](count);
        uint256 idx = 0;
        for (uint256 i = 0; i < total && idx < count; i++) {
            Entry storage e = _entries[total - 1 - i];
            if (e.patient == patient) {
                result[idx] = e;
                idx++;
            }
        }
        return result;
    }

    /**
     * @notice Filter patient entries by action type (e.g. EMERGENCY_ACCESS).
     */
    function getEntriesForPatientByAction(
        address patient,
        bytes32 action,
        uint256 maxCount
    ) external view returns (Entry[] memory) {
        uint256 total = _entries.length;
        uint256 count = 0;
        for (uint256 i = 0; i < total && count < maxCount; i++) {
            Entry storage e = _entries[total - 1 - i];
            if (e.patient == patient && e.action == action) {
                count++;
            }
        }
        Entry[] memory result = new Entry[](count);
        uint256 idx = 0;
        for (uint256 i = 0; i < total && idx < count; i++) {
            Entry storage e = _entries[total - 1 - i];
            if (e.patient == patient && e.action == action) {
                result[idx] = e;
                idx++;
            }
        }
        return result;
    }
}
