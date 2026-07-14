/** Minimal ABIs for MediChain contracts. */

export const patientRecordsAbi = [
  {
    type: "function",
    name: "addRecord",
    stateMutability: "nonpayable",
    inputs: [
      { name: "patient", type: "address" },
      { name: "recordId", type: "bytes32" },
      { name: "ipfsCidHash", type: "bytes32" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "getRecord",
    stateMutability: "view",
    inputs: [
      { name: "patient", type: "address" },
      { name: "recordId", type: "bytes32" },
    ],
    outputs: [
      {
        name: "",
        type: "tuple",
        components: [
          { name: "recordId", type: "bytes32" },
          { name: "ipfsCidHash", type: "bytes32" },
          { name: "uploadTimestamp", type: "uint256" },
          { name: "uploader", type: "address" },
        ],
      },
    ],
  },
  {
    type: "function",
    name: "recordExists",
    stateMutability: "view",
    inputs: [
      { name: "patient", type: "address" },
      { name: "recordId", type: "bytes32" },
    ],
    outputs: [{ name: "", type: "bool" }],
  },
  {
    type: "function",
    name: "getRecords",
    stateMutability: "view",
    inputs: [{ name: "patient", type: "address" }],
    outputs: [
      {
        name: "",
        type: "tuple[]",
        components: [
          { name: "recordId", type: "bytes32" },
          { name: "ipfsCidHash", type: "bytes32" },
          { name: "uploadTimestamp", type: "uint256" },
          { name: "uploader", type: "address" },
        ],
      },
    ],
  },
  {
    type: "event",
    name: "RecordUploaded",
    inputs: [
      { name: "patient", type: "address", indexed: true },
      { name: "recordId", type: "bytes32", indexed: true },
      { name: "ipfsCidHash", type: "bytes32", indexed: false },
      { name: "uploader", type: "address", indexed: true },
      { name: "timestamp", type: "uint256", indexed: false },
    ],
  },
] as const;

export const accessControlAbi = [
  {
    type: "function",
    name: "hasAccess",
    stateMutability: "view",
    inputs: [
      { name: "provider", type: "address" },
      { name: "patient", type: "address" },
      { name: "recordId", type: "bytes32" },
    ],
    outputs: [{ name: "", type: "bool" }],
  },
  {
    type: "function",
    name: "grantAccess",
    stateMutability: "nonpayable",
    inputs: [
      { name: "providerAddress", type: "address" },
      { name: "recordId", type: "bytes32" },
      { name: "expiryTimestamp", type: "uint256" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "revokeAccess",
    stateMutability: "nonpayable",
    inputs: [
      { name: "providerAddress", type: "address" },
      { name: "recordId", type: "bytes32" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "getPermissionsForPatient",
    stateMutability: "view",
    inputs: [
      { name: "patient", type: "address" },
      { name: "includeInactive", type: "bool" },
    ],
    outputs: [
      {
        name: "",
        type: "tuple[]",
        components: [
          { name: "patient", type: "address" },
          { name: "provider", type: "address" },
          { name: "recordId", type: "bytes32" },
          { name: "expiryTimestamp", type: "uint256" },
          { name: "active", type: "bool" },
          { name: "grantedAt", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "function",
    name: "ALL_RECORDS",
    stateMutability: "view",
    inputs: [],
    outputs: [{ name: "", type: "bytes32" }],
  },
  {
    type: "function",
    name: "EMERGENCY_RECORD",
    stateMutability: "view",
    inputs: [],
    outputs: [{ name: "", type: "bytes32" }],
  },
  {
    type: "function",
    name: "ACTION_EMERGENCY",
    stateMutability: "view",
    inputs: [],
    outputs: [{ name: "", type: "bytes32" }],
  },
  {
    type: "function",
    name: "setCriticalInfo",
    stateMutability: "nonpayable",
    inputs: [
      { name: "bloodGroupHash", type: "bytes32" },
      { name: "allergiesHash", type: "bytes32" },
      { name: "chronicConditionsHash", type: "bytes32" },
      { name: "medicationsHash", type: "bytes32" },
      { name: "payloadHash", type: "bytes32" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "getCriticalInfo",
    stateMutability: "view",
    inputs: [{ name: "patient", type: "address" }],
    outputs: [
      {
        name: "",
        type: "tuple",
        components: [
          { name: "bloodGroupHash", type: "bytes32" },
          { name: "allergiesHash", type: "bytes32" },
          { name: "chronicConditionsHash", type: "bytes32" },
          { name: "medicationsHash", type: "bytes32" },
          { name: "payloadHash", type: "bytes32" },
          { name: "published", type: "bool" },
          { name: "updatedAt", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "function",
    name: "isCriticalInfoPublished",
    stateMutability: "view",
    inputs: [{ name: "patient", type: "address" }],
    outputs: [{ name: "", type: "bool" }],
  },
  {
    type: "function",
    name: "emergencyAccess",
    stateMutability: "nonpayable",
    inputs: [
      { name: "patientAddress", type: "address" },
      { name: "providerAddress", type: "address" },
      { name: "durationSeconds", type: "uint256" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "hasEmergencyAccess",
    stateMutability: "view",
    inputs: [
      { name: "provider", type: "address" },
      { name: "patient", type: "address" },
    ],
    outputs: [{ name: "", type: "bool" }],
  },
  {
    type: "function",
    name: "getEmergencyGrant",
    stateMutability: "view",
    inputs: [
      { name: "patient", type: "address" },
      { name: "provider", type: "address" },
    ],
    outputs: [
      {
        name: "",
        type: "tuple",
        components: [
          { name: "patient", type: "address" },
          { name: "provider", type: "address" },
          { name: "expiryTimestamp", type: "uint256" },
          { name: "active", type: "bool" },
          { name: "grantedAt", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "event",
    name: "EmergencyAccessGranted",
    inputs: [
      { name: "patient", type: "address", indexed: true },
      { name: "provider", type: "address", indexed: true },
      { name: "expiryTimestamp", type: "uint256", indexed: false },
      { name: "durationSeconds", type: "uint256", indexed: false },
    ],
  },
] as const;

export const auditLogAbi = [
  {
    type: "function",
    name: "totalEntries",
    stateMutability: "view",
    inputs: [],
    outputs: [{ name: "", type: "uint256" }],
  },
  {
    type: "function",
    name: "getEntry",
    stateMutability: "view",
    inputs: [{ name: "id", type: "uint256" }],
    outputs: [
      {
        name: "",
        type: "tuple",
        components: [
          { name: "id", type: "uint256" },
          { name: "actor", type: "address" },
          { name: "patient", type: "address" },
          { name: "action", type: "bytes32" },
          { name: "recordId", type: "bytes32" },
          { name: "dataHash", type: "bytes32" },
          { name: "timestamp", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "function",
    name: "getEntries",
    stateMutability: "view",
    inputs: [
      { name: "offset", type: "uint256" },
      { name: "limit", type: "uint256" },
    ],
    outputs: [
      {
        name: "page",
        type: "tuple[]",
        components: [
          { name: "id", type: "uint256" },
          { name: "actor", type: "address" },
          { name: "patient", type: "address" },
          { name: "action", type: "bytes32" },
          { name: "recordId", type: "bytes32" },
          { name: "dataHash", type: "bytes32" },
          { name: "timestamp", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "function",
    name: "getEntriesForPatient",
    stateMutability: "view",
    inputs: [
      { name: "patient", type: "address" },
      { name: "maxCount", type: "uint256" },
    ],
    outputs: [
      {
        name: "",
        type: "tuple[]",
        components: [
          { name: "id", type: "uint256" },
          { name: "actor", type: "address" },
          { name: "patient", type: "address" },
          { name: "action", type: "bytes32" },
          { name: "recordId", type: "bytes32" },
          { name: "dataHash", type: "bytes32" },
          { name: "timestamp", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "event",
    name: "ActionLogged",
    inputs: [
      { name: "id", type: "uint256", indexed: true },
      { name: "actor", type: "address", indexed: true },
      { name: "patient", type: "address", indexed: true },
      { name: "action", type: "bytes32", indexed: false },
      { name: "recordId", type: "bytes32", indexed: false },
      { name: "dataHash", type: "bytes32", indexed: false },
      { name: "timestamp", type: "uint256", indexed: false },
    ],
  },
] as const;

/** Known action tags (keccak256 of labels used on-chain). */
export const AUDIT_ACTIONS = {
  GRANT_ACCESS: "GRANT_ACCESS",
  REVOKE_ACCESS: "REVOKE_ACCESS",
  UPLOAD_RECORD: "UPLOAD_RECORD",
  EMERGENCY_ACCESS: "EMERGENCY_ACCESS",
  CRITICAL_INFO_UPDATE: "CRITICAL_INFO_UPDATE",
  VIEW: "VIEW",
} as const;
