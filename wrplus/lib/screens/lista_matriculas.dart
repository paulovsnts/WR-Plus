import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/opcoes_escolares.dart';
import '../models/escolas.dart';
import '../services/matriculas.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';
import '../widgets/esqueleto.dart';
import '../widgets/paginacao.dart';
import '../widgets/valor_sigiloso.dart';
import 'cadastro.dart';
import 'detalhes_matricula.dart';

const _azul = Cores.azul;

// Mantido enquanto o app estiver aberto
int _porPagina = opcoesPorPagina.first;

class ListaMatriculasScreen extends StatefulWidget {
  ListaMatriculasScreen({this.anoInicial});

  final int? anoInicial;

  @override
  _ListaMatriculasScreenState createState() => _ListaMatriculasScreenState();
}

class _ListaMatriculasScreenState extends State<ListaMatriculasScreen> {
  final _buscaController = TextEditingController();
  String _busca = "";
  final List<String> _seriesFiltro = [];
  final List<String> _escolasFiltro = [];
  final List<String> _turnosFiltro = [];
  bool _filtrosAtivos = false;
  late final _matriculas = observarMatriculas();
  String _statusAba = 'Ativo';
  int _pagina = 0;
  late int _ano = widget.anoInicial ?? anoLetivoPadrao();

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  // Função para Alternar Status (Ativo <-> Inativo)
  void _alternarStatus(BuildContext context, String docId, String nome, String statusAtual) {
    String novoStatus = statusAtual == 'Ativo' ? 'Inativo' : 'Ativo';
    String acao = statusAtual == 'Ativo' ? 'arquivar' : 'reativar';
    Color corAcao = statusAtual == 'Ativo' ? Colors.orange : Colors.green;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(statusAtual == 'Ativo' ? "Arquivar Matrícula" : "Reativar Matrícula"),
        content: Text("Deseja $acao a matrícula de $nome?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await alterarStatus(docId, novoStatus);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Status alterado para $novoStatus"), backgroundColor: corAcao));
            },
            child: Text(statusAtual == 'Ativo' ? "Arquivar" : "Reativar", style: TextStyle(color: corAcao, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  void _confirmarExclusao(BuildContext context, String docId, String nomeAluno) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Excluir Definitivamente"),
        content: Text("Tem certeza que deseja apagar $nomeAluno? Essa ação não tem volta."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('alunos').doc(docId).delete();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Excluído."), backgroundColor: Colors.red));
            },
            child: Text("Excluir", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  // --- ANO LETIVO ---

  void _confirmarConclusao(BuildContext context, List<Matricula> matriculas) {
    if (matriculas.isEmpty) return;
    final uma = matriculas.length == 1;
    final alvo = uma ? "a matrícula de ${matriculas.first.nome}" : "as ${matriculas.length} matrículas ativas";

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Concluir ano letivo $_ano"),
        content: Text("Inativar $alvo com a observação \"$motivoConclusao\"?\n\nNenhum registro é excluído.${uma ? '' : ' Antes, baixe um backup em Configurações.'}"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancelar")),
          FilledButton(
            onPressed: () async {
              final avisos = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              try {
                await concluirAnoLetivo(matriculas);
                avisos.showSnackBar(SnackBar(content: Text(uma ? "Ano letivo concluído." : "${matriculas.length} matrículas concluídas."), backgroundColor: Cores.sucesso));
              } catch (e) {
                avisos.showSnackBar(SnackBar(content: Text("Erro ao concluir: $e"), backgroundColor: Cores.perigo));
              }
            },
            child: Text("Concluir"),
          ),
        ],
      ),
    );
  }

  void _trocarAno(int ano) {
    setState(() {
      _ano = ano;
      _statusAba = 'Ativo';
      _pagina = 0;
      _seriesFiltro.clear();
      _escolasFiltro.clear();
      _turnosFiltro.clear();
      _filtrosAtivos = false;
    });
  }

  // --- BUSCA E FILTROS ---

  void _limparFiltros() {
    setState(() {
      _pagina = 0;
      _seriesFiltro.clear();
      _escolasFiltro.clear();
      _turnosFiltro.clear();
      _filtrosAtivos = false;
    });
  }

  // Agrupa variações do mesmo nome nos filtros
  String _normalizarEscola(String nome) {
    final oficial = nomeOficialEscola(nome);
    if (Escola.values.any((e) => e.nome == oficial)) return oficial;
    return nome
        .trim()
        .split(RegExp(r'\s+'))
        .map((p) => p.isEmpty ? "" : p[0].toUpperCase() + p.substring(1).toLowerCase())
        .join(" ");
  }

  List<Matricula> _filtrar(List<Matricula> todas) {
    return todas.where((m) {
      if (m.status != _statusAba) return false;
      if (_busca.isNotEmpty && !m.nome.toLowerCase().contains(_busca)) return false;
      if (_seriesFiltro.isNotEmpty && !_seriesFiltro.contains(m.aluno['serie'])) return false;
      if (_escolasFiltro.isNotEmpty) {
        final escola = m.aluno['escola']?.toString() ?? "";
        if (escola.isEmpty || !_escolasFiltro.contains(_normalizarEscola(escola))) return false;
      }
      if (_turnosFiltro.isNotEmpty && !_turnosFiltro.contains(m.aluno['periodo'])) return false;
      return true;
    }).toList()
      ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
  }

  void _abrirFiltros(BuildContext context, List<Matricula> matriculas) {
    final series = <String>{};
    final escolas = <String>{};
    final periodos = <String>{};

    for (final m in matriculas) {
      final aluno = m.aluno;
      final serie = aluno['serie']?.toString() ?? "";
      final escola = aluno['escola']?.toString() ?? "";
      final periodo = aluno['periodo']?.toString() ?? "";
      if (serie.isNotEmpty) series.add(serie);
      if (escola.isNotEmpty) escolas.add(_normalizarEscola(escola));
      if (periodo.isNotEmpty) periodos.add(periodo);
    }

    int posicao(List<String> ordem, String item) {
      final i = ordem.indexOf(item);
      return i == -1 ? 999 : i;
    }

    final listaSeries = series.toList()..sort((a, b) => posicao(seriesEscolares, a).compareTo(posicao(seriesEscolares, b)));
    final listaEscolas = escolas.toList()..sort();
    final listaTurnos = periodos.toList()..sort((a, b) => posicao(turnos, a).compareTo(posicao(turnos, b)));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            Widget chips(List<String> opcoes, List<String> selecionados) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: opcoes
                      .map((opcao) => FilterChip(
                            label: Text(opcao),
                            selected: selecionados.contains(opcao),
                            onSelected: (marcado) => setModalState(() => marcado ? selecionados.add(opcao) : selecionados.remove(opcao)),
                            selectedColor: _azul.withValues(alpha: 0.3),
                            checkmarkColor: _azul,
                          ))
                      .toList(),
                );
            const estiloTitulo = TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.bold);

            return Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Filtros", style: TextStyle(color: _azul, fontSize: 24, fontWeight: FontWeight.bold)),
                      Row(children: [
                        TextButton.icon(
                          icon: Icon(Icons.clear_all, size: 18),
                          label: Text("Limpar"),
                          style: TextButton.styleFrom(foregroundColor: Colors.grey),
                          onPressed: () => setModalState(() {
                            _seriesFiltro.clear();
                            _escolasFiltro.clear();
                            _turnosFiltro.clear();
                          }),
                        ),
                        IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                      ]),
                    ],
                  ),
                  Divider(),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        if (listaSeries.isNotEmpty) ...[
                          Text("Série", style: estiloTitulo),
                          SizedBox(height: 10),
                          chips(listaSeries, _seriesFiltro),
                          SizedBox(height: 20),
                        ],
                        if (listaEscolas.isNotEmpty) ...[
                          Text("Escola", style: estiloTitulo),
                          SizedBox(height: 10),
                          chips(listaEscolas, _escolasFiltro),
                          SizedBox(height: 20),
                        ],
                        if (listaTurnos.isNotEmpty) ...[
                          Text("Turno", style: estiloTitulo),
                          SizedBox(height: 10),
                          chips(listaTurnos, _turnosFiltro),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _pagina = 0;
                          _filtrosAtivos = _seriesFiltro.isNotEmpty || _escolasFiltro.isNotEmpty || _turnosFiltro.isNotEmpty;
                        });
                        Navigator.pop(ctx);
                      },
                      child: Text("Aplicar Filtros", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // --- TELA ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: StreamBuilder<List<Matricula>>(
            stream: _matriculas,
            builder: (context, snapshot) {
              if (snapshot.hasError) return const ErroCarregamento();
              return _buildConteudo(context, snapshot.data);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildConteudo(BuildContext context, List<Matricula>? todosOsAnos) {
    final todas = todosOsAnos?.where((m) => m.anoLetivo == _ano).toList();
    final aConcluir = todas?.where((m) => m.ativa).toList() ?? <Matricula>[];
    final filtradas = todas == null ? <Matricula>[] : _filtrar(todas);
    final ultimaPagina = filtradas.isEmpty ? 0 : (filtradas.length - 1) ~/ _porPagina;
    if (todas != null && _pagina > ultimaPagina) _pagina = ultimaPagina;
    final visiveis = filtradas.skip(_pagina * _porPagina).take(_porPagina).toList();
    final ativas = todas?.where((m) => m.ativa).length;

    Widget aba(String status, String titulo, int? quantidade) => ChoiceChip(
          label: Text(quantidade == null ? titulo : "$titulo ($quantidade)"),
          selected: _statusAba == status,
          onSelected: (_) => setState(() {
            _statusAba = status;
            _pagina = 0;
          }),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Cabecalho(
            titulo: "Matrículas",
            acoes: [
              // Só aparece para anos que já estão no fim ou encerrados
              if (aConcluir.isNotEmpty && _ano <= DateTime.now().year)
                OutlinedButton.icon(
                  onPressed: () => _confirmarConclusao(context, aConcluir),
                  icon: const Icon(Icons.event_available, size: 18),
                  label: Text("Concluir ano letivo $_ano"),
                ),
              FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => CadastroScreen(anoLetivo: _ano))),
                icon: const Icon(Icons.add, size: 18),
                label: Text("Nova Matrícula $_ano"),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [for (final ano in anosLetivos(todosOsAnos ?? const [])) ButtonSegment(value: ano, label: Text("Matrículas $ano"))],
            selected: {_ano},
            onSelectionChanged: (selecao) => _trocarAno(selecao.first),
          ),
          const SizedBox(height: 12),
          _buildBarraBusca(context, todas),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            aba('Ativo', "Alunos Ativos", ativas),
            aba('Inativo', "Arquivados", todas == null ? null : todas.length - ativas!),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: todas == null
                ? _buildCarregando()
                : filtradas.isEmpty
                    ? _buildVazio()
                    : ListView.builder(
                        // Volta ao topo ao trocar de página
                        key: ValueKey("$_statusAba-$_pagina-$_porPagina"),
                        itemCount: visiveis.length,
                        itemBuilder: (context, index) => _buildItem(context, visiveis[index]),
                      ),
          ),
          if (filtradas.isNotEmpty) ...[
            Paginacao(
              pagina: _pagina,
              porPagina: _porPagina,
              total: filtradas.length,
              aoMudarPagina: (p) => setState(() => _pagina = p),
              aoMudarPorPagina: (n) => setState(() {
                _porPagina = n;
                _pagina = 0;
              }),
            ),
            _buildTotal(filtradas.length, filtradas.fold(0.0, (total, m) => total + m.mensalidade)),
          ],
        ],
      ),
    );
  }

  Widget _buildBarraBusca(BuildContext context, List<Matricula>? todas) {
    final quantidadeFiltros = _seriesFiltro.length + _escolasFiltro.length + _turnosFiltro.length;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _buscaController,
            onChanged: (valor) => setState(() {
              _busca = valor.toLowerCase();
              _pagina = 0;
            }),
            decoration: InputDecoration(
              hintText: "Pesquisar aluno por nome...",
              prefixIcon: const Icon(Icons.search, color: _azul),
              suffixIcon: _busca.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _buscaController.clear();
                        _busca = "";
                        _pagina = 0;
                      }),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 10),
        // As opções dos filtros vêm de todos os alunos, ativos e arquivados
        OutlinedButton.icon(
          icon: const Icon(Icons.filter_list),
          label: Text(_filtrosAtivos ? "Filtros ($quantidadeFiltros)" : "Filtros"),
          onPressed: todas == null ? null : () => _abrirFiltros(context, todas),
        ),
        if (_filtrosAtivos)
          IconButton(icon: const Icon(Icons.filter_list_off, color: Cores.perigo), tooltip: "Limpar filtros", onPressed: _limparFiltros),
      ],
    );
  }

  Widget _buildCarregando() {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(children: [
              Esqueleto(largura: 50, altura: 50, raio: 25),
              SizedBox(width: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Esqueleto(largura: 190, altura: 16),
                SizedBox(height: 8),
                Esqueleto(largura: 120, altura: 12),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildVazio() {
    final filtrando = _busca.isNotEmpty || _filtrosAtivos;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(filtrando ? Icons.search_off : (_statusAba == 'Ativo' ? Icons.people_outline : Icons.inbox), size: 60, color: Colors.grey[300]),
          const SizedBox(height: 10),
          Text(filtrando ? "Nenhum aluno encontrado com os critérios selecionados." : "Nenhum aluno $_statusAba.",
              textAlign: TextAlign.center, style: const TextStyle(color: Cores.textoSuave)),
          if (_filtrosAtivos) ...[
            const SizedBox(height: 10),
            TextButton.icon(icon: const Icon(Icons.clear_all), label: const Text("Limpar filtros"), onPressed: _limparFiltros),
          ],
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, Matricula m) {
    final aluno = m.aluno;
    final data = m.dados;
    final id = m.id;
    final foto = aluno['foto_url']?.toString() ?? "";
    final estreito = MediaQuery.sizeOf(context).width < 700;
    String valor = m.curso['valor']?.toString() ?? "R\$ 0,00";
    if (!valor.startsWith("R\$")) valor = "R\$ $valor";

    void verDetalhes() => Navigator.push(context, MaterialPageRoute(builder: (context) => DetalhesMatriculaScreen(dados: data, docId: id)));
    void editar() => Navigator.push(context, MaterialPageRoute(builder: (context) => CadastroScreen(docId: id, dadosEdicao: data)));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          onTap: verDetalhes,
          leading: CircleAvatar(
            radius: 25,
            backgroundColor: m.ativa ? Colors.blue[100] : Colors.grey[300],
            backgroundImage: foto.isNotEmpty ? NetworkImage(foto) : null,
            child: foto.isEmpty ? Text(m.nome.isNotEmpty ? m.nome[0] : "?") : null,
          ),
          title: Text(m.nome.isNotEmpty ? m.nome : "Sem Nome",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: m.ativa ? Colors.black : Colors.grey)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("${aluno['serie'] ?? '-'} | ${aluno['periodo'] ?? '-'}", style: const TextStyle(color: Cores.textoSuave)),
              const SizedBox(height: 4),
              Text(valor, style: const TextStyle(color: _azul, fontSize: 14, fontWeight: FontWeight.bold)),
              if (!m.ativa && m.observacaoStatus != null)
                Text(m.observacaoStatus!, style: const TextStyle(color: Cores.textoSuave, fontSize: 12, fontStyle: FontStyle.italic)),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!estreito) ...[
                ActionChip(
                  label: Text(m.status, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  backgroundColor: m.ativa ? Cores.sucesso : Colors.grey,
                  onPressed: () => _alternarStatus(context, id, m.nome, m.status),
                  avatar: Icon(m.ativa ? Icons.check : Icons.archive, color: Colors.white, size: 14),
                ),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.visibility_outlined, color: _azul), tooltip: "Ver Detalhes", onPressed: verDetalhes),
                IconButton(icon: const Icon(Icons.edit_outlined, color: Cores.laranjaBotao), tooltip: "Editar", onPressed: editar),
              ],
              PopupMenuButton<String>(
                tooltip: "Mais ações",
                onSelected: (acao) {
                  if (acao == 'ver') verDetalhes();
                  if (acao == 'editar') editar();
                  if (acao == 'status') _alternarStatus(context, id, m.nome, m.status);
                  if (acao == 'concluir') _confirmarConclusao(context, [m]);
                  if (acao == 'excluir') _confirmarExclusao(context, id, m.nome.isNotEmpty ? m.nome : "Aluno");
                },
                itemBuilder: (_) => [
                  if (estreito) const PopupMenuItem(value: 'ver', child: Text("Ver Detalhes")),
                  if (estreito) const PopupMenuItem(value: 'editar', child: Text("Editar")),
                  PopupMenuItem(value: 'status', child: Text(m.ativa ? "Arquivar" : "Reativar")),
                  if (m.ativa) const PopupMenuItem(value: 'concluir', child: Text("Concluir ano letivo")),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: 'excluir', child: Text("Excluir", style: TextStyle(color: Cores.perigo))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotal(int quantidade, double total) {
    final moeda = NumberFormat.simpleCurrency(locale: "pt_BR");
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(color: _azul, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Icon(Icons.attach_money, color: Colors.white, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("Total de Mensalidades", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
              Text("$quantidade aluno${quantidade != 1 ? 's' : ''}", style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
            ]),
          ),
          ValorSigiloso(moeda.format(total), corIcone: Colors.white, estilo: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
