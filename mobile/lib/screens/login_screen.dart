import 'package:flutter/material.dart';
import '../services/web3_service.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _privateKeyController = TextEditingController();
  final Web3Service _web3Service = Web3Service();
  bool _loading = false;
  String _error = "";

  void _login() async {
    final pk = _privateKeyController.text.trim();
    if (pk.isEmpty) return;

    setState(() {
      _loading = true;
      _error = "";
    });

    // Basic validation for Private Key length
    // 64 hex characters + optional '0x' prefix
    String cleanPk = pk.startsWith('0x') ? pk.substring(2) : pk;
    if (cleanPk.length != 64) {
      setState(() {
        _loading = false;
        if (cleanPk.length == 40) {
           _error = "That is your Wallet Address! Please click the Key icon 🔑 in Ganache to get the PRIVATE Key.";
        } else {
           _error = "Invalid Key: Must be 64 hex characters (Private Key).";
        }
      });
      return;
    }

    try {
      await _web3Service.setCredentials(pk);
      final address = await _web3Service.getOwnAddress();
      
      if (mounted) {
        // Navigate to Dashboard with the service (or we can use a provider/singleton in a real app)
        // For simple passing, we'll assume Dashboard re-instantiates or we pass the address
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardScreen(
              connectedAddress: address,
              web3Service: _web3Service, 
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = "Invalid Key: $e";
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("HealthChain Login")),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 1.2,
            colors: [
              const Color(0xFF6366F1).withOpacity(0.2), // --primary-color with opacity
              const Color(0xFF0F172A), // --background-dark
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_person_outlined, size: 64, color: Color(0xFF6366F1)),
              const SizedBox(height: 24),
              Text(
                "Welcome Back",
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Securely access your HealthChain records",
                style: TextStyle(color: Colors.grey, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _privateKeyController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Private Key",
                  hintText: "0x...",
                  hintStyle: TextStyle(color: Colors.grey.withOpacity(0.5)),
                  prefixIcon: const Icon(Icons.vpn_key, color: Color(0xFF6366F1)),
                  filled: true,
                  fillColor: const Color(0xFF1E293B).withOpacity(0.8),
                ),
                obscureText: false,
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_error, style: const TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _loading 
                    ? const SizedBox(
                        height: 24, 
                        width: 24, 
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      ) 
                    : const Text(
                        "Unlock Wallet",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "Use a valid private key from your local Ganache blockchain.",
                style: TextStyle(color: Colors.grey.withOpacity(0.5), fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
