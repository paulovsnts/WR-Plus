import 'package:flutter/material.dart';
import '../theme/tema.dart';

const opcoesPorPagina = [15, 20, 30, 50, 100];

class Paginacao extends StatelessWidget {
  const Paginacao({super.key, required this.pagina, required this.porPagina, required this.total, required this.aoMudarPagina, required this.aoMudarPorPagina});

  final int pagina; // começa em 0
  final int porPagina;
  final int total;
  final ValueChanged<int> aoMudarPagina;
  final ValueChanged<int> aoMudarPorPagina;

  @override
  Widget build(BuildContext context) {
    final paginas = (total / porPagina).ceil().clamp(1, 1 << 20);
    final primeiro = total == 0 ? 0 : pagina * porPagina + 1;
    final ultimo = ((pagina + 1) * porPagina).clamp(0, total);

    Widget seta(IconData icone, String dica, int destino) => IconButton(
          icon: Icon(icone),
          tooltip: dica,
          visualDensity: VisualDensity.compact,
          onPressed: destino >= 0 && destino < paginas && destino != pagina ? () => aoMudarPagina(destino) : null,
        );

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Text("Por página:", style: TextStyle(color: Cores.textoSuave)),
          const SizedBox(width: 8),
          DropdownButton<int>(
            value: porPagina,
            menuMaxHeight: 300,
            underline: const SizedBox(),
            focusColor: Colors.transparent, // senão fica marcado depois de escolher
            items: [for (final n in opcoesPorPagina) DropdownMenuItem(value: n, child: Text("$n"))],
            onChanged: (n) => aoMudarPorPagina(n!),
          ),
        ]),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text("$primeiro–$ultimo de $total", style: const TextStyle(color: Cores.textoSuave)),
          const SizedBox(width: 8),
          seta(Icons.first_page, "Primeira página", 0),
          seta(Icons.chevron_left, "Página anterior", pagina - 1),
          seta(Icons.chevron_right, "Próxima página", pagina + 1),
          seta(Icons.last_page, "Última página", paginas - 1),
        ]),
      ],
    );
  }
}
