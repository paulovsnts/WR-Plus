import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  final String cloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  final String uploadPreset = dotenv.env['CLOUDINARY_PRESET'] ?? ''; 

  Future<String?> uploadImage(XFile imageFile) async {
    // URL da API
    var uri = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");

    // Prepara a requisição Multipart
    var request = http.MultipartRequest("POST", uri);

    // Lendo o arquivo de forma segura para Web
    Uint8List fileBytes = await imageFile.readAsBytes();

    // Cria o arquivo para envio com o nome original
    var multipartFile = http.MultipartFile.fromBytes(
      'file', 
      fileBytes,
      filename: imageFile.name,
    );

    request.files.add(multipartFile);
    request.fields['upload_preset'] = uploadPreset;

    try {
      print("Iniciando upload para Cloudinary..."); // Debug no console
      var response = await request.send();

      // Lê a resposta
      var responseData = await response.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);
      
      if (response.statusCode == 200) {
        var jsonMap = jsonDecode(responseString);
        String url = jsonMap['secure_url'];
        print("Upload Sucesso! URL: $url"); // Vai aparecer no terminal
        return url;
      } else {
        print("Erro Cloudinary: ${response.statusCode}");
        print("Detalhes: $responseString"); // Mostra o erro real se houver
        return null;
      }
    } catch (e) {
      print("Erro ao enviar: $e");
      return null;
    }
  }
}