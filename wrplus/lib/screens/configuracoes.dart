import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart'; // Para baixar
import '../services/cloudinary.dart';
import '../widgets/cabecalho.dart';
import '../widgets/cartao_backup.dart';
import '../widgets/cartao_escolas.dart';

class ConfiguracoesScreen extends StatefulWidget {
  @override
  _ConfiguracoesScreenState createState() => _ConfiguracoesScreenState();
}

class _ConfiguracoesScreenState extends State<ConfiguracoesScreen> {
  bool _isLoading = false;
  String? _urlContratoAtual;
  String? _nomeArquivoAtual;

  final CloudinaryService _cloudinary = CloudinaryService();

  @override
  void initState() {
    super.initState();
    _carregarConfig();
  }

  Future<void> _carregarConfig() async {
    // Busca o documento único de configuração
    var doc = await FirebaseFirestore.instance.collection('configuracoes').doc('geral').get();
    if (doc.exists && doc.data()!.containsKey('modelo_contrato')) {
      setState(() {
        _urlContratoAtual = doc['modelo_contrato']['url'];
        _nomeArquivoAtual = doc['modelo_contrato']['nome'];
      });
    }
  }

  Future<void> _fazerUploadModelo() async {
    // Abre seletor apenas para .docx ou .doc
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['docx', 'doc'],
      withData: true, // Importante para Web
    );

    if (result != null) {
      setState(() => _isLoading = true);
      
      PlatformFile file = result.files.first;
      
      // Envia como 'raw' (arquivo bruto)
      String? url = await _cloudinary.uploadFile(file.bytes!, file.name, resourceType: 'raw');

      if (url != null) {
        // Salva no Firestore
        await FirebaseFirestore.instance.collection('configuracoes').doc('geral').set({
          'modelo_contrato': {
            'url': url,
            'nome': file.name,
            'data_upload': DateTime.now().toIso8601String()
          }
        }, SetOptions(merge: true));

        setState(() {
          _urlContratoAtual = url;
          _nomeArquivoAtual = file.name;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Modelo atualizado!"), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro no upload"), backgroundColor: Colors.red));
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _baixarModelo() async {
    if (_urlContratoAtual != null) {
      await launchUrl(Uri.parse(_urlContratoAtual!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Cabecalho(titulo: "Configurações"),
                SizedBox(height: 24),
                Text("Documentos do Sistema", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
                
                // CARD DO CONTRATO
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(blurRadius: 5, color: Colors.black12)]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.description, color: Colors.blue, size: 30),
                        SizedBox(width: 15),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text("Modelo de Contrato (Word)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text("Arquivo base para novas matrículas", style: TextStyle(color: Colors.grey)),
                        ])
                      ]),
                      Divider(height: 30),
                      
                      if (_urlContratoAtual != null)
                        Container(
                          margin: EdgeInsets.only(bottom: 20),
                          padding: EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green.shade200)),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green),
                              SizedBox(width: 10),
                              Expanded(child: Text("Modelo Atual: $_nomeArquivoAtual", style: TextStyle(fontWeight: FontWeight.bold))),
                              IconButton(icon: Icon(Icons.download), onPressed: _baixarModelo, tooltip: "Baixar"),
                            ],
                          ),
                        ),

                      SizedBox(width: double.infinity, child: FilledButton.icon(
                        onPressed: _isLoading ? null : _fazerUploadModelo,
                        icon: _isLoading ? Container(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white)) : Icon(Icons.upload_file),
                        label: Text(_isLoading ? "Enviando..." : "Carregar Novo Modelo (.docx)"),
                      ))
                    ],
                  ),
                ),

                SizedBox(height: 24),
                Text("Escolas", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
                CartaoEscolas(),

                SizedBox(height: 24),
                Text("Segurança dos Dados", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
                CartaoBackup(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}