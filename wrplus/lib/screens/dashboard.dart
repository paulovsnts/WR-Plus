import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'lista_matriculas.dart';
import 'configuracoes.dart';

class DashboardScreen extends StatelessWidget {
  
  // Função para limpar string de dinheiro e converter para double
  double _parseValor(String valorString) {
    try {
      String limpo = valorString.replaceAll("R\$", "").replaceAll(".", "").replaceAll(",", ".").trim();
      return double.parse(limpo);
    } catch (e) {
      return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF),
        title: Row(
          children: [
            Icon(Icons.dashboard, color: Colors.white), 
            SizedBox(width: 10), 
            Text("Painel WR+", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Colors.white),
            tooltip: "Configurações",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ConfiguracoesScreen())),
          ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.redAccent),
            tooltip: "Sair",
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
          SizedBox(width: 20),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('alunos').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

          var docs = snapshot.data!.docs;
          
          // --- CÁLCULOS EM TEMPO REAL ---
          int total = docs.length;
          int ativos = 0;
          int arquivados = 0;
          double faturamento = 0.0;

          for (var doc in docs) {
            var data = doc.data() as Map<String, dynamic>;
            String status = data['status'] ?? 'Ativo';
            
            if (status == 'Ativo') {
              ativos++;
              // Soma faturamento
              var curso = data['curso'] ?? {};
              faturamento += _parseValor(curso['valor'] ?? "0");
            } else {
              arquivados++;
            }
          }

          final moeda = NumberFormat.simpleCurrency(locale: "pt_BR");

          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: const EdgeInsets.all(30.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Visão Geral", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),
                    SizedBox(height: 20),

                    // --- GRID DE CARDS ---
                    Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: [
                        _buildStatCard("Alunos Ativos", "$ativos", Icons.people, Colors.blue),
                        _buildStatCard("Arquivados", "$arquivados", Icons.archive, Colors.grey),
                        _buildStatCard("Faturamento Mensal", moeda.format(faturamento), Icons.attach_money, Colors.green),
                        _buildStatCard("Total Cadastros", "$total", Icons.folder_copy, Colors.orange),
                      ],
                    ),

                    SizedBox(height: 40),
                    Divider(),
                    SizedBox(height: 40),

                    // --- BOTÃO GIGANTE PARA AÇÃO PRINCIPAL ---
                    Center(
                      child: SizedBox(
                        width: 300,
                        height: 60,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => ListaMatriculasScreen()));
                          },
                          icon: Icon(Icons.list_alt, size: 28),
                          label: Text("Gerenciar Matrículas", style: TextStyle(fontSize: 18)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF1E40AF),
                            foregroundColor: Colors.white,
                            elevation: 5,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                        ),
                      ),
                    ),
                    
                    SizedBox(height: 20),
                    Center(child: Text("Acesse o gerenciador para cadastrar, editar ou excluir alunos.", style: TextStyle(color: Colors.grey))),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 250,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0,4))],
        border: Border(left: BorderSide(color: color, width: 5))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 30),
              Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: 15),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }
}