import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../models/escolas.dart';
import '../services/matriculas.dart';
import '../services/mensalidades.dart';
import '../theme/tema.dart';
import 'esqueleto.dart';
import 'formulario_lancamento.dart';
import 'paginacao.dart';

const _visual = {
  Situacao.emAberto: (Icons.schedule, Cores.azul),
  Situacao.paga: (Icons.check_circle_outline, Cores.sucesso),
  Situacao.atrasada: (Icons.error_outline, Cores.perigo),
  Situacao.cancelada: (Icons.block, Cores.textoSuave),
};

// Situação da mensalidade de cada aluno no mês
class PainelMensalidades extends StatefulWidget {
  const PainelMensalidades({super.key, required this.mes, required this.exibirValores});

  final DateTime mes;
  final bool exibirValores;

  @override
  State<PainelMensalidades> createState() => _PainelMensalidadesState();
}

class _PainelMensalidadesState extends State<PainelMensalidades> {
  late final _matriculas = observarMatriculas();
  late final _registros = observarMensalidades();
  String _busca = "";
  Situacao? _filtro; // null = todas
  int _pagina = 0;
  int _porPagina = opcoesPorPagina.first;

  Future<void> _mudarSituacao(Mensalidade m, Situacao nova) async {
    var alterada = m.com(nova);
    if (nova == Situacao.paga) {
      final pagamento = await showDialog<(DateTime, int)>(context: context, builder: (_) => _DialogoPagamento(mensalidade: m));
      if (pagamento == null) return;
      alterada = m.com(nova, pagoEm: pagamento.$1, centavos: pagamento.$2);
    }
    if (!mounted) return;
    final avisos = ScaffoldMessenger.of(context);
    try {
      await salvarMensalidade(alterada);
    } catch (e) {
      avisos.showSnackBar(SnackBar(content: Text("Erro ao salvar: $e"), backgroundColor: Cores.perigo));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Matricula>>(
      stream: _matriculas,
      builder: (context, matriculas) => StreamBuilder<List<Mensalidade>>(
        stream: _registros,
        builder: (context, registros) {
          if (matriculas.hasError || registros.hasError) return const ErroCarregamento();
          if (!matriculas.hasData || !registros.hasData) {
            return const Column(children: [Esqueleto(altura: 110), SizedBox(height: 16), Esqueleto(altura: 220)]);
          }
          final doMes = mensalidadesDoMes(matriculas.data!, registros.data!, widget.mes);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_totais(doMes), const SizedBox(height: 16), _lista(doMes)],
          );
        },
      ),
    );
  }

  // Cada cartão também filtra a lista
  Widget _totais(List<Mensalidade> doMes) {
    return LayoutBuilder(builder: (context, limites) {
      final colunas = limites.maxWidth >= 800 ? 4 : (limites.maxWidth >= 360 ? 2 : 1);
      final largura = (limites.maxWidth - 12 * (colunas - 1)) / colunas;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final s in [Situacao.paga, Situacao.emAberto, Situacao.atrasada, Situacao.cancelada])
            SizedBox(width: largura, child: _cartaoTotal(s, doMes.where((m) => m.situacao == s).toList())),
        ],
      );
    });
  }

  Widget _cartaoTotal(Situacao s, List<Mensalidade> lista) {
    final (icone, cor) = _visual[s]!;
    final soma = lista.fold(0, (total, m) => total + m.centavos);
    final marcado = _filtro == s;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: marcado ? Cores.azul : Cores.borda, width: marcado ? 2 : 1)),
      child: InkWell(
        onTap: () => setState(() {
          _filtro = marcado ? null : s;
          _pagina = 0;
        }),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icone, color: cor, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(s.rotulo, style: const TextStyle(fontWeight: FontWeight.bold, color: Cores.textoSuave))),
              ]),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(widget.exibirValores ? dinheiro(soma) : "R\$ ••••••", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              Text("${lista.length} ${lista.length == 1 ? 'aluno' : 'alunos'}", style: const TextStyle(color: Cores.textoSuave, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lista(List<Mensalidade> doMes) {
    final busca = chaveEscola(_busca);
    final filtradas = doMes.where((m) => (_filtro == null || m.situacao == _filtro) && chaveEscola(m.nome).contains(busca)).toList();
    final ultima = filtradas.isEmpty ? 0 : (filtradas.length - 1) ~/ _porPagina;
    if (_pagina > ultima) _pagina = ultima;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: const InputDecoration(hintText: "Buscar aluno", prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() {
                _busca = v;
                _pagina = 0;
              }),
            ),
            if (_filtro != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: InputChip(label: Text("Só: ${_filtro!.rotulo}"), onDeleted: () => setState(() => _filtro = null)),
                ),
              ),
            const SizedBox(height: 8),
            if (filtradas.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text("Nenhuma mensalidade para mostrar.", textAlign: TextAlign.center, style: TextStyle(color: Cores.textoSuave)),
              )
            else ...[
              for (final m in filtradas.skip(_pagina * _porPagina).take(_porPagina)) _linha(m),
              const SizedBox(height: 8),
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
            ],
          ],
        ),
      ),
    );
  }

  String _prazo(Mensalidade m) {
    final formato = DateFormat("dd/MM/yyyy");
    if (m.pagoEm != null) return "paga em ${formato.format(m.pagoEm!)}";
    if (m.vencimento == null) return "sem dia de vencimento";
    return "vencimento ${formato.format(m.vencimento!)}";
  }

  Widget _linha(Mensalidade m) {
    final (icone, cor) = _visual[m.situacao]!;
    return Container(
      key: ValueKey(m.id),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Cores.borda))),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(m.nome),
        subtitle: Text("${dinheiro(m.centavos)} · ${_prazo(m)}"),
        trailing: PopupMenuButton<Situacao>(
          tooltip: "Mudar situação",
          onSelected: (s) => _mudarSituacao(m, s),
          itemBuilder: (_) => [
            for (final s in [Situacao.paga, Situacao.atrasada, Situacao.cancelada])
              if (s != m.situacao) PopupMenuItem(value: s, child: Row(children: [Icon(_visual[s]!.$1, color: _visual[s]!.$2, size: 20), const SizedBox(width: 10), Text(s.rotulo)])),
            // Volta à situação calculada pelo vencimento
            if (m.registrada)
              const PopupMenuItem(value: Situacao.emAberto, child: Row(children: [Icon(Icons.undo, size: 20), SizedBox(width: 10), Text("Desfazer marcação")])),
          ],
          child: Container(
            width: 132,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: cor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: cor)),
            child: Row(children: [
              Icon(icone, color: cor, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(m.situacao.rotulo, style: TextStyle(color: cor, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis)),
              Icon(Icons.arrow_drop_down, color: cor, size: 18),
            ]),
          ),
        ),
      ),
    );
  }
}

// Confirma data e valor recebido, que podem diferir (desconto, juros)
class _DialogoPagamento extends StatefulWidget {
  const _DialogoPagamento({required this.mensalidade});

  final Mensalidade mensalidade;

  @override
  State<_DialogoPagamento> createState() => _DialogoPagamentoState();
}

class _DialogoPagamentoState extends State<_DialogoPagamento> {
  late final _data = TextEditingController(text: DateFormat("dd/MM/yyyy").format(DateTime.now()));
  late final _valor = TextEditingController(text: dinheiro(widget.mensalidade.centavos));
  final _mascaraData = MaskTextInputFormatter(mask: '##/##/####', filter: {"#": RegExp(r'[0-9]')});
  String? _erroData, _erroValor;

  @override
  void dispose() {
    _data.dispose();
    _valor.dispose();
    super.dispose();
  }

  void _confirmar() {
    final data = lerData(_data.text);
    final centavos = lerCentavos(_valor.text);
    setState(() {
      _erroData = data == null ? "Data inválida" : null;
      _erroValor = centavos <= 0 ? "Informe o valor" : null;
    });
    if (data != null && centavos > 0) Navigator.pop(context, (data, centavos));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Registrar pagamento"),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.mensalidade.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(controller: _data, inputFormatters: [_mascaraData], decoration: InputDecoration(labelText: "Data do pagamento", errorText: _erroData)),
            const SizedBox(height: 14),
            TextField(
              controller: _valor,
              keyboardType: TextInputType.number,
              inputFormatters: [FormatadorMoeda()],
              decoration: InputDecoration(labelText: "Valor recebido", errorText: _erroValor),
              onSubmitted: (_) => _confirmar(),
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
        FilledButton(autofocus: true, onPressed: _confirmar, child: const Text("Confirmar")),
      ],
    );
  }
}
