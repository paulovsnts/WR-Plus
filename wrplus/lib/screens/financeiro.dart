import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/financeiro.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';
import '../widgets/comparativo_anual.dart';
import '../widgets/esqueleto.dart';
import '../widgets/formulario_lancamento.dart';
import '../widgets/mensalidades.dart';
import '../widgets/paginacao.dart';
import '../widgets/valor_sigiloso.dart';

const _meses = ["Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"];
const _todos = "Todos";

enum _Aba { lancamentos, mensalidades, comparativo }

class TelaFinanceiro extends StatefulWidget {
  const TelaFinanceiro({super.key});

  @override
  State<TelaFinanceiro> createState() => _TelaFinanceiroState();
}

class _TelaFinanceiroState extends State<TelaFinanceiro> {
  late final _lancamentos = observarLancamentos();
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month);
  bool _anoInteiro = false;
  _Aba _aba = _Aba.lancamentos;
  String _origem = _todos;
  String _tipo = _todos;
  int _pagina = 0;
  int _porPagina = opcoesPorPagina.first;

  void _mudarPeriodo(int passo) => setState(() {
        _mes = _anoInteiro ? DateTime(_mes.year + passo, _mes.month) : DateTime(_mes.year, _mes.month + passo);
        _pagina = 0;
      });

  Future<void> _abrirFormulario(List<Lancamento> todos, [Lancamento? lancamento]) async {
    final usadas = <String, Set<String>>{};
    for (final l in todos) {
      (usadas[l.tipo] ??= {}).add(l.categoria);
    }
    final data = await showDialog<DateTime>(context: context, builder: (_) => FormularioLancamento(lancamento: lancamento, categoriasUsadas: usadas));
    // Mostra o mês do que acabou de ser salvo
    if (data != null && mounted) setState(() => _mes = DateTime(data.year, data.month));
  }

  // Vai para o mês de referência, que fica no fim do identificador
  void _abrirMensalidade(Lancamento l) {
    final referencia = DateTime.tryParse("${l.mensalidade!.split('_').last}-01");
    setState(() {
      _aba = _Aba.mensalidades;
      _anoInteiro = false;
      if (referencia != null) _mes = referencia;
    });
  }

  void _confirmarExclusao(Lancamento l) {
    final avisos = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Excluir lançamento"),
        content: Text("Excluir ${l.categoria} de ${dinheiro(l.centavos)}? Essa ação não tem volta."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          FilledButton(
            style: estiloBotaoPerigo,
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await excluirLancamento(l.id!);
              } catch (e) {
                avisos.showSnackBar(SnackBar(content: Text("Erro ao excluir: $e"), backgroundColor: Cores.perigo));
              }
            },
            child: const Text("Excluir"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Lancamento>>(
        stream: _lancamentos,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const ErroCarregamento();
          final todos = snapshot.data;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: ValueListenableBuilder<bool>(
                  valueListenable: exibirFaturamento,
                  builder: (context, exibir, _) => _conteudo(todos, exibir),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _conteudo(List<Lancamento>? todos, bool exibir) {
    final periodo = todos == null ? <Lancamento>[] : doPeriodo(todos, _mes.year, _anoInteiro ? null : _mes.month);
    String valor(int centavos) => exibir ? dinheiro(centavos) : "R\$ ••••••";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Cabecalho(
          titulo: "Financeiro",
          acoes: [
            OutlinedButton.icon(
              onPressed: () => exibirFaturamento.value = !exibir,
              icon: Icon(exibir ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              label: Text(exibir ? "Ocultar totais" : "Mostrar totais"),
            ),
            if (_aba == _Aba.lancamentos)
              FilledButton.icon(
                onPressed: todos == null ? null : () => _abrirFormulario(todos),
                icon: const Icon(Icons.add),
                label: const Text("Novo lançamento"),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<_Aba>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _Aba.lancamentos, label: Text("Lançamentos")),
              ButtonSegment(value: _Aba.mensalidades, label: Text("Mensalidades")),
              ButtonSegment(value: _Aba.comparativo, label: Text("Comparativo")),
            ],
            selected: {_aba},
            // As mensalidades são sempre de um mês
            onSelectionChanged: (s) => setState(() {
              _aba = s.first;
              if (_aba == _Aba.mensalidades) _anoInteiro = false;
            }),
          ),
        ),
        const SizedBox(height: 16),
        if (_aba != _Aba.comparativo) ...[_seletorPeriodo(), const SizedBox(height: 16)],
        if (_aba == _Aba.mensalidades)
          PainelMensalidades(mes: _mes, exibirValores: exibir)
        else if (todos == null)
          const Column(children: [Esqueleto(altura: 110), SizedBox(height: 16), Esqueleto(altura: 220)])
        else if (_aba == _Aba.comparativo)
          ComparativoAnual(lancamentos: todos, exibirValores: exibir)
        else ...[
          _resumo(periodo, valor),
          const SizedBox(height: 16),
          _graficos(periodo, valor),
          const SizedBox(height: 16),
          _tabelaLancamentos(todos, periodo),
        ],
      ],
    );
  }

  Widget _seletorPeriodo() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.chevron_left), tooltip: "Anterior", onPressed: () => _mudarPeriodo(-1)),
          SizedBox(
            width: 170,
            child: Text(_anoInteiro ? "${_mes.year}" : "${_meses[_mes.month - 1]} ${_mes.year}",
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          IconButton(icon: const Icon(Icons.chevron_right), tooltip: "Próximo", onPressed: () => _mudarPeriodo(1)),
        ]),
        if (_aba == _Aba.lancamentos)
          FilterChip(
          label: const Text("Ano inteiro"),
          selected: _anoInteiro,
          onSelected: (v) => setState(() {
            _anoInteiro = v;
            _pagina = 0;
          }),
        ),
      ],
    );
  }

  Widget _cartao(String titulo, Widget conteudo) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: const TextStyle(color: Cores.azul, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            conteudo,
          ],
        ),
      ),
    );
  }

  // Receitas, despesas e saldo por origem, com o total geral
  Widget _resumo(List<Lancamento> periodo, String Function(int) valor) {
    final geral = totaisDe(periodo);

    TableRow linha(String area, Totais t, bool comParte, {bool negrito = false}) {
      final estilo = TextStyle(fontWeight: negrito ? FontWeight.bold : null);
      Widget celula(String texto, {Color? cor, bool direita = true}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Text(texto, textAlign: direita ? TextAlign.right : TextAlign.left, style: estilo.copyWith(color: cor)),
          );
      final parte = geral.despesas == 0 ? 0.0 : t.despesas / geral.despesas * 100;
      return TableRow(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Cores.borda))),
        children: [
          celula(area, direita: false),
          celula(valor(t.receitas), cor: Cores.sucesso),
          celula(valor(t.despesas), cor: Cores.perigo),
          celula(valor(t.saldo), cor: t.saldo < 0 && exibirFaturamento.value ? Cores.perigo : null),
          if (comParte) celula("${parte.toStringAsFixed(1).replaceAll('.', ',')}%"),
        ],
      );
    }

    Widget titulo(String texto, {bool direita = true}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Text(texto, textAlign: direita ? TextAlign.right : TextAlign.left, style: const TextStyle(color: Cores.textoSuave, fontSize: 13, fontWeight: FontWeight.bold)),
        );

    return _cartao(
      "Resumo financeiro",
      LayoutBuilder(builder: (context, limites) {
        // Em telas estreitas o percentual sai, para o saldo continuar visível
        final comParte = limites.maxWidth >= 640;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: limites.maxWidth < 420 ? 420 : limites.maxWidth,
            child: Table(
              columnWidths: const {0: FlexColumnWidth(1.4)},
              children: [
                TableRow(children: [titulo("Área", direita: false), titulo("Receitas"), titulo("Despesas"), titulo("Saldo"), if (comParte) titulo("% das despesas")]),
                for (final origem in origens) linha(origem, totaisDe(periodo.where((l) => l.origem == origem)), comParte),
                linha("Total geral", geral, comParte, negrito: true),
              ],
            ),
          ),
        );
      }),
    );
  }

  // Um gráfico de despesas por origem, lado a lado quando há espaço
  Widget _graficos(List<Lancamento> periodo, String Function(int) valor) {
    return LayoutBuilder(builder: (context, limites) {
      final duas = limites.maxWidth >= 800;
      final largura = duas ? (limites.maxWidth - 16) / 2 : limites.maxWidth;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [for (final origem in origens) SizedBox(width: largura, child: _cartao("Despesas — $origem", _barras(periodo, origem, valor)))],
      );
    });
  }

  Widget _barras(List<Lancamento> periodo, String origem, String Function(int) valor) {
    final categorias = despesasPorCategoria(periodo, origem);
    if (categorias.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text("Nenhuma despesa no período.", style: TextStyle(color: Cores.textoSuave)),
      );
    }
    final total = categorias.fold(0, (soma, c) => soma + c.value);
    final maior = categorias.first.value;

    return Column(
      children: [
        for (final c in categorias)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Tooltip(
              message: "${c.key}: ${valor(c.value)}",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(c.key, overflow: TextOverflow.ellipsis)),
                    Text("${valor(c.value)}  ·  ${(c.value / total * 100).toStringAsFixed(1).replaceAll('.', ',')}%", style: const TextStyle(fontSize: 13)),
                  ]),
                  const SizedBox(height: 4),
                  FractionallySizedBox(
                    widthFactor: maior == 0 ? 0 : c.value / maior,
                    child: Container(
                      height: 10,
                      decoration: const BoxDecoration(color: Cores.azulClaro, borderRadius: BorderRadius.horizontal(right: Radius.circular(4))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const Divider(),
        Row(children: [
          const Expanded(child: Text("Total", style: TextStyle(fontWeight: FontWeight.bold))),
          Text(valor(total), style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
      ],
    );
  }

  Widget _tabelaLancamentos(List<Lancamento> todos, List<Lancamento> periodo) {
    final filtrados = periodo.where((l) => (_origem == _todos || l.origem == _origem) && (_tipo == _todos || l.tipo == _tipo)).toList();
    final ultima = filtrados.isEmpty ? 0 : (filtrados.length - 1) ~/ _porPagina;
    if (_pagina > ultima) _pagina = ultima;

    Widget filtro(String rotulo, List<String> opcoes, String atual, ValueChanged<String> aoMudar) => Row(mainAxisSize: MainAxisSize.min, children: [
          Text("$rotulo: ", style: const TextStyle(color: Cores.textoSuave)),
          DropdownButton<String>(
            value: atual,
            menuMaxHeight: 300,
            underline: const SizedBox(),
            focusColor: Colors.transparent, // senão fica marcado depois de escolher
            items: [for (final o in [_todos, ...opcoes]) DropdownMenuItem(value: o, child: Text(o))],
            onChanged: (v) => setState(() {
              aoMudar(v!);
              _pagina = 0;
            }),
          ),
        ]);

    return _cartao(
      "Lançamentos",
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(spacing: 24, children: [
            filtro("Origem", origens, _origem, (v) => _origem = v),
            filtro("Tipo", const [receita, despesa], _tipo, (v) => _tipo = v),
          ]),
          const Divider(),
          if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text("Nenhum lançamento no período.", textAlign: TextAlign.center, style: TextStyle(color: Cores.textoSuave)),
            )
          else ...[
            for (final l in filtrados.skip(_pagina * _porPagina).take(_porPagina)) _linha(todos, l),
            const SizedBox(height: 8),
            Paginacao(
              pagina: _pagina,
              porPagina: _porPagina,
              total: filtrados.length,
              aoMudarPagina: (p) => setState(() => _pagina = p),
              aoMudarPorPagina: (n) => setState(() {
                _porPagina = n;
                _pagina = 0;
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _linha(List<Lancamento> todos, Lancamento l) {
    final cor = l.ehReceita ? Cores.sucesso : Cores.perigo;
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Cores.borda))),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: () => l.mensalidade == null ? _abrirFormulario(todos, l) : _abrirMensalidade(l),
        leading: Icon(l.ehReceita ? Icons.arrow_upward : Icons.arrow_downward, color: cor, semanticLabel: l.tipo),
        title: Text(l.descricao.isEmpty ? l.categoria : "${l.categoria} · ${l.descricao}"),
        subtitle: Text("${DateFormat("dd/MM/yyyy").format(l.data)} | ${l.origem} | ${l.tipo}"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(dinheiro(l.centavos), style: TextStyle(color: cor, fontWeight: FontWeight.bold, fontSize: 15)),
            // Receita de mensalidade só muda pela situação do aluno
            if (l.mensalidade != null)
              IconButton(icon: const Icon(Icons.school_outlined), tooltip: "Alterar em Mensalidades", onPressed: () => _abrirMensalidade(l))
            else
              PopupMenuButton<String>(
              tooltip: "Mais ações",
              onSelected: (acao) => acao == 'editar' ? _abrirFormulario(todos, l) : _confirmarExclusao(l),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'editar', child: Text("Editar")),
                PopupMenuItem(value: 'excluir', child: Text("Excluir", style: TextStyle(color: Cores.perigo))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
