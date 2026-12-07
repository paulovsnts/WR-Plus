import 'package:flutter/material.dart';

// Vale para todas as telas; começa oculto a cada login
final exibirFaturamento = ValueNotifier<bool>(false);

// Valor em dinheiro com botão de olho para mostrar ou ocultar
class ValorSigiloso extends StatelessWidget {
  const ValorSigiloso(this.valor, {super.key, required this.estilo, required this.corIcone});

  final String valor;
  final TextStyle estilo;
  final Color corIcone;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: exibirFaturamento,
      builder: (context, exibir, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(exibir ? valor : "R\$ ••••••", style: estilo),
          const SizedBox(width: 4),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(exibir ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: corIcone, size: 20),
            tooltip: exibir ? "Ocultar faturamento" : "Mostrar faturamento",
            onPressed: () => exibirFaturamento.value = !exibir,
          ),
        ],
      ),
    );
  }
}
