import 'package:flutter/material.dart';

class DetalhesMatriculaScreen extends StatelessWidget {
  final Map<String, dynamic> dados;
  final String docId;

  DetalhesMatriculaScreen({required this.dados, required this.docId});

  @override
  Widget build(BuildContext context) {
    var aluno = dados['aluno'] ?? {};
    var resp = dados['responsavel'] ?? {};
    var end = dados['endereco'] ?? {};
    var curso = dados['curso'] ?? {};

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF),
        title: Text("Detalhes do Aluno", style: TextStyle(color: Colors.white)),
        leading: BackButton(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 1000),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // CABEÇALHO COM FOTO
                Row(
                  children: [
                    Container(
                      width: 100, height: 120,
                      decoration: BoxDecoration(
                        color: Colors.grey[200], borderRadius: BorderRadius.circular(12),
                        image: (aluno['foto_url'] != null && aluno['foto_url'] != '') 
                            ? DecorationImage(image: NetworkImage(aluno['foto_url']), fit: BoxFit.cover) : null
                      ),
                      child: (aluno['foto_url'] == '' || aluno['foto_url'] == null) ? Icon(Icons.person, size: 50) : null,
                    ),
                    SizedBox(width: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(aluno['nome'] ?? "Nome não informado", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                        Text("Matrícula ID: $docId", style: TextStyle(color: Colors.white70)),
                        SizedBox(height: 5),
                        Chip(label: Text(dados['status'] ?? "Ativo"), backgroundColor: Colors.greenAccent)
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
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.orange, fontSize: 20, fontWeight: FontWeight.bold)),
          Divider(),
          SizedBox(height: 10),
          ...children
        ],
      ),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text("$label:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]))),
          Expanded(child: Text(value ?? "-", style: TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}