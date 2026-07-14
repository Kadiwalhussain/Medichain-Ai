// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AuditLog.sol";

/**
 * @title AccessControlRegistry
 * @notice Patient-controlled permission registry + emergency critical-info access.
 * @dev Critical clinical strings for emergencies are hashed on-chain; full text lives off-chain.
 */
contract AccessControlRegistry {
    bytes32 public constant ALL_RECORDS = bytes32(0);
    bytes32 public constant EMERGENCY_RECORD = keccak256("EMERGENCY_CRITICAL");

    bytes32 public constant ACTION_GRANT = keccak256("GRANT_ACCESS");
    bytes32 public constant ACTION_REVOKE = keccak256("REVOKE_ACCESS");
    bytes32 public constant ACTION_EMERGENCY = keccak256("EMERGENCY_ACCESS");
    bytes32 public constant ACTION_CRITICAL_UPDATE = keccak256("CRITICAL_INFO_UPDATE");

    struct Permission {
        address patient;
        address provider;
        bytes32 recordId;
        uint256 expiryTimestamp; // 0 = no expiry
        bool active;
        uint256 grantedAt;
    }

    /// @notice Smaller on-chain critical-info commitment (not full clinical free text).
    struct CriticalInfo {
        bytes32 bloodGroupHash;
        bytes32 allergiesHash;
        bytes32 chronicConditionsHash;
        bytes32 medicationsHash;
        bytes32 payloadHash; // keccak of concatenated off-chain payload
        bool published;
        uint256 updatedAt;
    }

    struct EmergencyGrant {
        address patient;
        address provider;
        uint256 expiryTimestamp;
        bool active;
        uint256 grantedAt;
    }

    AuditLog public immutable auditLog;

    mapping(address => mapping(address => mapping(bytes32 => Permission)))
        private _permissions;
    mapping(address => Permission[]) private _patientPermissions;
    mapping(address => mapping(address => mapping(bytes32 => uint256)))
        private _listIndex;

    mapping(address => CriticalInfo) private _criticalInfo;
    mapping(address => mapping(address => EmergencyGrant)) private _emergencyGrants;
    mapping(address => EmergencyGrant[]) private _patientEmergencyGrants;

    event AccessGranted(
        address indexed patient,
        address indexed provider,
        bytes32 indexed recordId,
        uint256 expiryTimestamp
    );

    event AccessRevoked(
        address indexed patient,
        address indexed provider,
        bytes32 indexed recordId
    );

    event CriticalInfoUpdated(address indexed patient, bytes32 payloadHash);

    event EmergencyAccessGranted(
        address indexed patient,
        address indexed provider,
        uint256 expiryTimestamp,
        uint256 durationSeconds
    );

    constructor(address auditLogAddress) {
        require(auditLogAddress != address(0), "AccessControl: zero audit");
        auditLog = AuditLog(auditLogAddress);
    }

    // ─── Standard grants ─────────────────────────────────────────────

    function grantAccess(
        address providerAddress,
        bytes32 recordId,
        uint256 expiryTimestamp
    ) external {
        require(providerAddress != address(0), "AccessControl: zero provider");
        require(providerAddress != msg.sender, "AccessControl: self grant");
        if (expiryTimestamp != 0) {
            require(
                expiryTimestamp > block.timestamp,
                "AccessControl: expiry past"
            );
        }

        address patient = msg.sender;
        Permission storage p = _permissions[patient][providerAddress][recordId];
        p.patient = patient;
        p.provider = providerAddress;
        p.recordId = recordId;
        p.expiryTimestamp = expiryTimestamp;
        p.active = true;
        p.grantedAt = block.timestamp;

        uint256 idx = _listIndex[patient][providerAddress][recordId];
        if (idx == 0) {
            _patientPermissions[patient].push(p);
            _listIndex[patient][providerAddress][recordId] = _patientPermissions[
                patient
            ].length;
        } else {
            _patientPermissions[patient][idx - 1] = p;
        }

        emit AccessGranted(
            patient,
            providerAddress,
            recordId,
            expiryTimestamp
        );

        auditLog.logAction(
            msg.sender,
            patient,
            ACTION_GRANT,
            recordId,
            keccak256(abi.encodePacked(providerAddress, expiryTimestamp))
        );
    }

    function revokeAccess(
        address providerAddress,
        bytes32 recordId
    ) external {
        address patient = msg.sender;
        Permission storage p = _permissions[patient][providerAddress][recordId];
        require(p.active, "AccessControl: not active");

        p.active = false;
        uint256 idx = _listIndex[patient][providerAddress][recordId];
        if (idx > 0) {
            _patientPermissions[patient][idx - 1].active = false;
        }

        emit AccessRevoked(patient, providerAddress, recordId);

        auditLog.logAction(
            msg.sender,
            patient,
            ACTION_REVOKE,
            recordId,
            keccak256(abi.encodePacked(providerAddress))
        );
    }

    function hasAccess(
        address provider,
        address patient,
        bytes32 recordId
    ) public view returns (bool) {
        if (_isValid(_permissions[patient][provider][recordId])) {
            return true;
        }
        if (
            recordId != ALL_RECORDS &&
            _isValid(_permissions[patient][provider][ALL_RECORDS])
        ) {
            return true;
        }
        // Emergency grant covers critical subset only
        if (
            recordId == EMERGENCY_RECORD || recordId == ALL_RECORDS
        ) {
            if (hasEmergencyAccess(provider, patient)) return true;
        }
        return false;
    }

    function getPermission(
        address patient,
        address provider,
        bytes32 recordId
    ) external view returns (Permission memory) {
        return _permissions[patient][provider][recordId];
    }

    function getPermissionCount(
        address patient
    ) external view returns (uint256) {
        return _patientPermissions[patient].length;
    }

    function getPermissionAt(
        address patient,
        uint256 index
    ) external view returns (Permission memory) {
        return _patientPermissions[patient][index];
    }

    function getPermissionsForPatient(
        address patient,
        bool includeInactive
    ) external view returns (Permission[] memory) {
        Permission[] storage all = _patientPermissions[patient];
        if (includeInactive) {
            Permission[] memory copy = new Permission[](all.length);
            for (uint256 i = 0; i < all.length; i++) {
                copy[i] = all[i];
            }
            return copy;
        }

        uint256 activeCount = 0;
        for (uint256 i = 0; i < all.length; i++) {
            if (_isValid(all[i])) activeCount++;
        }

        Permission[] memory active = new Permission[](activeCount);
        uint256 j = 0;
        for (uint256 i = 0; i < all.length; i++) {
            if (_isValid(all[i])) {
                active[j] = all[i];
                j++;
            }
        }
        return active;
    }

    // ─── Critical info + emergency ───────────────────────────────────

    /**
     * @notice Patient publishes critical-info commitments (hashes only).
     */
    function setCriticalInfo(
        bytes32 bloodGroupHash,
        bytes32 allergiesHash,
        bytes32 chronicConditionsHash,
        bytes32 medicationsHash,
        bytes32 payloadHash
    ) external {
        CriticalInfo storage c = _criticalInfo[msg.sender];
        c.bloodGroupHash = bloodGroupHash;
        c.allergiesHash = allergiesHash;
        c.chronicConditionsHash = chronicConditionsHash;
        c.medicationsHash = medicationsHash;
        c.payloadHash = payloadHash;
        c.published = true;
        c.updatedAt = block.timestamp;

        emit CriticalInfoUpdated(msg.sender, payloadHash);

        auditLog.logAction(
            msg.sender,
            msg.sender,
            ACTION_CRITICAL_UPDATE,
            EMERGENCY_RECORD,
            payloadHash
        );
    }

    function getCriticalInfo(
        address patient
    ) external view returns (CriticalInfo memory) {
        return _criticalInfo[patient];
    }

    function isCriticalInfoPublished(
        address patient
    ) external view returns (bool) {
        return _criticalInfo[patient].published;
    }

    /**
     * @notice Time-boxed emergency access to critical-info subset.
     * @dev Caller must be the provider. Patient must have published critical info.
     *      Logs ACTION_EMERGENCY distinctly in AuditLog.
     */
    function emergencyAccess(
        address patientAddress,
        address providerAddress,
        uint256 durationSeconds
    ) external {
        require(patientAddress != address(0), "AccessControl: zero patient");
        require(providerAddress != address(0), "AccessControl: zero provider");
        require(msg.sender == providerAddress, "AccessControl: provider only");
        require(
            providerAddress != patientAddress,
            "AccessControl: self emergency"
        );
        require(durationSeconds > 0, "AccessControl: zero duration");
        require(durationSeconds <= 7 days, "AccessControl: duration too long");
        require(
            _criticalInfo[patientAddress].published,
            "AccessControl: no critical info"
        );

        uint256 expiry = block.timestamp + durationSeconds;
        EmergencyGrant storage g = _emergencyGrants[patientAddress][
            providerAddress
        ];
        bool first = !g.active && g.grantedAt == 0;
        g.patient = patientAddress;
        g.provider = providerAddress;
        g.expiryTimestamp = expiry;
        g.active = true;
        g.grantedAt = block.timestamp;

        if (first) {
            _patientEmergencyGrants[patientAddress].push(g);
        } else {
            // update last matching entry if present
            EmergencyGrant[] storage list = _patientEmergencyGrants[
                patientAddress
            ];
            bool updated;
            for (uint256 i = 0; i < list.length; i++) {
                if (list[i].provider == providerAddress) {
                    list[i] = g;
                    updated = true;
                    break;
                }
            }
            if (!updated) {
                list.push(g);
            }
        }

        // Also mirror as EMERGENCY_RECORD permission for hasAccess compatibility
        Permission storage p = _permissions[patientAddress][providerAddress][
            EMERGENCY_RECORD
        ];
        p.patient = patientAddress;
        p.provider = providerAddress;
        p.recordId = EMERGENCY_RECORD;
        p.expiryTimestamp = expiry;
        p.active = true;
        p.grantedAt = block.timestamp;

        uint256 idx = _listIndex[patientAddress][providerAddress][
            EMERGENCY_RECORD
        ];
        if (idx == 0) {
            _patientPermissions[patientAddress].push(p);
            _listIndex[patientAddress][providerAddress][
                EMERGENCY_RECORD
            ] = _patientPermissions[patientAddress].length;
        } else {
            _patientPermissions[patientAddress][idx - 1] = p;
        }

        emit EmergencyAccessGranted(
            patientAddress,
            providerAddress,
            expiry,
            durationSeconds
        );

        auditLog.logAction(
            providerAddress,
            patientAddress,
            ACTION_EMERGENCY,
            EMERGENCY_RECORD,
            keccak256(abi.encodePacked(providerAddress, durationSeconds, expiry))
        );
    }

    function hasEmergencyAccess(
        address provider,
        address patient
    ) public view returns (bool) {
        EmergencyGrant storage g = _emergencyGrants[patient][provider];
        if (!g.active) return false;
        if (block.timestamp > g.expiryTimestamp) return false;
        return true;
    }

    function getEmergencyGrant(
        address patient,
        address provider
    ) external view returns (EmergencyGrant memory) {
        return _emergencyGrants[patient][provider];
    }

    function getEmergencyGrantCount(
        address patient
    ) external view returns (uint256) {
        return _patientEmergencyGrants[patient].length;
    }

    function getEmergencyGrantAt(
        address patient,
        uint256 index
    ) external view returns (EmergencyGrant memory) {
        return _patientEmergencyGrants[patient][index];
    }

    function _isValid(Permission storage p) internal view returns (bool) {
        if (!p.active) return false;
        if (p.expiryTimestamp != 0 && block.timestamp > p.expiryTimestamp) {
            return false;
        }
        return true;
    }

    function _isValid(Permission memory p) internal view returns (bool) {
        if (!p.active) return false;
        if (p.expiryTimestamp != 0 && block.timestamp > p.expiryTimestamp) {
            return false;
        }
        return true;
    }
}
