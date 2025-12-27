import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/web3_service.dart';
import '../services/api_service.dart';
import 'recommendation_screen.dart';
import 'login_screen.dart';
import 'doctor_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

import '../utils/constants.dart';

class DashboardScreen extends StatefulWidget {
  final String? connectedAddress;
  final Web3Service? web3Service;

  const DashboardScreen({super.key, this.connectedAddress, this.web3Service});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _targetPatientController = TextEditingController();
  late Web3Service _web3Service; 
  late ApiService _apiService;
  
  List<Map<String, dynamic>> _records = [];
  List<String> _myPatients = []; // For Doctor
  String? _selectedPatientForDoctor;

  bool _loading = false;
  String _status = "Loading your records...";

  bool get _isDoctor => widget.connectedAddress?.toLowerCase() == AppConstants.doctorAddress.toLowerCase();

  @override
  void initState() {
    super.initState();
    _web3Service = widget.web3Service ?? Web3Service();
    _apiService = ApiService();
    
    if (widget.connectedAddress != null) {
      _addressController.text = widget.connectedAddress!;
      if (_isDoctor) {
        _fetchMyPatients();
      } else {
        _fetchRecords(); // Fetch own records for patient
      }
    }
  }

  Future<void> _fetchMyPatients() async {
    setState(() => _loading = true);
    try {
      final patients = await _web3Service.getDoctorPatients(widget.connectedAddress!);
      setState(() {
        _myPatients = patients;
        _loading = false;
        if (patients.isEmpty) {
          _status = "No authorized patients found.";
        } else {
          _status = "Select a patient to view records.";
        }
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _status = "Error loading patients: $e";
      });
    }
  }

  Future<void> _fetchRecords() async {
    setState(() {
      _loading = true;
      _status = "Fetching records...";
      _records = [];
    });

    try {
      String? addressToFetch = widget.connectedAddress;

      if (_isDoctor) {
        final target = _selectedPatientForDoctor;
        if (target == null || target.isEmpty) {
           setState(() {
             _loading = false;
             _status = "Select a patient first.";
           });
           return;
        }
        addressToFetch = target;
      }
      
      if (addressToFetch == null || addressToFetch.isEmpty) {
         _loading = false;
         return;
      }

      final count = await _web3Service.getRecordCount(addressToFetch);
      List<Map<String, dynamic>> loadedRecords = [];

      for (int i = 0; i < count; i++) {
        final result = await _web3Service.getRecord(addressToFetch, i);
        if (result.isEmpty) continue;
        final tuple = result[0] as List<dynamic>; 
        // tuple[0]=title, tuple[1]=dataHash, tuple[2]=timestamp, tuple[3]=addedBy, tuple[4]=isDeleted

        if (tuple[4] == false) { // isDeleted check
          loadedRecords.add({
            'index': i,
            'title': tuple[0],
            'hash': tuple[1], // This is the filename/hash from backend
            'timestamp': DateTime.fromMillisecondsSinceEpoch(
                (tuple[2] as BigInt).toInt() * 1000).toString(),
            'addedBy': tuple[3].toString(),
          });
        }
      }

      setState(() {
        _records = loadedRecords;
        _loading = false;
        _status = loadedRecords.isEmpty 
            ? "No records found." 
            : "${loadedRecords.length} records found.";
      });
    } catch (e) {
      if (mounted) {
        setState(() {
            _loading = false;
            _status = "Error: $e";
        });
      }
    }
  }

  Future<void> _openFile(String hash) async {
    final url = _apiService.getFileUrl(hash);
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not launch $url")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isDoctor ? "Doctor Portal 👨‍⚕️" : "My Health Records"),
        backgroundColor: _isDoctor ? const Color(0xFFEF4444) : null, // Red for Doctor
        actions: [
          // AI Recommender - Only for Doctors
          if (_isDoctor)
             IconButton(
              icon: const Icon(Icons.medical_services_outlined),
              tooltip: "AI Recommender",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const RecommendationScreen()),
                );
              },
            ),
          
          // Manage Access - Only for Patients (to authorize doctors)
          if (!_isDoctor)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined, color: Color(0xFF10B981)), 
              tooltip: "Manage Access",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DoctorScreen(web3Service: _web3Service)),
                );
              },
            ),
            
          IconButton(
            icon: const Icon(Icons.logout, color: Color(0xFFEC4899)),
            tooltip: "Logout",
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.8, -0.6),
            radius: 1.0,
            colors: [
              const Color(0xFF6366F1).withOpacity(0.15),
              const Color(0xFF0F172A),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              if (_isDoctor) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.1),
                    border: Border.all(color: const Color(0xFFEF4444)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("👨‍⚕️ Select Patient", 
                        style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      // Dropdown for Patients
                      DropdownButtonFormField<String>(
                        dropdownColor: const Color(0xFF1E293B),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFF0F172A),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFEF4444))),
                        ),
                        value: _selectedPatientForDoctor,
                        items: _myPatients.isEmpty 
                          ? [const DropdownMenuItem(value: null, child: Text("No Authorized Patients", style: TextStyle(color: Colors.grey)))]
                          : _myPatients.map((addr) {
                              return DropdownMenuItem(
                                value: addr,
                                child: Text(addr.substring(0, 10) + "..."+addr.substring(38), style: const TextStyle(color: Colors.white)),
                              );
                            }).toList(),
                        onChanged: (val) {
                          setState(() {
                             _selectedPatientForDoctor = val;
                          });
                          if(val != null && val.isNotEmpty) {
                             _fetchRecords();
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton.icon(
                            onPressed: _fetchMyPatients,
                            icon: const Icon(Icons.refresh, size: 16, color: Colors.orange),
                            label: const Text("Refresh List", style: TextStyle(color: Colors.orange)),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ] else ...[
                // Patient View Info
                TextField(
                  controller: _addressController,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "My Wallet Address",
                    prefixIcon: Icon(Icons.wallet, color: Color(0xFF6366F1)),
                    filled: true,
                    fillColor: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              
              // Status Bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.2)),
                ),
                child: Center(
                  child: Text(
                    _status, 
                    style: const TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Records List
              Expanded(
                child: _loading 
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        itemCount: _records.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final rec = _records[index];
                          return Card(
                            color: const Color(0xFF1E293B),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(children: [
                                          const Icon(Icons.folder_shared, color: Color(0xFFEC4899)),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              rec['title'] ?? "Untitled", 
                                              style: const TextStyle(
                                                fontSize: 18, 
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ]),
                                      ),
                                      // Download/Open Button
                                      IconButton(
                                        icon: const Icon(Icons.download_for_offline, color: Color(0xFF10B981)),
                                        onPressed: () => _openFile(rec['hash']),
                                        tooltip: "Open File",
                                      ),
                                      // Delete Button (Only for Patient)
                                      if (!_isDoctor)
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: Color(0xFFEF4444)),
                                          onPressed: () => _deleteRecord(rec['index']),
                                          tooltip: "Delete Record",
                                        ),
                                    ],
                                  ),
                                  const Divider(color: Colors.white10, height: 24),
                                  _buildInfoRow(Icons.calendar_today, "Date", rec['timestamp']),
                                  const SizedBox(height: 4),
                                  _buildInfoRow(Icons.person, "Added By", rec['addedBy'].toString().substring(0, 8) + "..."),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Allow adding record only if Patient (for self) or Doctor (if patient selected)
        onPressed: (!_isDoctor || _selectedPatientForDoctor != null) ? _showAddRecordDialog : null,
        backgroundColor: (!_isDoctor || _selectedPatientForDoctor != null) ? const Color(0xFF6366F1) : Colors.grey,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add Record", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  void _showAddRecordDialog() {
    String? titleInput;
    PlatformFile? pickedFile;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            bool isUploading = false;
            
            return AlertDialog(
              backgroundColor: const Color(0xFF1E293B),
              title: const Text("Add Medical Record", style: TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   TextField(
                     style: const TextStyle(color: Colors.white),
                     decoration: const InputDecoration(
                       labelText: "Record Title",
                       hintText: "e.g. Blood Test Result",
                       filled: true,
                       fillColor: Color(0xFF0F172A), 
                     ),
                     onChanged: (val) => titleInput = val,
                   ),
                   const SizedBox(height: 16),
                   const Text("Select a document to secure:", style: TextStyle(color: Colors.white70)),
                   const SizedBox(height: 16),
                   InkWell(
                    onTap: () async {
                      FilePickerResult? result = await FilePicker.platform.pickFiles();
                      if (result != null) {
                         setDialogState(() {
                             pickedFile = result.files.single;
                         });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        border: Border.all(color: Colors.white24),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            pickedFile != null ? Icons.check_circle : Icons.upload_file, 
                            size: 40,
                            color: pickedFile != null ? Colors.green : Colors.blueAccent
                          ),
                          const SizedBox(height: 8),
                          Text(
                            pickedFile?.name ?? "Tap to Choose File",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                   ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1)),
                  onPressed: isUploading || pickedFile == null || titleInput == null || titleInput!.isEmpty
                    ? null 
                    : () async {
                        // Handle Upload + Blockchain Add
                        setDialogState(() => isUploading = true);
                        
                        try {
                          // 1. Upload to AI Service
                          final file = File(pickedFile!.path!);
                          final hash = await _apiService.uploadFile(file);
                          
                          if (hash == null) {
                            throw Exception("File upload failed");
                          }
                          
                          // 2. Add to Blockchain
                          Navigator.pop(context); // Close dialog
                          _addRecord(titleInput!, hash);
                          
                        } catch(e) {
                          print(e);
                          setDialogState(() => isUploading = false);
                          // Show error dialog
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text("Upload Failed", style: TextStyle(color: Colors.red)),
                              content: Text("Error: $e"),
                              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
                            )
                          );
                        }
                      },
                  child: isUploading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                    : const Text("Save & Secure", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> _addRecord(String title, String dataHash) async {
    // Determine target patient
    String? targetAddress = widget.connectedAddress;
    if (_isDoctor) {
       targetAddress = _selectedPatientForDoctor;
    }
    
    if (targetAddress == null) return;

    setState(() {
      _loading = true;
      _status = "Signing transaction on Blockchain...";
    });

    try {
      await _web3Service.addRecord(targetAddress, title, dataHash);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Record added successfully!")),
        );
      }
      
      // Refresh after a short delay
      Future.delayed(const Duration(seconds: 2), _fetchRecords);
      
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Transaction Failed", style: TextStyle(color: Colors.red)),
            content: Text("Error: $e"),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
          )
        );
        setState(() {
          _loading = false;
          _status = "Transaction failed.";
        });
      }
    }
  }


  Future<void> _deleteRecord(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("Confirm Delete", style: TextStyle(color: Colors.white)),
        content: const Text("Are you sure you want to delete this record? This cannot be undone.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      )
    );

    if (confirm != true) return;

    setState(() {
      _loading = true;
      _status = "Deleting record on Blockchain...";
    });

    try {
      await _web3Service.deleteRecord(widget.connectedAddress!, index);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Record deleted successfully!")),
        );
      }
      // Refresh
      Future.delayed(const Duration(seconds: 2), _fetchRecords);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _status = "Delete failed: $e";
        });
      }
    }
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text("$label: ", style: const TextStyle(color: Colors.grey)),
        Flexible(
            child: Text(value, style: const TextStyle(color: Colors.white70, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)
        ),
      ],
    );
  }
}
