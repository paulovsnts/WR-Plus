import 'package:flutter/material.dart';
import '../models/escolas.dart';
import '../services/escolas.dart';
import '../theme/tema.dart';

class CartaoEscolas extends StatefulWidget {
  const CartaoEscolas({super.key});

  @override
  State<CartaoEscolas> createState() => _CartaoEscolasState();
}

class _CartaoEscolasState extends State<CartaoEscolas> {
  late final _adicionadas = observarEscolasAdicionadas();
  final _nome = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _executar(Future<void> Function() acao) async {
    final avisos = ScaffoldMessenger.of(context);
    try {
      await acao();
    } catch (e) {
      avisos.showSnackBar(SnackBar(content: Text("Erro ao salvar: $e"), backgroundColor: Cores.perigo));
    }
  }

  void _adicionar(List<String> adicionadas) {
    final nome = _nome.text.trim().replaceAll(RegExp(r'\s+'), " ");
    if (chaveEscola(nome).isEmpty) return;

    final existente = nomeOficialEscola(nome, adicionadas);
    if (escolasDisponiveis(adicionadas).contains(existente)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Já cadastrada como \"$existente\".")));
      return;
    }
    _nome.clear();
    _executar(() => adicionarEscola(nome));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: StreamBuilder<List<String>>(
          stream: _adicionadas,
          builder: (context, snapshot) {
            final adicionadas = snapshot.data ?? const <String>[];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text("Estas são as opções do campo Escola no cadastro.", style: TextStyle(color: Cores.textoSuave)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final nome in escolasDisponiveis(adicionadas))
                      // Só as adicionadas aqui podem ser removidas
                      adicionadas.contains(nome)
                          ? InputChip(label: Text(nome), deleteButtonTooltipMessage: "Remover", onDeleted: () => _executar(() => removerEscola(nome)))
                          : Chip(label: Text(nome)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _nome,
                      decoration: const InputDecoration(labelText: "Nova escola"),
                      onSubmitted: (_) => _adicionar(adicionadas),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: snapshot.hasData ? () => _adicionar(adicionadas) : null,
                    icon: const Icon(Icons.add),
                    label: const Text("Adicionar"),
                  ),
                ]),
              ],
            );
          },
        ),
      ),
    );
  }
}
