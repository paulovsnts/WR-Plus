import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/opcoes_escolares.dart';
import 'cadastro.dart';
import 'detalhes_matricula.dart';

const _azul = Color(0xFF1E40AF);

class ListaMatriculasScreen extends StatefulWidget {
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
              await FirebaseFirestore.instance.collection('alunos').doc(docId).update({'status': novoStatus});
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

  // --- BUSCA E FILTROS ---

  void _limparFiltros() {
    setState(() {
      _seriesFiltro.clear();
      _escolasFiltro.clear();
      _turnosFiltro.clear();
      _filtrosAtivos = false;
    });
  }

  // Padroniza o nome da escola para agrupar variações de maiúsculas e espaços
  String _normalizarEscola(String nome) {
    return nome
        .trim()
        .split(RegExp(r'\s+'))
        .map((p) => p.isEmpty ? "" : p[0].toUpperCase() + p.substring(1).toLowerCase())
        .join(" ");
  }

  Map _dadosAluno(QueryDocumentSnapshot doc) => (doc.data() as Map<String, dynamic>)['aluno'] ?? {};

  List<QueryDocumentSnapshot> _filtrar(List<QueryDocumentSnapshot> todos) {
    final ordenados = todos.toList()
      ..sort((a, b) => (_dadosAluno(a)['nome'] ?? "").toString().toLowerCase()
          .compareTo((_dadosAluno(b)['nome'] ?? "").toString().toLowerCase()));

    return ordenados.where((doc) {
      var aluno = _dadosAluno(doc);
      if (_busca.isNotEmpty && !(aluno['nome'] ?? "").toString().toLowerCase().contains(_busca)) return false;
      if (_seriesFiltro.isNotEmpty && !_seriesFiltro.contains(aluno['serie'])) return false;
      if (_escolasFiltro.isNotEmpty) {
        final escola = aluno['escola']?.toString() ?? "";
        if (escola.isEmpty || !_escolasFiltro.contains(_normalizarEscola(escola))) return false;
      }
      if (_turnosFiltro.isNotEmpty && !_turnosFiltro.contains(aluno['periodo'])) return false;
      return true;
    }).toList();
  }

  double _somarMensalidades(List<QueryDocumentSnapshot> docs) {
    double total = 0;
    for (var doc in docs) {
      var curso = (doc.data() as Map<String, dynamic>)['curso'] ?? {};
      final valor = curso['valor']?.toString() ?? "";
      total += double.tryParse(valor.replaceAll(RegExp(r'[R$\s.]'), "").replaceAll(",", ".")) ?? 0;
    }
    return total;
  }

  void _abrirFiltros(BuildContext context, List<QueryDocumentSnapshot> docs) {
    final series = <String>{};
    final escolas = <String>{};
    final periodos = <String>{};

    for (var doc in docs) {
      var aluno = _dadosAluno(doc);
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
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _filtrosAtivos = _seriesFiltro.isNotEmpty || _escolasFiltro.isNotEmpty || _turnosFiltro.isNotEmpty;
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _azul,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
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
    return DefaultTabController(
      length: 2, // Duas abas
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _azul,
          title: Text("Matrículas WR+", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          bottom: TabBar(
            indicatorColor: Colors.orange,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: [
              Tab(icon: Icon(Icons.check_circle), text: "Alunos Ativos"),
              Tab(icon: Icon(Icons.archive), text: "Arquivados"),
            ],
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => CadastroScreen()));
              },
              icon: Icon(Icons.add, size: 18),
              label: Text("Nova Matrícula"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
            ),
            SizedBox(width: 20),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 15),
                    child: _buildBarraBusca(context),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildLista(context, 'Ativo'),   // Aba 1
                        _buildLista(context, 'Inativo'), // Aba 2
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBarraBusca(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _buscaController,
            onChanged: (valor) => setState(() => _busca = valor.toLowerCase()),
            decoration: InputDecoration(
              hintText: "Pesquisar aluno por nome...",
              prefixIcon: Icon(Icons.search, color: _azul),
              suffixIcon: _busca.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _buscaController.clear();
                        _busca = "";
                      }),
                    )
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _azul)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _azul, width: 2)),
            ),
          ),
        ),
        SizedBox(width: 10),
        // As opções dos filtros vêm de todos os alunos, ativos e arquivados
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('alunos').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return SizedBox(width: 50, height: 50, child: Center(child: CircularProgressIndicator()));
            return Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: _filtrosAtivos ? _azul : Colors.white,
                    border: Border.all(color: _azul),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.filter_list, color: _filtrosAtivos ? Colors.white : _azul),
                    tooltip: "Filtros",
                    onPressed: () => _abrirFiltros(context, snapshot.data!.docs),
                  ),
                ),
                if (_filtrosAtivos)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: EdgeInsets.all(4),
                      constraints: BoxConstraints(minWidth: 20, minHeight: 20),
                      decoration: BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                      child: Center(
                        child: Text("${_seriesFiltro.length + _escolasFiltro.length + _turnosFiltro.length}",
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (_filtrosAtivos) ...[
          SizedBox(width: 10),
          TextButton.icon(
            icon: Icon(Icons.clear, size: 18),
            label: Text("Limpar"),
            onPressed: _limparFiltros,
            style: TextButton.styleFrom(foregroundColor: Colors.red, padding: EdgeInsets.all(12)),
          ),
        ],
      ],
    );
  }

  Widget _buildLista(BuildContext context, String statusFiltro) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('alunos')
          .where('status', isEqualTo: statusFiltro) // Filtra pelo status da aba
          .snapshots(), // Remove o orderBy temporariamente se der erro de índice, mas idealmente .orderBy('data_matricula')
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        var docs = _filtrar(snapshot.data!.docs);

        if (docs.isEmpty) {
          final filtrando = _busca.isNotEmpty || _filtrosAtivos;
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(filtrando ? Icons.search_off : (statusFiltro == 'Ativo' ? Icons.people_outline : Icons.inbox), size: 60, color: Colors.grey[300]),
                SizedBox(height: 10),
                Text(filtrando ? "Nenhum aluno encontrado com os critérios selecionados." : "Nenhum aluno $statusFiltro.",
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                if (_filtrosAtivos) ...[
                  SizedBox(height: 10),
                  TextButton.icon(
                    icon: Icon(Icons.clear_all),
                    label: Text("Limpar filtros"),
                    onPressed: _limparFiltros,
                    style: TextButton.styleFrom(foregroundColor: _azul),
                  ),
                ],
              ],
            ),
          );
        }

        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) => _buildItem(context, docs[index]),
              ),
            ),
            _buildTotal(docs.length, _somarMensalidades(docs)),
          ],
        );
      },
    );
  }

  Widget _buildItem(BuildContext context, QueryDocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    var aluno = data['aluno'] ?? {};
    var curso = data['curso'] ?? {};
    var id = doc.id;
    String status = data['status'] ?? 'Ativo';
    String valor = curso['valor']?.toString() ?? "R\$ 0,00";
    if (!valor.startsWith("R\$")) valor = "R\$ $valor";

    return Card(
      margin: EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: status == 'Ativo' ? Colors.blue[100] : Colors.grey[300],
          backgroundImage: (aluno['foto_url'] != null && aluno['foto_url'] != '') ? NetworkImage(aluno['foto_url']) : null,
          child: (aluno['foto_url'] == null || aluno['foto_url'] == '') ? Text(aluno['nome'] != null ? aluno['nome'][0] : "?") : null,
        ),
        title: Text(aluno['nome'] ?? "Sem Nome", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: status == 'Ativo' ? Colors.black : Colors.grey)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("${aluno['serie'] ?? '-'} | ${aluno['periodo'] ?? '-'}", style: TextStyle(color: Colors.grey[600])),
            SizedBox(height: 4),
            Text(valor, style: TextStyle(color: _azul, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // BOTÃO DE STATUS (CLICÁVEL)
            ActionChip(
              label: Text(status, style: TextStyle(color: Colors.white, fontSize: 12)),
              backgroundColor: status == 'Ativo' ? Colors.green : Colors.grey,
              onPressed: () => _alternarStatus(context, id, aluno['nome'], status),
              avatar: Icon(status == 'Ativo' ? Icons.check : Icons.archive, color: Colors.white, size: 14),
            ),
            SizedBox(width: 15),

            IconButton(
              icon: Icon(Icons.visibility, color: Colors.blue),
              tooltip: "Ver Detalhes",
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => DetalhesMatriculaScreen(dados: data, docId: id))),
            ),
            IconButton(
              icon: Icon(Icons.edit, color: Colors.orange),
              tooltip: "Editar",
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => CadastroScreen(docId: id, dadosEdicao: data))),
            ),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              tooltip: "Excluir",
              onPressed: () => _confirmarExclusao(context, id, aluno['nome'] ?? "Aluno"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotal(int quantidade, double total) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 10),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _azul,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Icon(Icons.attach_money, color: Colors.white, size: 28),
            SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("Total de Mensalidades", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
              Text("$quantidade aluno${quantidade != 1 ? 's' : ''}", style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
            ]),
          ]),
          Text("R\$ ${total.toStringAsFixed(2).replaceAll('.', ',')}", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
