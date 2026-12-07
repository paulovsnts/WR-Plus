import 'package:flutter/material.dart';
import '../theme/tema.dart';

// Marcado pelo cadastro quando há alterações não salvas
bool formularioAlterado = false;

// Nome da seção aberta no menu, usado como primeiro nível do breadcrumb
String nomeSecaoAtual = "Início";

Future<bool> confirmarSaida(BuildContext context) async {
  if (!formularioAlterado) return true;
  final sair = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text("Descartar alterações?"),
      content: const Text("O que foi preenchido e não salvo será perdido."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Continuar editando")),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), style: estiloBotaoPerigo, child: const Text("Descartar")),
      ],
    ),
  );
  if (sair == true) formularioAlterado = false;
  return sair == true;
}

// Breadcrumb, título e ações no topo de cada página
class Cabecalho extends StatelessWidget {
  const Cabecalho({super.key, required this.titulo, this.trilha = const [], this.acoes = const []});

  final String titulo;
  // Níveis anteriores; o primeiro volta à raiz da seção
  final List<String> trilha;
  final List<Widget> acoes;

  Future<void> _voltarAoInicio(BuildContext context) async {
    final navegador = Navigator.of(context);
    if (await confirmarSaida(context)) navegador.popUntil((rota) => rota.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    const suave = TextStyle(color: Cores.textoSuave, fontSize: 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (trilha.isNotEmpty)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < trilha.length; i++) ...[
                if (i == 0)
                  InkWell(
                    onTap: () => _voltarAoInicio(context),
                    child: Text(trilha[i], style: suave.copyWith(color: Cores.azulClaro, decoration: TextDecoration.underline)),
                  )
                else
                  Text(trilha[i], style: suave),
                const Icon(Icons.chevron_right, size: 18, color: Cores.textoSuave),
              ],
              Text(titulo, style: suave),
            ],
          ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(titulo, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Cores.azul)),
              if (acoes.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: acoes),
            ],
          ),
        ),
      ],
    );
  }
}
