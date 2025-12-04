import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cadastro.dart';
import 'detalhes_matricula.dart';
import 'configuracoes.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ListaMatriculasScreen extends StatelessWidget {
  
  // Função para Alternar Status (Ativo <-> Inativo)
  void _alternarStatus(BuildContext context, String docId, String nome, String statusAtual) {
    String novoStatus = statusAtual == 'Ativo' ? 'Inativo' : 'Ativo';
    String acao = statusAtual == 'Ativo' ? 'arquivar' : 'reativar';
    Color corAcao = statusAtual == 'Ativo' ? Colors.orange : Colors.green;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(statusAtual == 'Ativo' ? "Arquivar Matrícula" : "Reativar Matrícula"),
        content: Text("Deseja $acao a matrícula de $nome?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('alunos').doc(docId).update({'status': novoStatus});
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Status alterado para $novoStatus"), backgroundColor: corAcao));
            },
            child: Text(statusAtual == 'Ativo' ? "Arquivar" : "Reativar", style: TextStyle(color: corAcao, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  void _confirmarExclusao(BuildContext context, String docId, String nomeAluno) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Excluir Definitivamente"),
        content: Text("Tem certeza que deseja apagar $nomeAluno? Essa ação não tem volta."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('alunos').doc(docId).delete();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Excluído."), backgroundColor: Colors.red));
            },
            child: Text("Excluir", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // Duas abas
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Color(0xFF1E40AF),
          title: Text("Matrículas WR+", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          bottom: TabBar(
            indicatorColor: Colors.orange,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: [
              Tab(icon: Icon(Icons.check_circle), text: "Alunos Ativos"),
              Tab(icon: Icon(Icons.archive), text: "Arquivados"),
            ],
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => CadastroScreen()));
              },
              icon: Icon(Icons.add, size: 18),
              label: Text("Nova Matrícula"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
            ),
            SizedBox(width: 20),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: TabBarView(
                children: [
                  _buildLista(context, 'Ativo'),   // Aba 1
                  _buildLista(context, 'Inativo'), // Aba 2
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLista(BuildContext context, String statusFiltro) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('alunos')
          .where('status', isEqualTo: statusFiltro) // Filtra pelo status da aba
          .snapshots(), // Remove o orderBy temporariamente se der erro de índice, mas idealmente .orderBy('data_matricula')
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        var docs = snapshot.data!.docs;
        
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(statusFiltro == 'Ativo' ? Icons.people_outline : Icons.inbox, size: 60, color: Colors.grey[300]),
                SizedBox(height: 10),
                Text("Nenhum aluno $statusFiltro.", style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            var aluno = data['aluno'] ?? {};
            var id = docs[index].id;
            String status = data['status'] ?? 'Ativo';

            return Card(
              margin: EdgeInsets.only(bottom: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                leading: CircleAvatar(
                  radius: 25,
                  backgroundColor: status == 'Ativo' ? Colors.blue[100] : Colors.grey[300],
                  backgroundImage: (aluno['foto_url'] != null && aluno['foto_url'] != '') ? NetworkImage(aluno['foto_url']) : null,
                  child: (aluno['foto_url'] == null || aluno['foto_url'] == '') ? Text(aluno['nome'] != null ? aluno['nome'][0] : "?") : null,
                ),
                title: Text(aluno['nome'] ?? "Sem Nome", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: status == 'Ativo' ? Colors.black : Colors.grey)),
                subtitle: Text("${aluno['serie'] ?? '-'} | ${aluno['periodo'] ?? '-'}", style: TextStyle(color: Colors.grey[600])),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // BOTÃO DE STATUS (CLICÁVEL)
                    ActionChip(
                      label: Text(status, style: TextStyle(color: Colors.white, fontSize: 12)),
                      backgroundColor: status == 'Ativo' ? Colors.green : Colors.grey,
                      onPressed: () => _alternarStatus(context, id, aluno['nome'], status),
                      avatar: Icon(status == 'Ativo' ? Icons.check : Icons.archive, color: Colors.white, size: 14),
                    ),
                    SizedBox(width: 15),
                    
                    IconButton(
                      icon: Icon(Icons.visibility, color: Colors.blue),
                      tooltip: "Ver Detalhes",
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => DetalhesMatriculaScreen(dados: data, docId: id))),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit, color: Colors.orange),
                      tooltip: "Editar",
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => CadastroScreen(docId: id, dadosEdicao: data))),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete, color: Colors.red),
                      tooltip: "Excluir",
                      onPressed: () => _confirmarExclusao(context, id, aluno['nome'] ?? "Aluno"),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}