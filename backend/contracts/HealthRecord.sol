// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

contract HealthRecord is Ownable {
    // Ajoute les fonctions de MessageHashUtils à bytes32 (toEthSignedMessageHash, etc.)
    using MessageHashUtils for bytes32;

    struct Record {
        string title;         // Titre du dossier
        string dataHash;      // ex : hash IPFS / CID des données médicales chiffrées
        uint256 timestamp;
        address addedBy;      // médecin ou patient
        bool isDeleted;       // Status de suppression (Soft Delete)
    }

    // patient => liste de dossiers
    mapping(address => Record[]) private records;

    // patient => médecin autorisé ? (Vérification rapide O(1))
    mapping(address => mapping(address => bool)) private authorizedDoctors;

    // patient => liste des médecins (Pour l'affichage côté Patient)
    mapping(address => address[]) private patientDoctors;

    // médecin => liste des patients (Pour l'affichage côté Médecin)
    mapping(address => address[]) private doctorPatients;

    event DoctorAuthorized(address indexed patient, address indexed doctor);
    event DoctorRevoked(address indexed patient, address indexed doctor);
    event RecordUpdated(address indexed patient, uint256 index, address indexed modifiedBy);
    event RecordAdded(address indexed patient, uint256 index, address indexed addedBy);
    event RecordDeleted(address indexed patient, uint256 index, address indexed deletedBy);

    // ----------- CONSTRUCTEUR -----------

    // Ownable v5 demande un owner initial dans son constructeur
    constructor() Ownable(msg.sender) {
        // rien de plus à faire ici
    }

    // ----------- MODIFIER -----------

    modifier onlySelfOrDoctor(address _patient) {
        require(
            msg.sender == _patient || authorizedDoctors[_patient][msg.sender],
            "Not authorized"
        );
        _;
    }

    // ----------- GESTION DES DROITS -----------

    /// @notice Le patient autorise un medecin à acceder/modifier ses données
    function authorizeDoctor(address _doctor) external {
        require(_doctor != address(0), "Invalid doctor");
        require(!authorizedDoctors[msg.sender][_doctor], "Already authorized"); // Évite les doublons

        authorizedDoctors[msg.sender][_doctor] = true;
        patientDoctors[msg.sender].push(_doctor); 
        doctorPatients[_doctor].push(msg.sender); // Ajout réciproque

        emit DoctorAuthorized(msg.sender, _doctor);
    }

    /// @notice Le patient révoque l'accès d'un médecin
    function revokeDoctor(address _doctor) external {
        require(authorizedDoctors[msg.sender][_doctor], "Not authorized");

        authorizedDoctors[msg.sender][_doctor] = false;

        // Retirer de la liste des médecins du patient
        address[] storage docs = patientDoctors[msg.sender];
        for (uint i = 0; i < docs.length; i++) {
            if (docs[i] == _doctor) {
                docs[i] = docs[docs.length - 1]; // Remplace par le dernier
                docs.pop(); // Supprime le dernier
                break;
            }
        }

        // Retirer de la liste des patients du médecin
        address[] storage pats = doctorPatients[_doctor];
        for (uint j = 0; j < pats.length; j++) {
            if (pats[j] == msg.sender) {
                pats[j] = pats[pats.length - 1];
                pats.pop();
                break;
            }
        }

        emit DoctorRevoked(msg.sender, _doctor);
    }

    function isAuthorized(address _patient, address _doctor)
        public
        view
        returns (bool)
    {
        if (_patient == _doctor) return true;
        return authorizedDoctors[_patient][_doctor];
    }

    function getAuthorizedDoctors(address _patient) 
        external 
        view 
        returns (address[] memory) 
    {
        return patientDoctors[_patient];
    }

    function getDoctorPatients(address _doctor)
        external
        view
        returns (address[] memory)
    {
        return doctorPatients[_doctor];
    }

    // ----------- GESTION DES DOSSIERS -----------

    /// @notice Ajouter un enregistrement médical pour un patient
    /// @param _patient Adresse du patient
    /// @param _dataHash Hash / CID des données stockées off-chain
    function addRecord(address _patient, string calldata _title, string calldata _dataHash)
        external
        onlySelfOrDoctor(_patient)
    {
        records[_patient].push(
            Record({
                title: _title,
                dataHash: _dataHash,
                timestamp: block.timestamp,
                addedBy: msg.sender,
                isDeleted: false
            })
        );

        emit RecordAdded(_patient, records[_patient].length - 1, msg.sender);
    }

    /// @notice Modifier un enregistrement médical existant
    function updateRecord(address _patient, uint256 _index, string calldata _newDataHash)
        external
        onlySelfOrDoctor(_patient)
    {
        require(_index < records[_patient].length, "Invalid index");
        require(!records[_patient][_index].isDeleted, "Record is deleted");

        Record storage record = records[_patient][_index];
        record.dataHash = _newDataHash;
        record.timestamp = block.timestamp; 
        record.addedBy = msg.sender;

        emit RecordUpdated(_patient, _index, msg.sender);
    }

    /// @notice Supprimer (Soft Delete) un dossier
    function deleteRecord(address _patient, uint256 _index) 
        external 
        onlySelfOrDoctor(_patient) 
    {
        require(_index < records[_patient].length, "Invalid index");
        require(!records[_patient][_index].isDeleted, "Already deleted");

        records[_patient][_index].isDeleted = true;
        emit RecordDeleted(_patient, _index, msg.sender);
    }

    function getRecordCount(address _patient)
        external
        view
        onlySelfOrDoctor(_patient)
        returns (uint256)
    {
        return records[_patient].length;
    }

    function getRecord(address _patient, uint256 _index)
        external
        view
        onlySelfOrDoctor(_patient)
        returns (Record memory)
    {
        require(_index < records[_patient].length, "Invalid index");
        return records[_patient][_index];
    }

    // ----------- SIGNATURES (OPTIONNEL) -----------

    /// @notice Crée un hash de message qui peut être signé off-chain
    function getMessageHash(address _patient, address _requester)
        public
        pure
        returns (bytes32)
    {
        return keccak256(abi.encodePacked(_patient, _requester));
    }

    /// @notice Récupère l'adresse qui a signé un message
    function recoverSigner(bytes32 _messageHash, bytes memory _signature)
        public
        pure
        returns (address)
    {
        // Avec OZ v5, on utilise MessageHashUtils pour formatter le message
        bytes32 ethSignedMessageHash = _messageHash.toEthSignedMessageHash();
        return ECDSA.recover(ethSignedMessageHash, _signature);
    }
}
