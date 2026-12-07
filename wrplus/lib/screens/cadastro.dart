import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:convert';
import '../services/cloudinary.dart';
import 'package:file_picker/file_picker.dart';
import '../models/opcoes_escolares.dart';
import '../models/escolas.dart';
import '../services/escolas.dart';
import '../services/matriculas.dart';
import '../widgets/selecionar_aluno.dart';
import '../theme/tema.dart';
import '../widgets/cabecalho.dart';

class CadastroScreen extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? dadosEdicao;
  final int? anoLetivo; // usado só em matrículas novas

  CadastroScreen({this.docId, this.dadosEdicao, this.anoLetivo});

  @override
  _CadastroScreenState createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  // --- CONTROLADORES ---
  // Aluno
  final _nomeController = TextEditingController();
  final _dataNascController = TextEditingController();
  final _idadeController = TextEditingController();
  final _escolaController = TextEditingController();
  
  // Filiação (NOVO)
  final _nomeMaeController = TextEditingController();
  final _profMaeController = TextEditingController();
  final _telMaeController = TextEditingController();
  final _nomePaiController = TextEditingController();
  final _profPaiController = TextEditingController();
  final _telPaiController = TextEditingController();

  // Responsável
  final _nomeRespController = TextEditingController();
  final _cpfRespController = TextEditingController();
  final _rgRespController = TextEditingController();

  // Endereço e Curso
  final _cepController = TextEditingController();
  final _logradouroController = TextEditingController();
  final _bairroController = TextEditingController();
  final _cidadeController = TextEditingController();
  final _ufController = TextEditingController();
  final _horarioController = TextEditingController();
  final _duracaoController = TextEditingController();
  final _valorController = TextEditingController();
  final _obsController = TextEditingController();

  // --- ESTADO ---
  String? _fotoUrl;
  bool _isLoading = false;
  String _sexoSelecionado = 'Masculino';
  String _periodoSelecionado = 'Manhã';
  String? _serieSelecionada;
  String? _diaVencimento;
  String? _erroNome;
  String? _erroResponsavel;
  Matricula? _origem; // matrícula anterior, quando é rematrícula
  late final _escolasAdicionadas = observarEscolasAdicionadas();
  List<String> _adicionadas = const [];
  Map<String, dynamic>? _contrato;
  bool _enviandoContrato = false;

  int get _ano => widget.dadosEdicao != null ? anoLetivoDe(widget.dadosEdicao!) : (widget.anoLetivo ?? anoLetivoPadrao());

  final List<String> _seriesEscolares = seriesEscolares;

  Map<String, bool> _diasReforco = {
    'Segunda': false, 'Terça': false, 'Quarta': false, 'Quinta': false, 'Sexta': false,
  };

  // --- MÁSCARAS ---
  var maskData = MaskTextInputFormatter(mask: '##/##/####', filter: { "#": RegExp(r'[0-9]') });
  var maskCPF = MaskTextInputFormatter(mask: '###.###.###-##', filter: { "#": RegExp(r'[0-9]') });
  var maskRG = MaskTextInputFormatter(mask: '##.###.###-#', filter: { "#": RegExp(r'[0-9]') });
  var maskCEP = MaskTextInputFormatter(mask: '#####-###', filter: { "#": RegExp(r'[0-9]') });
  var maskHora = MaskTextInputFormatter(mask: '##:##', filter: { "#": RegExp(r'[0-9]') });
  var maskTel = MaskTextInputFormatter(mask: '(##) #####-####', filter: { "#": RegExp(r'[0-9]') }); // Novo

  final CloudinaryService _cloudinary = CloudinaryService();

  @override
  void initState() {
    super.initState();
    formularioAlterado = false;
    if (widget.dadosEdicao != null) {
      _carregarDadosParaEdicao();
    }
    // Digitar em qualquer campo marca o formulário como alterado
    for (final c in _controladores) {
      var anterior = c.text;
      c.addListener(() {
        if (c.text != anterior) formularioAlterado = true;
        anterior = c.text;
      });
    }
  }

  List<TextEditingController> get _controladores => [
        _nomeController, _dataNascController, _idadeController, _escolaController,
        _nomeMaeController, _profMaeController, _telMaeController, _nomePaiController, _profPaiController, _telPaiController,
        _nomeRespController, _cpfRespController, _rgRespController,
        _cepController, _logradouroController, _bairroController, _cidadeController, _ufController,
        _horarioController, _duracaoController, _valorController, _obsController,
      ];

  @override
  void dispose() {
    formularioAlterado = false;
    for (final c in _controladores) {
      c.dispose();
    }
    super.dispose();
  }

  void _alterar(VoidCallback mudanca) {
    formularioAlterado = true;
    setState(mudanca);
  }

  void _carregarDadosParaEdicao() {
    _contrato = widget.dadosEdicao!['contrato_assinado'] == null ? null : Map<String, dynamic>.from(widget.dadosEdicao!['contrato_assinado']);
    _preencher(widget.dadosEdicao!);
  }

  Future<void> _carregarAlunoAnterior() async {
    final escolhido = await showDialog<Matricula>(context: context, builder: (_) => SelecionarAluno(ano: _ano));
    if (escolhido == null || !mounted) return;
    if (!await confirmarSaida(context)) return;

    setState(() {
      _origem = escolhido;
      _erroNome = null;
      _erroResponsavel = null;
      _preencher(escolhido.dados);
      _serieSelecionada = proximaSerie(escolhido.aluno['serie']);
    });
    _calcularIdade(_dataNascController.text);
    formularioAlterado = true;
  }

  Future<void> _anexarContrato() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true);
    if (result == null) return;

    setState(() => _enviandoContrato = true);
    final arquivo = result.files.first;
    final url = await _cloudinary.uploadFile(arquivo.bytes!, arquivo.name, resourceType: 'raw');
    if (!mounted) return;

    setState(() {
      _enviandoContrato = false;
      if (url != null) _contrato = {'url': url, 'nome': arquivo.name, 'data': DateTime.now().toIso8601String()};
    });
    if (url != null) {
      formularioAlterado = true;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro ao enviar PDF."), backgroundColor: Colors.red));
    }
  }

  void _preencher(Map<String, dynamic> d) {
    var aluno = d['aluno'] ?? {};
    var filiacao = d['filiacao'] ?? {}; // Novo
    var resp = d['responsavel'] ?? {};
    var end = d['endereco'] ?? {};
    var curso = d['curso'] ?? {};

    _nomeController.text = aluno['nome'] ?? '';
    _dataNascController.text = aluno['nascimento'] ?? '';
    _idadeController.text = aluno['idade'] ?? '';
    _sexoSelecionado = aluno['sexo'] ?? 'Masculino';
    _escolaController.text = nomeOficialEscola(aluno['escola'] ?? '');
    _serieSelecionada = _seriesEscolares.contains(aluno['serie']) ? aluno['serie'] : null;
    _periodoSelecionado = aluno['periodo'] ?? 'Manhã';
    _fotoUrl = aluno['foto_url'];

    // Filiação
    _nomeMaeController.text = filiacao['mae_nome'] ?? '';
    _profMaeController.text = filiacao['mae_prof'] ?? '';
    _telMaeController.text = filiacao['mae_tel'] ?? '';
    _nomePaiController.text = filiacao['pai_nome'] ?? '';
    _profPaiController.text = filiacao['pai_prof'] ?? '';
    _telPaiController.text = filiacao['pai_tel'] ?? '';

    _nomeRespController.text = resp['nome'] ?? '';
    _cpfRespController.text = resp['cpf'] ?? '';
    _rgRespController.text = resp['rg'] ?? '';

    _cepController.text = end['cep'] ?? '';
    _logradouroController.text = end['logradouro'] ?? '';
    _bairroController.text = end['bairro'] ?? '';
    _cidadeController.text = end['cidade'] ?? '';
    _ufController.text = end['uf'] ?? '';

    _diasReforco.updateAll((dia, marcado) => false);
    if (curso['dias'] != null) {
      for (var dia in curso['dias']) {
        if (_diasReforco.containsKey(dia)) _diasReforco[dia] = true;
      }
    }
    _horarioController.text = curso['horario'] ?? '';
    _duracaoController.text = curso['duracao'] ?? '';
    _valorController.text = curso['valor'] ?? '';
    _diaVencimento = curso['dia_vencimento']?.toString();
    _obsController.text = d['observacoes'] ?? '';
  }

  // ... (Manter _buscarCep e _calcularIdade e _fazerUploadFoto iguais) ...
  Future<void> _buscarCep(String cep) async {
    String cepLimpo = cep.replaceAll(RegExp(r'[^0-9]'), '');
    if (cepLimpo.length != 8) return;
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('https://viacep.com.br/ws/$cepLimpo/json/'));
      if (response.statusCode == 200) {
        var dados = json.decode(response.body);
        if (dados['erro'] != true) {
          setState(() {
            _logradouroController.text = dados['logradouro'];
            _bairroController.text = dados['bairro'];
            _cidadeController.text = dados['localidade'];
            _ufController.text = dados['uf'];
          });
        }
      }
    } catch (e) {
      print(e);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _calcularIdade(String data) {
    if (data.length != 10) return;
    try {
      List<String> partes = data.split('/');
      DateTime nascimento = DateTime(int.parse(partes[2]), int.parse(partes[1]), int.parse(partes[0]));
      DateTime hoje = DateTime.now();
      int idade = hoje.year - nascimento.year;
      if (hoje.month < nascimento.month || (hoje.month == nascimento.month && hoje.day < nascimento.day)) idade--;
      _idadeController.text = "$idade anos";
    } catch (e) {}
  }

  Future<void> _fazerUploadFoto() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() => _isLoading = true);
      
      Uint8List bytes = await image.readAsBytes();

      String? url = await _cloudinary.uploadFile(
        bytes, 
        image.name, 
        resourceType: 'image' 
      );

      if (url != null) formularioAlterado = true;
      setState(() {
        _fotoUrl = url;
        _isLoading = false;
      });
    }
  }

  Future<void> _salvarMatricula() async {
    setState(() {
      _erroNome = _nomeController.text.trim().isEmpty ? "Informe o nome do aluno" : null;
      _erroResponsavel = _nomeRespController.text.trim().isEmpty ? "Informe o nome do responsável" : null;
    });
    if (_erroNome != null || _erroResponsavel != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Preencha Nome e Responsável!"), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    try {
      List<String> diasEscolhidos = _diasReforco.entries.where((e) => e.value).map((e) => e.key).toList();

      Map<String, dynamic> dadosCompletos = {
        'status': widget.dadosEdicao?['status'] ?? 'Ativo', // Mantém o status atual
        'data_atualizacao': DateTime.now().toIso8601String(),
        'aluno': {
          'nome': _nomeController.text,
          'nascimento': _dataNascController.text,
          'idade': _idadeController.text,
          'sexo': _sexoSelecionado,
          'escola': nomeOficialEscola(_escolaController.text, _adicionadas),
          'serie': _serieSelecionada,
          'periodo': _periodoSelecionado,
          'foto_url': _fotoUrl ?? '',
        },
        'filiacao': { // NOVO BLOCO
          'mae_nome': _nomeMaeController.text,
          'mae_prof': _profMaeController.text,
          'mae_tel': _telMaeController.text,
          'pai_nome': _nomePaiController.text,
          'pai_prof': _profPaiController.text,
          'pai_tel': _telPaiController.text,
        },
        'responsavel': {
          'nome': _nomeRespController.text,
          'cpf': _cpfRespController.text,
          'rg': _rgRespController.text,
        },
        'endereco': {
          'cep': _cepController.text,
          'logradouro': _logradouroController.text,
          'bairro': _bairroController.text,
          'cidade': _cidadeController.text,
          'uf': _ufController.text,
        },
        'curso': {
          'dias': diasEscolhidos,
          'horario': _horarioController.text,
          'duracao': _duracaoController.text,
          'valor': _valorController.text,
          if (_diaVencimento != null) 'dia_vencimento': int.parse(_diaVencimento!),
        },
        'observacoes': _obsController.text,
        'ano_letivo': _ano,
        if (_contrato != null) 'contrato_assinado': _contrato,
        if (_origem != null) 'aluno_id': _origem!.alunoId,
        if (_origem != null) 'matricula_anterior_id': _origem!.id,
      };

      if (widget.docId == null) {
        dadosCompletos['data_matricula'] = DateTime.now().toIso8601String();
        await FirebaseFirestore.instance.collection('alunos').add(dadosCompletos);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Matrícula Criada! Voltando..."), backgroundColor: Colors.green));
      } else {
        await FirebaseFirestore.instance.collection('alunos').doc(widget.docId).update(dadosCompletos);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Matrícula Atualizada! Voltando..."), backgroundColor: Colors.blue));
      }

      formularioAlterado = false;
      await Future.delayed(Duration(seconds: 1));
      if (mounted) Navigator.pop(context);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final novo = widget.docId == null;
    final tituloTela = novo ? "Nova Matrícula $_ano" : "Editar Matrícula $_ano";
    final nomeAluno = widget.dadosEdicao?['aluno']?['nome']?.toString();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (saiu, _) async {
        if (saiu) return;
        final navegador = Navigator.of(context);
        if (await confirmarSaida(context)) navegador.pop();
      },
      child: Scaffold(
        // Botões sempre visíveis no rodapé
        bottomNavigationBar: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Cores.borda))),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(onPressed: () => Navigator.maybePop(context), child: const Text("Cancelar")),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _isLoading || _enviandoContrato ? null : _salvarMatricula,
                icon: const Icon(Icons.save),
                label: Text(novo ? "Salvar Matrícula" : "Atualizar Dados"),
              ),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Cabecalho(titulo: tituloTela, trilha: [
                    nomeSecaoAtual,
                    if (nomeAluno != null && nomeAluno.isNotEmpty) nomeAluno,
                  ]),
                  const SizedBox(height: 8),
                  const Text("* campos obrigatórios", style: TextStyle(color: Cores.textoSuave, fontSize: 12)),
                  const SizedBox(height: 16),

                  if (novo && _ano > primeiroAnoLetivo) ...[
                    _buildSectionCard("Rematrícula", Icons.autorenew, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_origem == null
                          ? "Aluno de ${_ano - 1}? Carregue os dados e ajuste o que mudou antes de salvar."
                          : "Dados de ${_origem!.nome} copiados de ${_ano - 1}. Série anterior: ${_origem!.aluno['serie'] ?? '-'}. Confira a série e o valor."),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _carregarAlunoAnterior,
                        icon: const Icon(Icons.person_search),
                        label: Text("Carregar aluno de ${_ano - 1}"),
                      ),
                    ])),
                    const SizedBox(height: 20),
                  ],

                  // CARD 1: DADOS ALUNO
                  _buildSectionCard("Dados do Aluno", Icons.person_outline, Column(children: [
                    _linha([
                      (2, _buildInput("Nome Completo *", _nomeController, erro: _erroNome, onChanged: (_) {
                        if (_erroNome != null) setState(() => _erroNome = null);
                      })),
                      (1, _buildInput("Data de Nascimento", _dataNascController, mask: maskData, suffix: Icons.calendar_today, onChanged: _calcularIdade)),
                    ]),
                    const SizedBox(height: 20),
                    _linha([
                      (1, _buildInput("Idade", _idadeController, readOnly: true)),
                      (1, _buildDropdown("Sexo", ["Masculino", "Feminino"], _sexoSelecionado, (v) => _alterar(() => _sexoSelecionado = v!))),
                      (2, _buildEscola()),
                    ]),
                    const SizedBox(height: 20),
                    _linha([
                      (1, _buildDropdown("Série", _seriesEscolares, _serieSelecionada, (v) => _alterar(() => _serieSelecionada = v))),
                      (1, _buildDropdown("Período", turnos, _periodoSelecionado, (v) => _alterar(() => _periodoSelecionado = v!))),
                    ]),
                    const SizedBox(height: 20),
                    Row(children: [
                      const Text("Foto 3x4: ", style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      CircleAvatar(radius: 30, backgroundImage: _fotoUrl != null && _fotoUrl!.isNotEmpty ? NetworkImage(_fotoUrl!) : null, backgroundColor: Colors.grey[200]),
                      const SizedBox(width: 10),
                      OutlinedButton(onPressed: _fazerUploadFoto, child: const Text("Alterar Foto")),
                    ])
                  ])),

                  const SizedBox(height: 20),

                  // CARD 2: FILIAÇÃO
                  _buildSectionCard("Filiação (Pais)", Icons.family_restroom, Column(children: [
                    const Text("Dados da Mãe", style: TextStyle(fontWeight: FontWeight.bold, color: Cores.azul)),
                    const SizedBox(height: 10),
                    _linha([
                      (2, _buildInput("Nome da Mãe", _nomeMaeController)),
                      (1, _buildInput("Profissão", _profMaeController)),
                      (1, _buildInput("Telefone/Celular", _telMaeController, mask: maskTel, suffix: Icons.phone)),
                    ]),
                    const Divider(height: 30),
                    const Text("Dados do Pai", style: TextStyle(fontWeight: FontWeight.bold, color: Cores.azul)),
                    const SizedBox(height: 10),
                    _linha([
                      (2, _buildInput("Nome do Pai", _nomePaiController)),
                      (1, _buildInput("Profissão", _profPaiController)),
                      (1, _buildInput("Telefone/Celular", _telPaiController, mask: maskTel, suffix: Icons.phone)),
                    ]),
                  ])),

                  const SizedBox(height: 20),

                  // CARD 3: RESPONSÁVEL
                  _buildSectionCard("Responsável Financeiro", Icons.attach_money, _linha([
                    (2, _buildInput("Nome *", _nomeRespController, erro: _erroResponsavel, onChanged: (_) {
                      if (_erroResponsavel != null) setState(() => _erroResponsavel = null);
                    })),
                    (1, _buildInput("CPF", _cpfRespController, mask: maskCPF)),
                    (1, _buildInput("RG", _rgRespController, mask: maskRG)),
                  ])),

                  const SizedBox(height: 20),
                  _buildSectionCard("Endereço", Icons.location_on, Column(children: [
                    _linha([
                      (1, _buildInput("CEP", _cepController, mask: maskCEP, onChanged: (val) { if (val.length == 9) _buscarCep(val); }, suffix: Icons.search)),
                      (3, _buildInput("Logradouro", _logradouroController)),
                    ]),
                    const SizedBox(height: 20),
                    _linha([
                      (1, _buildInput("Bairro", _bairroController)),
                      (1, _buildInput("Cidade", _cidadeController)),
                      (1, _buildInput("UF", _ufController)),
                    ]),
                  ])),

                  const SizedBox(height: 20),
                  _buildSectionCard("Curso", Icons.book, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(children: _diasReforco.keys.map((dia) => SizedBox(width: 110, child: Row(children: [
                      Checkbox(value: _diasReforco[dia], onChanged: (v) => _alterar(() => _diasReforco[dia] = v!)), Text(dia)
                    ]))).toList()),
                    const SizedBox(height: 10),
                    _linha([
                      (1, _buildInput("Horário", _horarioController, mask: maskHora, suffix: Icons.access_time)),
                      (1, _buildInput("Duração", _duracaoController)),
                      (1, _buildInput("Valor Mensal", _valorController, customFormatter: CurrencyInputFormatter())),
                      (1, _buildDropdown("Dia do vencimento", [for (var d = 1; d <= 31; d++) "$d"], _diaVencimento, (v) => _alterar(() => _diaVencimento = v))),
                    ]),
                  ])),

                  const SizedBox(height: 20),
                  _buildSectionCard("Contrato $_ano (PDF)", Icons.picture_as_pdf, Row(children: [
                    Expanded(child: Text(_contrato == null ? "Pendente de envio" : "Anexado: ${_contrato!['nome']}")),
                    const SizedBox(width: 12),
                    _enviandoContrato
                        ? const CircularProgressIndicator()
                        : OutlinedButton.icon(
                            onPressed: _anexarContrato,
                            icon: const Icon(Icons.upload_file),
                            label: Text(_contrato == null ? "Anexar PDF" : "Substituir"),
                          ),
                  ])),

                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: TextField(controller: _obsController, maxLines: 3, decoration: const InputDecoration(labelText: "Observações")),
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

  Widget _buildEscola() {
    return StreamBuilder<List<String>>(
      stream: _escolasAdicionadas,
      builder: (context, snapshot) {
        _adicionadas = snapshot.data ?? const [];
        final opcoes = escolasDisponiveis(_adicionadas);
        final atual = nomeOficialEscola(_escolaController.text, _adicionadas);
        // Um nome antigo fora da lista continua visível, para não ser perdido
        if (atual.isNotEmpty && !opcoes.contains(atual)) opcoes.add(atual);

        return _buildDropdown("Escola onde estuda", ["", ...opcoes], atual, (v) => setState(() => _escolaController.text = v ?? ""));
      },
    );
  }

  // Campos lado a lado em telas largas, empilhados no celular
  Widget _linha(List<(int, Widget)> campos) {
    return LayoutBuilder(builder: (context, limites) {
      if (limites.maxWidth < 600) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < campos.length; i++) ...[if (i > 0) const SizedBox(height: 16), campos[i].$2],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < campos.length; i++) ...[
            if (i > 0) const SizedBox(width: 20),
            Expanded(flex: campos[i].$1, child: campos[i].$2),
          ],
        ],
      );
    });
  }

  // WIDGETS AUXILIARES E FORMATTER IGUAIS AO ANTERIOR
  Widget _buildSectionCard(String title, IconData icon, Widget child) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(icon, color: Cores.laranjaBotao), const SizedBox(width: 10), Expanded(child: Text(title, style: const TextStyle(color: Cores.azul, fontWeight: FontWeight.bold, fontSize: 18)))]),
          const Divider(height: 24), child
        ]),
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController c, {MaskTextInputFormatter? mask, TextInputFormatter? customFormatter, IconData? suffix, Function(String)? onChanged, bool readOnly = false, String? erro}) {
    List<TextInputFormatter> formatters = [];
    if (mask != null) formatters.add(mask);
    if (customFormatter != null) formatters.add(customFormatter);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey[700])),
      SizedBox(height: 5),
      TextField(
        controller: c, inputFormatters: formatters, onChanged: onChanged, readOnly: readOnly,
        decoration: InputDecoration(suffixIcon: suffix != null ? Icon(suffix) : null, errorText: erro, fillColor: readOnly ? Colors.grey[200] : null, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15)),
      )
    ]);
  }

  Widget _buildDropdown(String label, List<String> items, String? value, Function(String?) onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey[700])),
      SizedBox(height: 5),
      DropdownButtonFormField<String>(
        // A chave recria o campo quando o valor é preenchido por código
        key: ValueKey("$label|$value"),
        value: value, isExpanded: true, menuMaxHeight: 300, items: items.map((e) => DropdownMenuItem(value: e, child: Text(e.isEmpty ? "Não informada" : e, overflow: TextOverflow.ellipsis))).toList(), onChanged: onChanged,
        decoration: InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15))
      )
    ]);
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.selection.baseOffset == 0) return newValue;
    double value = double.parse(newValue.text.replaceAll(RegExp('[^0-9]'), ''));
    final formatter = NumberFormat.simpleCurrency(locale: "pt_BR");
    String newText = formatter.format(value / 100);
    return newValue.copyWith(text: newText, selection: TextSelection.collapsed(offset: newText.length));
  }
}