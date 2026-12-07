import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/matriculas.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';
import '../widgets/esqueleto.dart';
import '../widgets/valor_sigiloso.dart';
import 'cadastro.dart';

class TelaInicio extends StatefulWidget {
  const TelaInicio({super.key, required this.abrirMatriculas});

  final ValueChanged<int> abrirMatriculas;

  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio> {
  late final _matriculas = observarMatriculas();
  int _ano = anoLetivoPadrao();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Cabecalho(
              titulo: "Visão Geral",
              acoes: [
                OutlinedButton.icon(onPressed: () => widget.abrirMatriculas(_ano), icon: const Icon(Icons.list_alt), label: const Text("Ver matrículas")),
                FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CadastroScreen(anoLetivo: _ano))),
                  icon: const Icon(Icons.add),
                  label: Text("Nova Matrícula $_ano"),
                ),
              ],
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<Matricula>>(
              stream: _matriculas,
              builder: (context, snapshot) {
                if (snapshot.hasError) return const ErroCarregamento();
                final lista = snapshot.data?.where((m) => m.anoLetivo == _ano).toList();
                final ativas = lista?.where((m) => m.ativa).toList();
                final moeda = NumberFormat.simpleCurrency(locale: "pt_BR");

                final seletor = SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [for (final ano in anosLetivos(snapshot.data ?? const [])) ButtonSegment(value: ano, label: Text("$ano"))],
                  selected: {_ano},
                  onSelectionChanged: (selecao) => setState(() => _ano = selecao.first),
                );

                final indicadores = _grade([
                  _indicador("Alunos Ativos", ativas == null ? null : "${ativas.length}", Icons.people_outline, Cores.azul),
                  _indicador("Arquivados", lista == null ? null : "${lista.length - ativas!.length}", Icons.archive_outlined, Cores.textoSuave),
                  _indicador("Faturamento Mensal", ativas == null ? null : moeda.format(ativas.fold(0.0, (total, m) => total + m.mensalidade)), Icons.attach_money, Cores.sucesso, sigiloso: true),
                  _indicador("Total Cadastros", lista == null ? null : "${lista.length}", Icons.folder_copy_outlined, Cores.laranja),
                ]);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [seletor, const SizedBox(height: 16), indicadores],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // 4, 2 ou 1 cartão por linha, conforme a largura
  Widget _grade(List<Widget> cartoes) {
    return LayoutBuilder(builder: (context, limites) {
      final colunas = limites.maxWidth >= 900 ? 4 : (limites.maxWidth >= 480 ? 2 : 1);
      final largura = (limites.maxWidth - 16 * (colunas - 1)) / colunas;
      return Wrap(spacing: 16, runSpacing: 16, children: [for (final c in cartoes) SizedBox(width: largura, child: c)]);
    });
  }

  Widget _indicador(String titulo, String? valor, IconData icone, Color cor, {bool sigiloso = false}) {
    const estiloValor = TextStyle(fontSize: 28, fontWeight: FontWeight.bold);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icone, color: cor),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: const TextStyle(color: Cores.textoSuave, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: valor == null
                  ? const Esqueleto(largura: 110, altura: 30)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: sigiloso ? ValorSigiloso(valor, estilo: estiloValor, corIcone: Cores.textoSuave) : Text(valor, style: estiloValor),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
