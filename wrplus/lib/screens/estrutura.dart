import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';
import '../widgets/marca.dart';
import '../widgets/valor_sigiloso.dart';
import 'configuracoes.dart';
import 'financeiro.dart';
import 'inicio.dart';
import 'lista_matriculas.dart';

enum Secao {
  inicio("Início", Icons.home_outlined),
  matriculas("Matrículas", Icons.school_outlined),
  financeiro("Financeiro", Icons.account_balance_wallet_outlined),
  configuracoes("Configurações", Icons.settings_outlined);

  const Secao(this.titulo, this.icone);
  final String titulo;
  final IconData icone;
}

// Menu lateral fixo com o conteúdo ao lado
class Estrutura extends StatefulWidget {
  const Estrutura({super.key, required this.email, required this.aoSair, this.secaoInicial = Secao.inicio});

  final String email;
  final VoidCallback aoSair;
  final Secao secaoInicial;

  @override
  State<Estrutura> createState() => _EstruturaState();
}

class _EstruturaState extends State<Estrutura> {
  late Secao _secao = widget.secaoInicial;
  var _navegador = GlobalKey<NavigatorState>();
  bool? _recolhidoPeloUsuario;
  int? _anoMatriculas;

  @override
  void initState() {
    super.initState();
    exibirFaturamento.value = false;
  }

  Future<void> _abrir(Secao secao, {int? ano}) async {
    if (!await confirmarSaida(context)) return;
    setState(() {
      _anoMatriculas = ano;
      _secao = secao;
      _navegador = GlobalKey<NavigatorState>();
    });
  }

  Future<void> _sair() async {
    if (await confirmarSaida(context)) widget.aoSair();
  }

  Widget _pagina() => switch (_secao) {
        Secao.inicio => TelaInicio(abrirMatriculas: (ano) => _abrir(Secao.matriculas, ano: ano)),
        Secao.matriculas => ListaMatriculasScreen(anoInicial: _anoMatriculas),
        Secao.financeiro => const TelaFinanceiro(),
        Secao.configuracoes => ConfiguracoesScreen(),
      };

  @override
  Widget build(BuildContext context) {
    nomeSecaoAtual = _secao.titulo;
    final largura = MediaQuery.sizeOf(context).width;
    final celular = largura < 700;
    final recolhido = !celular && (_recolhidoPeloUsuario ?? largura < 1100);

    final conteudo = NavigatorPopHandler(
      onPopWithResult: (_) => _navegador.currentState?.maybePop(),
      child: Navigator(
        key: _navegador,
        onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _pagina()),
      ),
    );

    if (celular) {
      return Scaffold(
        appBar: AppBar(title: Row(children: [const MarcaAtomo(tamanho: 32), const SizedBox(width: 10), Text(_secao.titulo)])),
        drawer: Drawer(
          backgroundColor: Cores.azul,
          child: Builder(builder: (ctx) => _menu(false, aoEscolher: () => Navigator.pop(ctx))),
        ),
        body: conteudo,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: recolhido ? 72 : 240,
            color: Cores.azul,
            child: _menu(recolhido, aoAlternar: () => setState(() => _recolhidoPeloUsuario = !recolhido)),
          ),
          Expanded(child: conteudo),
        ],
      ),
    );
  }

  Widget _menu(bool recolhido, {VoidCallback? aoEscolher, VoidCallback? aoAlternar}) {
    Widget item(IconData icone, String titulo, VoidCallback aoTocar, {bool selecionado = false}) {
      final cor = selecionado ? Colors.white : Colors.white70;
      final botao = Material(
        color: selecionado ? Colors.white.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: aoTocar,
          child: SizedBox(
            height: 46,
            child: Row(
              children: [
                Container(width: 4, height: 22, color: selecionado ? Cores.laranja : Colors.transparent),
                const SizedBox(width: 10),
                Icon(icone, color: cor, size: 22),
                if (!recolhido)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(titulo, maxLines: 1, overflow: TextOverflow.clip, softWrap: false, style: TextStyle(color: cor, fontWeight: selecionado ? FontWeight.bold : null)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: recolhido ? Tooltip(message: titulo, child: botao) : botao,
      );
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                MarcaAtomo(tamanho: recolhido ? 44 : 64),
                if (!recolhido) ...[
                  const SizedBox(height: 10),
                  const Text("WR+ Gestão", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final secao in Secao.values)
                  item(secao.icone, secao.titulo, () {
                    aoEscolher?.call();
                    _abrir(secao);
                  }, selecionado: secao == _secao),
              ],
            ),
          ),
          if (!recolhido)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Text(widget.email, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ),
          if (aoAlternar != null)
            item(recolhido ? Icons.keyboard_double_arrow_right : Icons.keyboard_double_arrow_left, recolhido ? "Expandir menu" : "Recolher menu", aoAlternar),
          item(Icons.logout, "Sair", _sair),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
