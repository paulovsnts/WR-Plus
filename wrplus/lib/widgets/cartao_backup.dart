import 'package:flutter/material.dart';
import '../services/backup.dart';
import '../theme/tema.dart';

class CartaoBackup extends StatefulWidget {
  const CartaoBackup({super.key});

  @override
  State<CartaoBackup> createState() => _CartaoBackupState();
}

class _CartaoBackupState extends State<CartaoBackup> {
  bool _gerando = false;

  Future<void> _baixar() async {
    final avisos = ScaffoldMessenger.of(context);
    setState(() => _gerando = true);
    try {
      final quantidade = await baixarBackup();
      avisos.showSnackBar(SnackBar(content: Text("Backup gerado com $quantidade matrículas. Confira a pasta de downloads."), backgroundColor: Cores.sucesso));
    } catch (e) {
      avisos.showSnackBar(SnackBar(content: Text("Erro ao gerar backup: $e"), backgroundColor: Cores.perigo));
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(children: [
              Icon(Icons.backup_outlined, color: Cores.azul, size: 30),
              SizedBox(width: 15),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("Backup dos dados", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text("Baixa matrículas, mensalidades e lançamentos num arquivo. Fotos e contratos vão apenas como links.", style: TextStyle(color: Cores.textoSuave)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            const Text("O arquivo contém dados pessoais, como CPF e endereço. Guarde em local seguro e não envie por mensagem.",
                style: TextStyle(color: Cores.perigo, fontSize: 13)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _gerando ? null : _baixar,
              icon: _gerando ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download),
              label: Text(_gerando ? "Gerando..." : "Baixar backup"),
            ),
          ],
        ),
      ),
    );
  }
}
