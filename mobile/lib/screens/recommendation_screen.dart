import 'package:flutter/material.dart';
import '../services/ai_service.dart';

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({super.key});

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  final TextEditingController _controller = TextEditingController();
  final AIService _aiService = AIService();
  
  String _result = "";
  bool _loading = false;

  void _getRecommendation() async {
    if (_controller.text.isEmpty) return;

    setState(() {
      _loading = true;
      _result = "";
    });

    try {
      // Split input by comma to get symptoms list
      List<String> symptoms = _controller.text.split(',').map((s) => s.trim()).toList();
      
      final data = await _aiService.predictDisease(symptoms);
      
      setState(() {
        _result = "Predicted Disease: ${data['disease']}\nConfidence: ${(data['confidence'] * 100).toStringAsFixed(1)}%\n\nTreatment Advice: ${data['recommended_treatment']}";
      });
    } catch (e) {
      setState(() {
        _result = "Error: $e";
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI Symptom Checker 🤖")),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.8, -0.6),
            radius: 1.0,
            colors: [
              const Color(0xFFEC4899).withOpacity(0.15), // Pink tint for AI
              const Color(0xFF0F172A),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Check Your Symptoms",
                style: TextStyle(
                  fontSize: 24, 
                  fontWeight: FontWeight.bold, 
                  color: Colors.white
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                "Enter symptoms separated by commas (e.g., fever, headache, nausea)",
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Your Symptoms",
                  hintText: "e.g. skin rash, chills, joint pain",
                  hintStyle: TextStyle(color: Colors.grey.withOpacity(0.5)),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFFEC4899)),
                   filled: true,
                  fillColor: const Color(0xFF1E293B).withOpacity(0.8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEC4899), Color(0xFFBE185D)],
                  ),
                  boxShadow: [
                    BoxShadow(
                       color: const Color(0xFFEC4899).withOpacity(0.4),
                       blurRadius: 10,
                       offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _loading ? null : _getRecommendation,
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
                        "Analyze Symptoms",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                ),
              ),
              const SizedBox(height: 40),
              if (_result.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withOpacity(0.7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Column(
                    children: [
                       const Icon(Icons.auto_awesome, color: Color(0xFFEC4899), size: 32),
                       const SizedBox(height: 16),
                       Text(
                         _result, 
                         style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
                         textAlign: TextAlign.center,
                       ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
