import 'dart:math';
import 'package:flutter/material.dart';
import '../services/comparativo.dart';
import '../services/financeiro.dart';
import '../services/matriculas.dart';
import '../theme/tema.dart';
import 'esqueleto.dart';
import 'formulario_lancamento.dart';

// Indicadores de um ano letivo comparado com o anterior
class ComparativoAnual extends StatefulWidget {
  const ComparativoAnual({super.key, required this.lancamentos, required this.exibirValores});

  final List<Lancamento> lancamentos;
  final bool exibirValores;

  @override
  State<ComparativoAnual> createState() => _ComparativoAnualState();
}

class _ComparativoAnualState extends State<ComparativoAnual> {
  late final _matriculas = observarMatriculas();
  int? _escolhido;

  String _valor(int centavos) => widget.exibirValores ? dinheiro(centavos) : "R\$ ••••••";

  String _diferenca(int centavos) => widget.exibirValores ? "${centavos > 0 ? '+' : ''}${dinheiro(centavos)}" : "R\$ ••••••";

  Color? _corDe(int diferenca) => !widget.exibirValores || diferenca == 0 ? null : (diferenca > 0 ? Cores.sucesso : Cores.perigo);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Matricula>>(
      stream: _matriculas,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const ErroCarregamento();
        final todas = snapshot.data;
        if (todas == null) return const Column(children: [Esqueleto(altura: 110), SizedBox(height: 16), Esqueleto(altura: 220)]);

        // O primeiro ano não tem com o que comparar
        final anos = anosLetivos(todas).where((a) => a > primeiroAnoLetivo).toList();
        final comDados = anos.where((a) => todas.any((m) => m.anoLetivo == a));
        final ano = _escolhido ?? (comDados.isEmpty ? anos.first : comDados.last);
        final r = comparar(todas, ano);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [for (final a in anos) ButtonSegment(value: a, label: Text("$a vs ${a - 1}"))],
                selected: {ano},
                onSelectionChanged: (s) => setState(() => _escolhido = s.first),
              ),
              if (ano > DateTime.now().year)
                Text("As matrículas de $ano estão abertas: os números ainda vão mudar.", style: const TextStyle(color: Cores.textoSuave)),
            ]),
            const SizedBox(height: 16),
            _indicadores(r, ano),
            const SizedBox(height: 16),
            _mensalidades(r, ano),
            const SizedBox(height: 16),
            _caixa(ano),
          ],
        );
      },
    );
  }

  Widget _indicadores(Comparativo r, int ano) {
    final itens = [
      ("Alunos novos", "primeira matrícula em $ano", r.novos, Icons.person_add_alt, Cores.sucesso),
      ("Reativados", "voltaram em $ano", r.reativados, Icons.replay, Cores.azul),
      ("Não voltaram", "de ${ano - 1}, sem matrícula em $ano", r.naoVoltaram, Icons.person_remove_outlined, Cores.perigo),
      ("Mudaram de escola", "em relação a ${ano - 1}", r.mudaramEscola, Icons.school_outlined, Cores.laranja),
      ("Saíram no meio do ano", "arquivados em $ano", r.desistiram, Icons.logout, Cores.textoSuave),
    ];
    return LayoutBuilder(builder: (context, limites) {
      final colunas = limites.maxWidth >= 1000 ? 5 : (limites.maxWidth >= 600 ? 3 : (limites.maxWidth >= 360 ? 2 : 1));
      final largura = (limites.maxWidth - 12 * (colunas - 1)) / colunas;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (titulo, explicacao, alunos, icone, cor) in itens)
            SizedBox(
              width: largura,
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: alunos.isEmpty ? null : () => _listarAlunos(titulo, alunos),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icone, color: cor),
                        const SizedBox(height: 8),
                        Text("${alunos.length}", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                        Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(explicacao, style: const TextStyle(color: Cores.textoSuave, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Text(alunos.isEmpty ? "" : "Ver nomes", style: const TextStyle(color: Cores.azul, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }

  void _listarAlunos(String titulo, List<Aluno> alunos) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("$titulo (${alunos.length})"),
        content: SizedBox(
          width: 420,
          height: min(360, alunos.length * 72),
          child: ListView(
            children: [
              for (final a in alunos)
                ListTile(contentPadding: EdgeInsets.zero, title: Text(a.nome), subtitle: a.detalhe.isEmpty ? null : Text(a.detalhe)),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Fechar"))],
      ),
    );
  }

  Widget _cartao(String titulo, String explicacao, List<Widget> filhos) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: const TextStyle(color: Cores.azul, fontSize: 17, fontWeight: FontWeight.bold)),
            Text(explicacao, style: const TextStyle(color: Cores.textoSuave, fontSize: 13)),
            const SizedBox(height: 16),
            ...filhos,
          ],
        ),
      ),
    );
  }

  // Barra horizontal com o rótulo e o valor escritos acima
  Widget _barra(String rotulo, String texto, double proporcao, Color cor, {Color? corTexto}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(rotulo)),
            Text(texto, style: TextStyle(fontWeight: FontWeight.bold, color: corTexto)),
          ]),
          const SizedBox(height: 4),
          FractionallySizedBox(
            widthFactor: proporcao.isNaN ? 0 : proporcao.clamp(0, 1),
            child: Container(height: 10, decoration: BoxDecoration(color: cor, borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)))),
          ),
        ],
      ),
    );
  }

  Widget _mensalidades(Comparativo r, int ano) {
    final diferenca = r.mensalidadeAgora - r.mensalidadeAntes;
    final percentual = r.mensalidadeAntes == 0 || !widget.exibirValores
        ? ""
        : " (${diferenca > 0 ? '+' : ''}${(diferenca / r.mensalidadeAntes * 100).toStringAsFixed(1).replaceAll('.', ',')}%)";
    final maiorAno = max(r.mensalidadeAntes, r.mensalidadeAgora);
    final parcelas = [("Entradas (novos e reativados)", r.ganhoEntradas), ("Saídas", -r.perdaSaidas), ("Reajustes de quem continuou", r.ajusteMantidos)];
    final maiorParcela = parcelas.fold(0, (m, p) => max(m, p.$2.abs()));

    return _cartao(
      "Faturamento mensal previsto",
      "Soma das mensalidades de quem está ativo ou concluiu o ano.",
      [
        _barra("${ano - 1} · ${r.alunosAntes} alunos", _valor(r.mensalidadeAntes), r.mensalidadeAntes / maiorAno, Cores.textoSuave),
        _barra("$ano · ${r.alunosAgora} alunos", _valor(r.mensalidadeAgora), r.mensalidadeAgora / maiorAno, Cores.azulClaro),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            const Expanded(child: Text("Diferença", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            Text("${_diferenca(diferenca)}$percentual", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _corDe(diferenca))),
          ]),
        ),
        for (final (rotulo, valor) in parcelas)
          _barra(rotulo, _diferenca(valor), valor.abs() / maiorParcela, valor < 0 ? Cores.perigo : Cores.sucesso, corTexto: _corDe(valor)),
      ],
    );
  }

  // O que de fato foi lançado em cada ano
  Widget _caixa(int ano) {
    final antes = totaisDe(doPeriodo(widget.lancamentos, ano - 1, null));
    final agora = totaisDe(doPeriodo(widget.lancamentos, ano, null));

    Widget celula(String texto, {bool direita = true, bool titulo = false, Color? cor}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Text(
            texto,
            textAlign: direita ? TextAlign.right : TextAlign.left,
            style: TextStyle(color: titulo ? Cores.textoSuave : cor, fontWeight: titulo ? FontWeight.bold : null, fontSize: 13),
          ),
        );

    return _cartao(
      "Caixa realizado",
      "Lançamentos das duas áreas. Anos ainda em andamento aparecem incompletos.",
      [
        Table(
          columnWidths: const {0: FlexColumnWidth(0.8)},
          children: [
            TableRow(children: [celula("", titulo: true), celula("${ano - 1}", titulo: true), celula("$ano", titulo: true), celula("Diferença", titulo: true)]),
            for (final (nome, a, b, subirEBom) in [
              ("Receitas", antes.receitas, agora.receitas, true),
              ("Despesas", antes.despesas, agora.despesas, false),
              ("Saldo", antes.saldo, agora.saldo, true),
            ])
              TableRow(
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Cores.borda))),
                children: [celula(nome, direita: false), celula(_valor(a)), celula(_valor(b)), celula(_diferenca(b - a), cor: _corDe(subirEBom ? b - a : a - b))],
              ),
          ],
        ),
      ],
    );
  }
}
