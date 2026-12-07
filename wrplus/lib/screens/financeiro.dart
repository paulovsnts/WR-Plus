import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';

class TelaFinanceiro extends StatelessWidget {
  const TelaFinanceiro({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Cabecalho(titulo: "Financeiro"),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.construction, size: 56, color: Cores.laranja),
                    SizedBox(height: 12),
                    Text("Tela de Financeiro em desenvolvimento", style: TextStyle(color: Cores.textoSuave)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
