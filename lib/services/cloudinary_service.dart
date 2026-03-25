import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  final String cloudName = "dh7w71omt";
  final String uploadPreset = "project_mobile_gis";

  Future<String?> uploadImage(XFile file) async {
    final url = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    final request = http.MultipartRequest("POST", url);
    request.fields['upload_preset'] = uploadPreset;

    if (kIsWeb) {
      final bytes = await file.readAsBytes();

      request.files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: file.name));
    } else {
      request.files.add(await http.MultipartFile.fromPath("file", file.path));
    }

    final response = await request.send();

    final responseData = await response.stream.bytesToString();

    debugPrint("STATUS: ${response.statusCode}");
    debugPrint("RESPONSE: $responseData");

    final data = jsonDecode(responseData);

    if (response.statusCode == 200) {
      return data['secure_url'];
    }

    return null;
  }
}
