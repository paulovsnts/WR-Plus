import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  final String cloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  final String uploadPreset = dotenv.env['CLOUDINARY_PRESET'] ?? '';

  Future<String?> uploadFile(Uint8List fileBytes, String fileName, {String resourceType = 'auto'}) async {
    // resourceType: 'image' para fotos, 'raw' para arquivos (.doc, .pdf)
    
    var uri = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload");
    var request = http.MultipartRequest("POST", uri);

    var multipartFile = http.MultipartFile.fromBytes(
      'file',
      fileBytes,
      filename: fileName,
    );

    request.files.add(multipartFile);
    request.fields['upload_preset'] = uploadPreset;

    try {
      print("Enviando $fileName como $resourceType...");
      var response = await request.send();
      var responseData = await response.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);

      if (response.statusCode == 200) {
        var jsonMap = jsonDecode(responseString);
        return jsonMap['secure_url'];
      } else {
        print("Erro Cloudinary: ${response.statusCode} - $responseString");
        return null;
      }
    } catch (e) {
      print("Erro upload: $e");
      return null;
    }
  }
}