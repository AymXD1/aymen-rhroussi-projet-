class AppConstants {
  static const String contractAddress = "0x960fb7369B3890ed8EdCE84bE6e0e18200BaAb83";
  static const String doctorAddress = "0xDF2FD455d94E876108Ab7EB92A84511c5D38dD10";
  static const String contractAbi = '''
[
    {
      "inputs": [],
      "stateMutability": "nonpayable",
      "type": "constructor"
    },
    {
      "inputs": [{"internalType": "uint256","name": "length","type": "uint256"}],
      "name": "ECDSAInvalidSignatureLength",
      "type": "error"
    },
    {
      "inputs": [{"internalType": "bytes32","name": "s","type": "bytes32"}],
      "name": "ECDSAInvalidSignatureS",
      "type": "error"
    },
    {
      "inputs": [{"internalType": "address","name": "owner","type": "address"}],
      "name": "OwnableInvalidOwner",
      "type": "error"
    },
    {
      "inputs": [{"internalType": "address","name": "account","type": "address"}],
      "name": "OwnableUnauthorizedAccount",
      "type": "error"
    },
    {
      "anonymous": false,
      "inputs": [
        {"indexed": true, "internalType": "address", "name": "patient", "type": "address"},
        {"indexed": true, "internalType": "address", "name": "doctor", "type": "address"}
      ],
      "name": "DoctorAuthorized",
      "type": "event"
    },
    {
      "anonymous": false,
      "inputs": [
        {"indexed": true, "internalType": "address", "name": "patient", "type": "address"},
        {"indexed": true, "internalType": "address", "name": "doctor", "type": "address"}
      ],
      "name": "DoctorRevoked",
      "type": "event"
    },
    {
      "anonymous": false,
      "inputs": [
        {"indexed": true, "internalType": "address", "name": "patient", "type": "address"},
        {"indexed": false, "internalType": "uint256", "name": "index", "type": "uint256"},
        {"indexed": true, "internalType": "address", "name": "addedBy", "type": "address"}
      ],
      "name": "RecordAdded",
      "type": "event"
    },
    {
      "anonymous": false,
      "inputs": [
        {"indexed": true, "internalType": "address", "name": "patient", "type": "address"},
        {"indexed": false, "internalType": "uint256", "name": "index", "type": "uint256"},
        {"indexed": true, "internalType": "address", "name": "deletedBy", "type": "address"}
      ],
      "name": "RecordDeleted",
      "type": "event"
    },
    {
      "inputs": [
        {"internalType": "address", "name": "_patient", "type": "address"},
        {"internalType": "string", "name": "_title", "type": "string"},
        {"internalType": "string", "name": "_dataHash", "type": "string"}
      ],
      "name": "addRecord",
      "outputs": [],
      "stateMutability": "nonpayable",
      "type": "function"
    },
    {
      "inputs": [{"internalType": "address", "name": "_doctor", "type": "address"}],
      "name": "authorizeDoctor",
      "outputs": [],
      "stateMutability": "nonpayable",
      "type": "function"
    },
    {
      "inputs": [
        {"internalType": "address", "name": "_patient", "type": "address"},
        {"internalType": "uint256", "name": "_index", "type": "uint256"}
      ],
      "name": "deleteRecord",
      "outputs": [],
      "stateMutability": "nonpayable",
      "type": "function"
    },
    {
      "inputs": [{"internalType": "address", "name": "_patient", "type": "address"}],
      "name": "getAuthorizedDoctors",
      "outputs": [{"internalType": "address[]", "name": "", "type": "address[]"}],
      "stateMutability": "view",
      "type": "function"
    },
    {
      "inputs": [{"internalType": "address", "name": "_doctor", "type": "address"}],
      "name": "getDoctorPatients",
      "outputs": [{"internalType": "address[]", "name": "", "type": "address[]"}],
      "stateMutability": "view",
      "type": "function"
    },
    {
      "inputs": [
        {"internalType": "address", "name": "_patient", "type": "address"},
        {"internalType": "uint256", "name": "_index", "type": "uint256"}
      ],
      "name": "getRecord",
      "outputs": [
        {
          "components": [
            {"internalType": "string", "name": "title", "type": "string"},
            {"internalType": "string", "name": "dataHash", "type": "string"},
            {"internalType": "uint256", "name": "timestamp", "type": "uint256"},
            {"internalType": "address", "name": "addedBy", "type": "address"},
            {"internalType": "bool", "name": "isDeleted", "type": "bool"}
          ],
          "internalType": "struct HealthRecord.Record",
          "name": "",
          "type": "tuple"
        }
      ],
      "stateMutability": "view",
      "type": "function"
    },
    {
      "inputs": [{"internalType": "address", "name": "_patient", "type": "address"}],
      "name": "getRecordCount",
      "outputs": [{"internalType": "uint256", "name": "", "type": "uint256"}],
      "stateMutability": "view",
      "type": "function"
    },
    {
      "inputs": [{"internalType": "address", "name": "_doctor", "type": "address"}],
      "name": "revokeDoctor",
      "outputs": [],
      "stateMutability": "nonpayable",
      "type": "function"
    }
]
''';
}
