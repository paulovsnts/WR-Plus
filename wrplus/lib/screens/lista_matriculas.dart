import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cadastro.dart'; 
import 'detalhes_matricula.dart'; 

class ListaMatriculasScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF),
        title: Text("Matrículas WR+", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('alunos').orderBy('data_matricula', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
                
                var docs = snapshot.data!.docs;
                if (docs.isEmpty) return Center(child: Text("Nenhuma matrícula encontrada.", style: TextStyle(color: Colors.white)));

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    var aluno = data['aluno'] ?? {};
                    var id = docs[index].id;

                    return Card(
                      margin: EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        leading: CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.blue[100],
                          backgroundImage: (aluno['foto_url'] != null && aluno['foto_url'] != '') 
                            ? NetworkImage(aluno['foto_url']) 
                            : null,
                          child: (aluno['foto_url'] == null || aluno['foto_url'] == '') 
                            ? Text(aluno['nome'] != null ? aluno['nome'][0] : "?") 
                            : null,
                        ),
                        title: Text(aluno['nome'] ?? "Sem Nome", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        subtitle: Text("${aluno['serie'] ?? ''} - ${aluno['periodo'] ?? ''}", style: TextStyle(color: Colors.grey[600])),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Chip(
                              label: Text(data['status'] ?? 'Ativo', style: TextStyle(color: Colors.white, fontSize: 12)),
                              backgroundColor: Colors.green,
                            ),
                            SizedBox(width: 15),
                            IconButton(
                              icon: Icon(Icons.visibility, color: Colors.blue),
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => DetalhesMatriculaScreen(dados: data, docId: id)));
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}