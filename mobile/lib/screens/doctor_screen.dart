import 'package:flutter/material.dart';
import '../services/web3_service.dart';

class DoctorScreen extends StatefulWidget {
  final Web3Service web3Service;

  const DoctorScreen({super.key, required this.web3Service});

  @override
  State<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends State<DoctorScreen> {
  final TextEditingController _addressController = TextEditingController();
  List<String> _authorizedDoctors = [];
  bool _loading = false;
  String _status = "";

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    setState(() => _loading = true);
    try {
      final myAddress = await widget.web3Service.getOwnAddress();
      if (myAddress != null) {
        final docs = await widget.web3Service.getAuthorizedDoctors(myAddress);
        setState(() {
          _authorizedDoctors = docs;
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _status = "Error loading doctors: $e";
      });
    }
  }

  Future<void> _authorizeDoctor() async {
    final address = _addressController.text.trim();
    if (address.isEmpty) return;

    // Validation: Check if it's a Private Key (64/66 chars) instead of Address (42 chars)
    if (address.length > 42) {
      final derivedAddress = widget.web3Service.getAddressFromPrivateKey(address);
      if (derivedAddress.isNotEmpty) {
        setState(() {
           _status = "⚠️ You pasted a Private Key! Converting to Address...";
           _addressController.text = derivedAddress;
        });
        
        // Auto-fix and proceed after a short delay
        Future.delayed(const Duration(seconds: 1), () {
           if (mounted) _authorizeDoctor();
        });
        return;
      }
      
      setState(() {
        _status = "Error: Invalid Address length (${address.length}).\nDid you paste a PRIVATE KEY? Do NOT share your private key!";
        _loading = false;
      });
      return;
    }
    
    if (!address.startsWith("0x") || address.length != 42) {
       setState(() {
        _status = "Error: Invalid Address format. Must normally start with '0x' and be 42 characters.";
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _status = "Authorizing doctor...";
    });

    try {
      await widget.web3Service.authorizeDoctor(address);
      _addressController.clear();
      setState(() => _status = "Doctor authorized successfully!");
      _fetchDoctors();
    } catch (e) {
      setState(() {
        _loading = false;
        _status = "Error: $e";
      });
    }
  }

  Future<void> _revokeDoctor(String address) async {
    setState(() {
      _loading = true;
      _status = "Revoking access...";
    });

    try {
      await widget.web3Service.revokeDoctor(address);
      setState(() => _status = "Access revoked.");
      _fetchDoctors();
    } catch (e) {
      setState(() {
        _loading = false;
        _status = "Error: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Doctors")),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.6, -0.6),
            radius: 1.0,
            colors: [
              const Color(0xFF10B981).withOpacity(0.15), // Emerald tint for Doctors
              const Color(0xFF0F172A),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // --- Authorize Section ---
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Authorize New Doctor",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _addressController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: "Doctor Address (0x...)",
                          prefixIcon: const Icon(Icons.person_add, color: Color(0xFF10B981)),
                          filled: true,
                          fillColor: const Color(0xFF0F172A),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : _authorizeDoctor,
                          icon: const Icon(Icons.check_circle),
                          label: const Text("Grant Access"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_status.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(_status, style: const TextStyle(color: Colors.orange)),
                ),
              
              const Divider(color: Colors.white24),
              const SizedBox(height: 8),
              
              // --- List Section ---
              Row(
                children: [
                  const Icon(Icons.security, color: Colors.white70),
                  const SizedBox(width: 8),
                  Text("Authorized Doctors (${_authorizedDoctors.length})", 
                       style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 16),
              
              Expanded(
                child: _loading && _authorizedDoctors.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : _authorizedDoctors.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.medical_services_outlined, size: 48, color: Colors.white.withOpacity(0.2)),
                                const SizedBox(height: 16),
                                Text("No doctors authorized yet", style: TextStyle(color: Colors.white.withOpacity(0.5))),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: _authorizedDoctors.length,
                            separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final doc = _authorizedDoctors[index];
                              return Card(
                                color: const Color(0xFF1E293B),
                                margin: EdgeInsets.zero,
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFF10B981),
                                    child: Icon(Icons.person, color: Colors.white),
                                  ),
                                  title: Text(
                                    doc.substring(0, 10) + "..." + doc.substring(doc.length - 4),
                                    style: const TextStyle(color: Colors.white, fontFamily: 'monospace'),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                                    onPressed: () => _revokeDoctor(doc),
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
    );
  }
}
