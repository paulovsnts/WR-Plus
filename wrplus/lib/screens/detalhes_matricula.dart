import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/gerador_ficha.dart'; 
import '../services/cloudinary.dart';
import '../services/matriculas.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';

class DetalhesMatriculaScreen extends StatefulWidget {
  final Map<String, dynamic> dados;
  final String docId;

  DetalhesMatriculaScreen({required this.dados, required this.docId});

  @override
  _DetalhesMatriculaScreenState createState() => _DetalhesMatriculaScreenState();
}

class _DetalhesMatriculaScreenState extends State<DetalhesMatriculaScreen> {
  late Map<String, dynamic> dadosAtuais;
  bool _uploadingContrato = false;
  final CloudinaryService _cloudinary = CloudinaryService();

  @override
  void initState() {
    super.initState();
    dadosAtuais = widget.dados;
  }

  // Baixa o template global (Word)
  Future<void> _baixarModeloContrato() async {
    try {
      var doc = await FirebaseFirestore.instance.collection('configuracoes').doc('geral').get();
      if (doc.exists && doc.data()!.containsKey('modelo_contrato')) {
        String url = doc['modelo_contrato']['url'];
        await launchUrl(Uri.parse(url));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Nenhum modelo de contrato configurado!")));
      }
    } catch (e) {
      print(e);
    }
  }

  // Sobe o contrato assinado deste aluno (PDF)
  Future<void> _uploadContratoAssinado() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['pdf'], withData: true
    );

    if (result != null) {
      setState(() => _uploadingContrato = true);
      PlatformFile file = result.files.first;
      
      String? url = await _cloudinary.uploadFile(file.bytes!, file.name, resourceType: 'raw');

      if (url != null) {
        await FirebaseFirestore.instance.collection('alunos').doc(widget.docId).update({
          'contrato_assinado': {'url': url, 'nome': file.name, 'data': DateTime.now().toIso8601String()}
        });

        setState(() {
          dadosAtuais['contrato_assinado'] = {'url': url, 'nome': file.name};
          _uploadingContrato = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Contrato anexado com sucesso!"), backgroundColor: Colors.green));
      } else {
        setState(() => _uploadingContrato = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro ao enviar PDF."), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    var aluno = dadosAtuais['aluno'] ?? {};
    var filiacao = dadosAtuais['filiacao'] ?? {};
    var resp = dadosAtuais['responsavel'] ?? {};
    var end = dadosAtuais['endereco'] ?? {};
    var curso = dadosAtuais['curso'] ?? {};
    var contrato = dadosAtuais['contrato_assinado'];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => GeradorFicha.gerarPDF(dadosAtuais),
        backgroundColor: Cores.azul,
        icon: Icon(Icons.print, color: Colors.white), label: Text("Ficha Cadastral", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 1000),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Cabecalho(titulo: "Matrícula ${anoLetivoDe(dadosAtuais)}", trilha: [nomeSecaoAtual, if (aluno['nome'] != null) aluno['nome']]),
                SizedBox(height: 20),
                _buildHeader(aluno),
                
                SizedBox(height: 30),

                // DOCUMENTAÇÃO
                _buildSectionCard("Documentação Jurídica", Icons.folder_shared, Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.description, color: Colors.blue),
                      title: Text("Modelo de Contrato (Word)"),
                      subtitle: Text("Baixe para editar e imprimir"),
                      trailing: OutlinedButton.icon(
                        icon: Icon(Icons.download), label: Text("Baixar Modelo"),
                        onPressed: _baixarModeloContrato,
                      ),
                    ),
                    Divider(),
                    ListTile(
                      leading: Icon(Icons.picture_as_pdf, color: contrato != null ? Colors.green : Colors.grey),
                      title: Text("Contrato Assinado ${anoLetivoDe(dadosAtuais)} (PDF)"),
                      subtitle: Text(contrato != null ? "Enviado: ${contrato['nome']}" : "Pendente de envio"),
                      trailing: _uploadingContrato 
                        ? CircularProgressIndicator()
                        : FilledButton.icon(
                            icon: Icon(contrato != null ? Icons.visibility : Icons.upload),
                            label: Text(contrato != null ? "Ver Contrato" : "Anexar PDF"),
                            style: contrato != null ? FilledButton.styleFrom(backgroundColor: Cores.sucesso) : null,
                            onPressed: () {
                              if (contrato != null) {
                                launchUrl(Uri.parse(contrato['url']));
                              } else {
                                _uploadContratoAssinado();
                              }
                            },
                          ),
                    ),
                  ],
                )),

                SizedBox(height: 20),
                
                _buildDetailCard("Informações Pessoais", [
                  _infoRow("Nome", aluno['nome']), 
                  _infoRow("Nascimento", aluno['nascimento']),
                  _infoRow("Idade", aluno['idade']),
                  _infoRow("Sexo", aluno['sexo']),
                  _infoRow("Escola", aluno['escola']),
                  _infoRow("Série", aluno['serie']),
                  _infoRow("Período", aluno['periodo']),
                ]),
                
                SizedBox(height: 15),
                _buildDetailCard("Filiação", [_infoRow("Mãe", filiacao['mae_nome']), _infoRow("Pai", filiacao['pai_nome'])]),
                
                SizedBox(height: 15),
                _buildDetailCard("Responsável", [_infoRow("Nome", resp['nome']), _infoRow("CPF", resp['cpf']), _infoRow("Tel", resp['rg'])]), // RG usado como Tel temporariamente ou ajustar se tiver campo tel
                
                SizedBox(height: 15),
                _buildDetailCard("Endereço", [
                  _infoRow("Logradouro", "${end['logradouro']}, ${end['bairro']}"),
                  _infoRow("Cidade/UF", "${end['cidade']} - ${end['uf']}"),
                  _infoRow("CEP", end['cep']),
                ]),

                SizedBox(height: 15),
                
                // --- CORREÇÃO AQUI: CARD COMPLETO DO CURSO ---
                _buildDetailCard("Curso Contratado", [
                  _infoRow("Dias", (curso['dias'] is List) ? (curso['dias'] as List).join(", ") : "Não informado"),
                  _infoRow("Horário", curso['horario']),
                  _infoRow("Duração", curso['duracao']),
                  _infoRow("Mensalidade", curso['valor']),
                  _infoRow("Vencimento", curso['dia_vencimento'] == null ? null : "Dia ${curso['dia_vencimento']}"),
                ]),
                // ---------------------------------------------

                SizedBox(height: 15),
                _buildDetailCard("Observações", [Text(dadosAtuais['observacoes'] ?? "Nenhuma observação.", style: TextStyle(fontSize: 16))]),
                
                SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Map aluno) {
    return Row(children: [
       Container(
          width: 80, height: 100,
          decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12), image: (aluno['foto_url'] != null && aluno['foto_url'] != '') ? DecorationImage(image: NetworkImage(aluno['foto_url']), fit: BoxFit.cover) : null),
          child: (aluno['foto_url'] == '' || aluno['foto_url'] == null) ? Icon(Icons.person) : null,
       ),
       SizedBox(width: 20),
       Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
         Text(aluno['nome'] ?? "-", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
         Text(dadosAtuais['status'] == 'Inativo' ? (dadosAtuais['observacao_status'] ?? "Matrícula Arquivada") : "Matrícula Ativa", style: TextStyle(color: dadosAtuais['status'] == 'Inativo' ? Cores.textoSuave : Cores.sucesso))
       ]))
    ]);
  }

  Widget _buildDetailCard(String title, List<Widget> children) {
    return Container(
      padding: EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 18)), Divider(), ...children]),
    );
  }

  Widget _buildSectionCard(String title, IconData icon, Widget child) {
    return Container(
      padding: EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, color: Colors.blue), SizedBox(width: 10), Text(title, style: TextStyle(color: Colors.blue[900], fontWeight: FontWeight.bold, fontSize: 18))]), 
        Divider(), child
      ]),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: Row(children: [SizedBox(width: 120, child: Text("$label:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]))), Expanded(child: Text(value ?? "-", style: TextStyle(fontSize: 16)))]));
  }
}