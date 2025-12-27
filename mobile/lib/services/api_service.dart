import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  // Use 10.0.2.2 for Android Emulator, 127.0.0.1 for Windows/iOS Sim
  // If running on Windows desktop app, 127.0.0.1 is correct.
  static const String baseUrl = 'http://127.0.0.1:8000';

  Future<String?> uploadFile(File file) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['filename']; // This is the Hash (e.g. "a1b2...")
      } else {
        print("Upload failed: ${response.body}");
        return null;
      }
    } catch (e) {
      print("Error uploading file: $e");
      return null;
    }
  }

  String getFileUrl(String dataHash) {
    return '$baseUrl/files/$dataHash';
  }
}
