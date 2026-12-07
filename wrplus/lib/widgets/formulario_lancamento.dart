import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../services/financeiro.dart';
import '../theme/tema.dart';

const _novaCategoria = "+ Nova categoria";

String dinheiro(int centavos) => NumberFormat.simpleCurrency(locale: "pt_BR").format(centavos / 100);

int lerCentavos(String texto) => int.tryParse(texto.replaceAll(RegExp('[^0-9]'), '')) ?? 0;

// Converte dd/MM/yyyy, recusando datas como 31/02, que o Dart levaria para março
DateTime? lerData(String texto) {
  final partes = texto.split('/');
  if (partes.length != 3 || texto.length != 10) return null;
  final data = DateTime.tryParse("${partes[2]}-${partes[1]}-${partes[0]}");
  return data != null && DateFormat("dd/MM/yyyy").format(data) == texto ? data : null;
}

// Digita-se só números; os dois últimos são os centavos
class FormatadorMoeda extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue antigo, TextEditingValue novo) {
    final digitos = novo.text.replaceAll(RegExp('[^0-9]'), '');
    if (digitos.isEmpty) return const TextEditingValue();
    final texto = dinheiro(int.parse(digitos.substring(0, digitos.length > 11 ? 11 : digitos.length)));
    return TextEditingValue(text: texto, selection: TextSelection.collapsed(offset: texto.length));
  }
}

class FormularioLancamento extends StatefulWidget {
  const FormularioLancamento({super.key, this.lancamento, this.categoriasUsadas = const {}});

  final Lancamento? lancamento; // null = novo
  // Categorias já lançadas, por tipo
  final Map<String, Set<String>> categoriasUsadas;

  @override
  State<FormularioLancamento> createState() => _FormularioLancamentoState();
}

class _FormularioLancamentoState extends State<FormularioLancamento> {
  late String _origem = widget.lancamento?.origem ?? origens.first;
  late String _tipo = widget.lancamento?.tipo ?? despesa;
  late String? _categoria = widget.lancamento?.categoria;
  late final _data = TextEditingController(text: DateFormat("dd/MM/yyyy").format(widget.lancamento?.data ?? DateTime.now()));
  late final _descricao = TextEditingController(text: widget.lancamento?.descricao ?? "");
  late final _valor = TextEditingController(text: widget.lancamento == null ? "" : dinheiro(widget.lancamento!.centavos));
  final _outraCategoria = TextEditingController();
  final _mascaraData = MaskTextInputFormatter(mask: '##/##/####', filter: {"#": RegExp(r'[0-9]')});
  String? _erroData, _erroValor, _erroCategoria;
  bool _salvando = false;

  @override
  void dispose() {
    _data.dispose();
    _descricao.dispose();
    _valor.dispose();
    _outraCategoria.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final data = lerData(_data.text);
    final centavos = lerCentavos(_valor.text);
    final categoria = _categoria == _novaCategoria ? _outraCategoria.text.trim() : _categoria;

    setState(() {
      _erroData = data == null ? "Data inválida" : null;
      _erroValor = centavos <= 0 ? "Informe o valor" : null;
      _erroCategoria = categoria == null || categoria.isEmpty ? "Escolha a categoria" : null;
    });
    if (_erroData != null || _erroValor != null || _erroCategoria != null) return;

    final avisos = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    setState(() => _salvando = true);
    try {
      await salvarLancamento(Lancamento(
        id: widget.lancamento?.id,
        data: data!,
        origem: _origem,
        tipo: _tipo,
        categoria: categoria!,
        descricao: _descricao.text.trim(),
        centavos: centavos,
      ));
      navegador.pop(data);
    } catch (e) {
      avisos.showSnackBar(SnackBar(content: Text("Erro ao salvar: $e"), backgroundColor: Cores.perigo));
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categorias = {...categoriasPadrao[_tipo]!, ...?widget.categoriasUsadas[_tipo], if (_categoria != null && _categoria != _novaCategoria) _categoria!};

    Widget lista(String rotulo, List<String> itens, String? valor, ValueChanged<String?> aoMudar, {String? erro}) => DropdownButtonFormField<String>(
          key: ValueKey("$rotulo|$_tipo"),
          initialValue: valor,
          isExpanded: true,
          menuMaxHeight: 300,
          decoration: InputDecoration(labelText: rotulo, errorText: erro),
          items: [for (final i in itens) DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis))],
          onChanged: aoMudar,
        );

    return AlertDialog(
      title: Text(widget.lancamento == null ? "Novo lançamento" : "Editar lançamento"),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: receita, label: Text(receita), icon: Icon(Icons.arrow_upward)),
                  ButtonSegment(value: despesa, label: Text(despesa), icon: Icon(Icons.arrow_downward)),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() {
                  _tipo = s.first;
                  _categoria = null;
                }),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _data,
                inputFormatters: [_mascaraData],
                decoration: InputDecoration(labelText: "Data", errorText: _erroData),
              ),
              const SizedBox(height: 14),
              lista("Origem", origens, _origem, (v) => setState(() => _origem = v!)),
              const SizedBox(height: 14),
              lista("Categoria", [...categorias, _novaCategoria], _categoria, (v) => setState(() => _categoria = v), erro: _erroCategoria),
              if (_categoria == _novaCategoria) ...[
                const SizedBox(height: 14),
                TextField(controller: _outraCategoria, decoration: const InputDecoration(labelText: "Nome da nova categoria")),
              ],
              const SizedBox(height: 14),
              TextField(controller: _descricao, decoration: const InputDecoration(labelText: "Descrição")),
              const SizedBox(height: 14),
              TextField(
                controller: _valor,
                keyboardType: TextInputType.number,
                inputFormatters: [FormatadorMoeda()],
                decoration: InputDecoration(labelText: "Valor", errorText: _erroValor),
                onSubmitted: (_) => _salvar(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
        FilledButton(onPressed: _salvando ? null : _salvar, child: const Text("Salvar")),
      ],
    );
  }
}
