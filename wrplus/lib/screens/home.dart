import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'configuracoes.dart';
import 'dashboard.dart';
import 'lista_matriculas.dart';

class HomeScreen extends StatelessWidget {
  void _abrir(BuildContext context, Widget tela) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => tela));
  }

  @override
  Widget build(BuildContext context) {
    final corPrimaria = Theme.of(context).primaryColor;
    final email = FirebaseAuth.instance.currentUser?.email ?? "";

    return Scaffold(
      appBar: AppBar(
        title: Text("WR+ Gestão", style: TextStyle(color: Colors.white)),
        backgroundColor: corPrimaria,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Colors.white),
            onPressed: () => _abrir(context, ConfiguracoesScreen()),
          ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            tooltip: "Sair",
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [corPrimaria, Colors.white],
            stops: [0.0, 0.3],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Bem-vindo!", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text(email, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1,
                    children: [
                      _buildCard("Gerenciar\nMatrículas", Icons.school, corPrimaria,
                          () => _abrir(context, ListaMatriculasScreen())),
                      _buildCard("Financeiro", Icons.account_balance_wallet, Color(0xFFFF6D00), () {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Tela de Financeiro em desenvolvimento")));
                      }),
                      _buildCard("Dashboard", Icons.dashboard, Color(0xFF059669),
                          () => _abrir(context, DashboardScreen())),
                      _buildCard("Configurações", Icons.settings, Color(0xFF6366F1),
                          () => _abrir(context, ConfiguracoesScreen())),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(String titulo, IconData icone, Color cor, VoidCallback aoTocar) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [cor, cor.withValues(alpha: 0.8)],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: Colors.white, size: 48),
              SizedBox(height: 12),
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, height: 1.2)),
            ],
          ),
        ),
      ),
    );
  }
}
