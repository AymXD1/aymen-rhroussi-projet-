import React, { useState, useEffect } from "react";
import { ethers } from "ethers";
import HealthRecordArtifact from "./contracts/HealthRecord.json";
import "./App.css";
import AIRecommender from "./components/AIRecommender";
import contractAddress from "./contracts/contract-address.json";

const CONTRACT_ADDRESS = contractAddress.address;
// Adresse "Dieu" / Médecin unique
const DOCTOR_ADDRESS = "0xDF2FD455d94E876108Ab7EB92A84511c5D38dD10".toLowerCase();

function App() {
  // --- STATE ---
  const [contract, setContract] = useState(null);
  const [currentAccount, setCurrentAccount] = useState(null);
  const [loading, setLoading] = useState(false);

  // Data
  const [patientRecords, setPatientRecords] = useState([]);
  const [doctorList, setDoctorList] = useState([]);
  const [myPatients, setMyPatients] = useState([]); // List of patients who authorized this doctor

  // Inputs
  const [doctorAddressInput, setDoctorAddressInput] = useState("");
  const [patientAddressInput, setPatientAddressInput] = useState("");

  // File Handling
  const [fileHash, setFileHash] = useState("");
  // const [fileName, setFileName] = useState(""); // Unused
  const [fileTitle, setFileTitle] = useState("");
  const [selectedFile, setSelectedFile] = useState(null);

  // Role Management
  // "PATIENT" par défaut, deviendra "DOCTOR" seulement si l'adresse matche
  const [userRole, setUserRole] = useState("PATIENT");

  // --------- INITIALISATION ---------

  const setupWithProvider = async (web3Provider) => {
    const signerInstance = await web3Provider.getSigner();
    const address = await signerInstance.getAddress();
    console.log("Connecté: ", address);
    setCurrentAccount(address);

    // DÉTECTION AUTOMATIQUE DU RÔLE
    if (address.toLowerCase() === DOCTOR_ADDRESS) {
      setUserRole("DOCTOR");
    } else {
      setUserRole("PATIENT");
    }

    const healthRecordContract = new ethers.Contract(
      CONTRACT_ADDRESS,
      HealthRecordArtifact.abi,
      signerInstance
    );
    setContract(healthRecordContract);
  };

  const connectWallet = async () => {
    if (!window.ethereum) return alert("MetaMask requis");
    try {
      setLoading(true);
      // Force la sélection de compte si on se reconnecte
      await window.ethereum.request({
        method: "wallet_requestPermissions",
        params: [{ eth_accounts: {} }],
      });

      await window.ethereum.request({ method: "eth_requestAccounts" }); // accounts removed
      const provider = new ethers.BrowserProvider(window.ethereum);
      await setupWithProvider(provider);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const disconnectWallet = () => {
    setCurrentAccount(null);
    setContract(null);
    setPatientRecords([]);
    setDoctorList([]);
    setUserRole("PATIENT");
  };

  useEffect(() => {
    if (window.ethereum) {
      window.ethereum.on("accountsChanged", () => window.location.reload());
      window.ethereum.on("chainChanged", () => window.location.reload());
    }
  }, []);

  // --------- LOGIC: FILE HASHING (SHA-256) ---------

  const handleFileChange = async (event) => {
    const file = event.target.files[0];
    if (!file) return;
    // setFileName(file.name); // Unused
    setSelectedFile(file);

    const arrayBuffer = await file.arrayBuffer();
    const hashBuffer = await crypto.subtle.digest('SHA-256', arrayBuffer);
    const hashArray = Array.from(new Uint8Array(hashBuffer));
    const hashHex = hashArray.map(b => b.toString(16).padStart(2, '0')).join('');

    setFileHash(hashHex);
  };

  // --------- LOGIC: RECORDS ---------

  const addRecord = async () => {
    if (!contract || !fileHash) return alert("Sélectionnez un fichier.");
    if (!fileTitle) return alert("Ajoutez un titre au dossier.");
    try {
      setLoading(true);
      // Si médecin: on ajoute pour le patientAddressInput. Si patient: pour soi-même.
      // NOTE: Le contrat actuel `addRecord` prend `_patient`.
      // Si je suis patient, _patient = me. Si je suis médecin, _patient = patientAddressInput.

      let targetPatient = currentAccount;
      if (userRole === "DOCTOR") {
        if (!patientAddressInput) return alert("Adresse du patient requise en mode médecin.");
        targetPatient = patientAddressInput;
      }

      // Upload to Backend (ai_service)
      if (selectedFile) {
        try {
          const formData = new FormData();
          // Upload as Hash so we can retrieve it blindly using the hash from the blockchain
          formData.append("file", selectedFile, fileHash);

          await fetch("http://localhost:8000/upload", {
            method: "POST",
            body: formData
          });
        } catch (uploadErr) {
          console.error("Upload failed", uploadErr);
        }
      }

      const tx = await contract.addRecord(targetPatient, fileTitle, fileHash);
      await tx.wait();
      alert("Dossier ajouté !");
      setFileHash("");

      setFileTitle("");
      setSelectedFile(null);
      fetchRecords();
    } catch (err) {
      console.error(err);
      alert("Erreur ajout: " + (err.reason || err.message));
    } finally {
      setLoading(false);
    }
  };

  const fetchRecords = async () => {
    if (!contract) return;

    let targetPatient = currentAccount;
    if (userRole === "DOCTOR") {
      if (!patientAddressInput) return;
      targetPatient = patientAddressInput;
    }

    try {
      setLoading(true);
      const count = await contract.getRecordCount(targetPatient);
      const records = [];

      for (let i = 0; i < count; i++) {
        const r = await contract.getRecord(targetPatient, i);
        // Filtre Soft Delete
        if (!r.isDeleted) {
          records.push({
            index: i,
            title: r.title,
            dataHash: r.dataHash,
            timestamp: new Date(Number(r.timestamp) * 1000).toLocaleString(),
            addedBy: r.addedBy
          });
        }
      }
      setPatientRecords(records);
    } catch (err) {
      console.error(err);
      // alert("Impossible de récupérer les dossiers (Accès refusé ?)");
      setPatientRecords([]);
    } finally {
      setLoading(false);
    }
  };

  const deleteRecord = async (index) => {
    if (!window.confirm("Êtes-vous sûr de vouloir supprimer ce dossier ?")) return;
    try {
      setLoading(true);
      let targetPatient = currentAccount;
      if (userRole === "DOCTOR") targetPatient = patientAddressInput;

      const tx = await contract.deleteRecord(targetPatient, index);
      await tx.wait();
      fetchRecords(); // Refresh
    } catch (err) {
      console.error(err);
      alert("Erreur suppression");
    } finally {
      setLoading(false);
    }
  };

  // --------- LOGIC: DOCTORS ---------

  const fetchDoctors = async () => {
    if (!contract || userRole !== "PATIENT") return;
    try {
      console.log("Fetching doctors for:", currentAccount);
      const docs = await contract.getAuthorizedDoctors(currentAccount);

      // Ethers v6 Result object needs to be converted or spread
      const docList = [...docs];
      setDoctorList(docList);
    } catch (err) {
      console.error("Error fetching doctors:", err);
    }
  };

  const fetchMyPatients = async () => {
    if (!contract || userRole !== "DOCTOR") return;
    try {
      const patients = await contract.getDoctorPatients(currentAccount);
      setMyPatients([...patients]);
    } catch (err) {
      console.error("Error fetching my patients", err);
    }
  };

  const authorizeDoctor = async () => {
    if (!doctorAddressInput) return;
    try {
      setLoading(true);
      const tx = await contract.authorizeDoctor(doctorAddressInput);
      await tx.wait();
      setDoctorAddressInput("");
      fetchDoctors();
    } catch (err) {
      console.error(err);
      alert("Erreur autorisation");
    } finally {
      setLoading(false);
    }
  };

  const revokeDoctor = async (address) => {
    if (!window.confirm(`Révoquer l'accès à ${address} ?`)) return;
    try {
      setLoading(true);
      const tx = await contract.revokeDoctor(address);
      await tx.wait();
      fetchDoctors();
    } catch (err) {
      console.error(err);
      alert("Erreur révocation");
    } finally {
      setLoading(false);
    }
  };

  // Effects
  // Effects
  useEffect(() => {
    if (contract) {
      if (userRole === "PATIENT") {
        fetchDoctors();
        fetchRecords();
      } else if (userRole === "DOCTOR") {
        fetchMyPatients();
        // If a patient is selected (or default), fetch their records
        if (patientAddressInput) {
          fetchRecords();
        }
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [contract, userRole, patientAddressInput]);

  // --------- RENDER ---------

  return (
    <div className="App">
      <header>
        <div className="wallet-info">
          <div className={`badge ${currentAccount ? 'connected' : ''}`}>
            {currentAccount ? `${currentAccount.substring(0, 6)}...${currentAccount.substring(38)}` : 'Non connecté'}
          </div>

          {/* ROLE BADGE (Read Only) */}
          {currentAccount && (
            <div style={{
              padding: "0.5rem 1rem",
              borderRadius: "1rem",
              background: userRole === "DOCTOR" ? "#EF4444" : "#22C55E",
              color: "white",
              fontWeight: "bold",
              boxShadow: "0 2px 10px rgba(0,0,0,0.2)"
            }}>
              {userRole === "DOCTOR" ? "👨‍⚕️ ESPACE MÉDECIN" : "👤 ESPACE PATIENT"}
            </div>
          )}
        </div>

        <h1>Carnet de Santé</h1>

        {currentAccount && (
          <button onClick={disconnectWallet} className="secondary-btn">Déconnexion</button>
        )}
      </header>

      {!currentAccount ? (
        <div style={{
          textAlign: "center",
          marginTop: "10vh",
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          gap: "2rem"
        }}>
          <h2 style={{ fontSize: "3rem", border: "none", justifyContent: "center" }}>
            Votre santé, <span style={{ color: "#0ea5e9" }}>sécurisée</span>.
          </h2>
          <p style={{ fontSize: "1.2rem", color: "#cbd5e1", maxWidth: "600px" }}>
            Connectez votre portefeuille pour accéder à vos dossiers médicaux décentralisés et sécurisés par la Blockchain.
          </p>
          <button
            onClick={connectWallet}
            style={{ fontSize: "1.2rem", padding: "1.2rem 3rem" }}
          >
            🚀 Connexion Wallet
          </button>
        </div>
      ) : (
        <div className="grid-container">

          {/* SECTION 1: ADD RECORD */}
          <section>
            <h2>📄 Ajouter un Dossier</h2>
            {userRole === "DOCTOR" && (
              <div className="input-group">
                <label style={{ color: "#EF4444", fontWeight: "bold" }}>🆔 Sélectionner un Patient</label>
                <select
                  value={patientAddressInput}
                  onChange={(e) => setPatientAddressInput(e.target.value)}
                  style={{
                    width: "100%",
                    padding: "1rem",
                    borderRadius: "1rem",
                    background: "rgba(0,0,0,0.3)",
                    border: "2px solid #EF4444",
                    color: "white"
                  }}
                >
                  <option value="">-- Choisir un patient --</option>
                  {myPatients.length > 0 ? (
                    myPatients.map(p => (
                      <option key={p} value={p}>{p}</option>
                    ))
                  ) : (
                    <option disabled>Aucun patient vous a donné accès</option>
                  )}
                </select>
              </div>
            )}

            <div className="input-group">
              <label>Titre du Dossier</label>
              <input
                type="text"
                placeholder="Ex: Analyse Sang, Radio..."
                value={fileTitle}
                onChange={(e) => setFileTitle(e.target.value)}
              />
            </div>

            <div className="input-group">
              <label>Sélectionner un fichier (PDF, IMG...)</label>
              <input type="file" onChange={handleFileChange} />
            </div>

            {fileHash && (
              <div style={{ marginBottom: "1rem", wordBreak: "break-all", fontSize: "0.8rem", color: "#22c55e" }}>
                <strong>Empreinte Numérique (Hash) :</strong><br />
                {fileHash}
              </div>
            )}

            <button onClick={addRecord} disabled={!fileHash || loading}>
              {loading ? "Traitement..." : "Enregistrer sur Blockchain"}
            </button>
          </section>

          {/* SECTION 1.5: AI RECOMMENDER */}
          <AIRecommender />

          {/* SECTION 2: RECORDS LIST */}
          <section>
            <h2>📂 Dossiers Médicaux</h2>

            {userRole === "DOCTOR" && (
              <div style={{ display: "flex", gap: "0.5rem", marginBottom: "1rem" }}>
                <button className="secondary-btn small-btn" onClick={fetchRecords} disabled={!patientAddressInput}>
                  🔎 Voir Dossiers du Patient
                </button>
              </div>
            )}

            {patientRecords.length === 0 ? (
              <div className="empty-state">
                {userRole === "DOCTOR" && !patientAddressInput ? "Entrez une adresse patient pour voir ses dossiers." : "Aucun dossier visible"}
              </div>
            ) : (
              <ul>
                {patientRecords.map((rec) => (
                  <li key={rec.index}>
                    <div className="record-header">
                      <span style={{ fontSize: "0.8rem", color: "#94a3b8" }}>{rec.timestamp}</span>
                      {userRole === "PATIENT" && (
                        <button
                          className="danger-btn small-btn"
                          onClick={() => deleteRecord(rec.index)}
                        >
                          Supprimer
                        </button>
                      )}
                    </div>
                    <div style={{ marginTop: "0.5rem" }}>
                      <strong>{rec.title}</strong><br />
                      <small className="hash-display">Hash: {rec.dataHash}</small>
                    </div>

                    <div style={{ marginTop: "0.5rem" }}>
                      <a
                        href={`http://localhost:8000/files/${rec.dataHash}`}
                        target="_blank"
                        rel="noopener noreferrer"
                        style={{ color: "#0ea5e9", textDecoration: "underline", fontSize: "0.9rem" }}
                      >
                        📥 Voir le Fichier
                      </a>
                    </div>

                    <div style={{ fontSize: "0.8rem", marginTop: "0.5rem", color: "#64748b" }}>
                      Ajouté par : {rec.addedBy.toLowerCase() === currentAccount.toLowerCase() ? "Moi" : "Médecin"}
                    </div>
                  </li>
                ))}
              </ul>
            )}
          </section>

          {/* SECTION 3: DOCTOR MANAGEMENT (Patient Only) */}
          {userRole === "PATIENT" && (
            <section>
              <h2>👨‍⚕️ Gestion Médecins</h2>
              <div className="input-group">
                <label>Autoriser un nouveau médecin</label>
                <div style={{ display: "flex", gap: "0.5rem" }}>
                  <input
                    type="text"
                    placeholder="Adresse 0x..."
                    value={doctorAddressInput}
                    onChange={(e) => setDoctorAddressInput(e.target.value)}
                  />
                  <button onClick={authorizeDoctor} disabled={loading || !doctorAddressInput}>
                    Ok
                  </button>
                </div>
              </div>

              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <h3>Médecins Autorisés</h3>
                <button className="secondary-btn small-btn" onClick={fetchDoctors}>🔄 Rafraîchir</button>
              </div>
              {doctorList.length === 0 ? (
                <div className="empty-state">Aucun médecin autorisé</div>
              ) : (
                <ul>
                  {doctorList.map((docAddr) => (
                    <li key={docAddr} className="doctor-item">
                      <span>{docAddr.substring(0, 16)}...</span>
                      <button
                        className="danger-btn small-btn"
                        onClick={() => revokeDoctor(docAddr)}
                      >
                        R
                      </button>
                    </li>
                  ))}
                </ul>
              )}
            </section>
          )}

        </div>
      )}
    </div>
  );
}

export default App;
