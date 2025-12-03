import 'package:flutter/material.dart';
import '../services/gerador_ficha.dart';

class DetalhesMatriculaScreen extends StatelessWidget {
  final Map<String, dynamic> dados;
  final String docId;

  DetalhesMatriculaScreen({required this.dados, required this.docId});

  @override
  Widget build(BuildContext context) {
    var aluno = dados['aluno'] ?? {};
    var filiacao = dados['filiacao'] ?? {}; // Novo
    var resp = dados['responsavel'] ?? {};
    var end = dados['endereco'] ?? {};
    var curso = dados['curso'] ?? {};

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF),
        title: Text("Detalhes do Aluno", style: TextStyle(color: Colors.white)),
        leading: BackButton(color: Colors.white),
      ),

      // --- BOTÃO DE IMPRIMIR FICHA ---
      floatingActionButton: FloatingActionButton.extended(
      onPressed: () {
        GeradorFicha.gerarPDF(dados);
      },
      backgroundColor: Colors.blue[800], 
      icon: Icon(Icons.print, color: Colors.white),
      label: Text("Imprimir Ficha", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    ),

      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 1000),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 100, height: 120,
                      decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12), image: (aluno['foto_url'] != null && aluno['foto_url'] != '') ? DecorationImage(image: NetworkImage(aluno['foto_url']), fit: BoxFit.cover) : null),
                      child: (aluno['foto_url'] == '' || aluno['foto_url'] == null) ? Icon(Icons.person, size: 50) : null,
                    ),
                    SizedBox(width: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(aluno['nome'] ?? "Nome não informado", style: TextStyle(color: Colors.black87, fontSize: 28, fontWeight: FontWeight.bold)),
                        Text("Matrícula ID: $docId", style: TextStyle(color: Colors.grey)),
                        SizedBox(height: 5),
                        Chip(label: Text(dados['status'] ?? "Ativo"), backgroundColor: (dados['status'] == 'Ativo' ? Colors.greenAccent : Colors.grey[300]))
                      ],
                    )
                  ],
                ),
                SizedBox(height: 30),

                _buildDetailCard("Informações Pessoais", [
                  _infoRow("Nascimento", aluno['nascimento']),
                  _infoRow("Idade", aluno['idade']),
                  _infoRow("Sexo", aluno['sexo']),
                  _infoRow("Escola Origem", aluno['escola']),
                  _infoRow("Série", aluno['serie']),
                  _infoRow("Período", aluno['periodo']),
                ]),

                SizedBox(height: 15),

                // NOVO CARD DE FILIAÇÃO
                _buildDetailCard("Filiação", [
                  Text("Mãe", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                  _infoRow("Nome", filiacao['mae_nome']),
                  _infoRow("Profissão", filiacao['mae_prof']),
                  _infoRow("Tel", filiacao['mae_tel']),
                  Divider(),
                  Text("Pai", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                  _infoRow("Nome", filiacao['pai_nome']),
                  _infoRow("Profissão", filiacao['pai_prof']),
                  _infoRow("Tel", filiacao['pai_tel']),
                ]),

                SizedBox(height: 15),

                _buildDetailCard("Responsável Financeiro", [
                  _infoRow("Nome", resp['nome']),
                  _infoRow("CPF", resp['cpf']),
                  _infoRow("RG", resp['rg']),
                ]),

                SizedBox(height: 15),

                _buildDetailCard("Endereço", [
                  _infoRow("CEP", end['cep']),
                  _infoRow("Logradouro", end['logradouro']),
                  _infoRow("Bairro", end['bairro']),
                  _infoRow("Cidade/UF", "${end['cidade']} - ${end['uf']}"),
                ]),

                 SizedBox(height: 15),

                _buildDetailCard("Curso Contratado", [
                  _infoRow("Dias", (curso['dias'] as List?)?.join(", ") ?? "Nenhum"),
                  _infoRow("Horário", curso['horario']),
                  _infoRow("Duração", curso['duracao']),
                  _infoRow("Mensalidade", curso['valor']),
                ]),

                SizedBox(height: 15),

                _buildDetailCard("Observações", [
                  Text(dados['observacoes'] ?? "Nenhuma observação.", style: TextStyle(fontSize: 16))
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard(String title, List<Widget> children) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(color: Colors.orange, fontSize: 20, fontWeight: FontWeight.bold)),
        Divider(), SizedBox(height: 10), ...children
      ]),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 120, child: Text("$label:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]))),
        Expanded(child: Text(value ?? "-", style: TextStyle(fontSize: 16))),
      ]),
    );
  }
}