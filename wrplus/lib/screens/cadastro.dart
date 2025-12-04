import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:convert';
import 'configuracoes.dart';
import '../services/cloudinary.dart';

class CadastroScreen extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? dadosEdicao;

  CadastroScreen({this.docId, this.dadosEdicao});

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
  final _serieController = TextEditingController();
  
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

  final List<String> _seriesEscolares = [
    "1º Ano Fund.", "2º Ano Fund.", "3º Ano Fund.", "4º Ano Fund.", "5º Ano Fund.",
    "6º Ano Fund.", "7º Ano Fund.", "8º Ano Fund.", "9º Ano Fund.",
    "1º Ano Médio", "2º Ano Médio", "3º Ano Médio"
  ];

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
    if (widget.dadosEdicao != null) {
      _carregarDadosParaEdicao();
    }
  }

  void _carregarDadosParaEdicao() {
    var d = widget.dadosEdicao!;
    var aluno = d['aluno'] ?? {};
    var filiacao = d['filiacao'] ?? {}; // Novo
    var resp = d['responsavel'] ?? {};
    var end = d['endereco'] ?? {};
    var curso = d['curso'] ?? {};

    _nomeController.text = aluno['nome'] ?? '';
    _dataNascController.text = aluno['nascimento'] ?? '';
    _idadeController.text = aluno['idade'] ?? '';
    _sexoSelecionado = aluno['sexo'] ?? 'Masculino';
    _escolaController.text = aluno['escola'] ?? '';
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

    if (curso['dias'] != null) {
      for (var dia in curso['dias']) {
        if (_diasReforco.containsKey(dia)) _diasReforco[dia] = true;
      }
    }
    _horarioController.text = curso['horario'] ?? '';
    _duracaoController.text = curso['duracao'] ?? '';
    _valorController.text = curso['valor'] ?? '';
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

      setState(() {
        _fotoUrl = url;
        _isLoading = false;
      });
    }
  }

  Future<void> _salvarMatricula() async {
    if (_nomeController.text.isEmpty || _nomeRespController.text.isEmpty) {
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
          'escola': _escolaController.text,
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
        },
        'observacoes': _obsController.text,
      };

      if (widget.docId == null) {
        dadosCompletos['data_matricula'] = DateTime.now().toIso8601String();
        await FirebaseFirestore.instance.collection('alunos').add(dadosCompletos);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Matrícula Criada! Voltando..."), backgroundColor: Colors.green));
      } else {
        await FirebaseFirestore.instance.collection('alunos').doc(widget.docId).update(dadosCompletos);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Matrícula Atualizada! Voltando..."), backgroundColor: Colors.blue));
      }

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
    String tituloTela = widget.docId == null ? "Nova Matrícula" : "Editar Matrícula";

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF),
        title: Row(children: [Icon(Icons.science, color: Colors.orange), SizedBox(width: 8), Text("WR+", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]),
        leading: BackButton(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tituloTela, style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                SizedBox(height: 30),

                // CARD 1: DADOS ALUNO
                _buildSectionCard("Dados do Aluno", Icons.person_outline, Column(children: [
                  Row(children: [
                    Expanded(flex: 2, child: _buildInput("Nome Completo", _nomeController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Data de Nascimento", _dataNascController, mask: maskData, suffix: Icons.calendar_today, onChanged: _calcularIdade)),
                  ]),
                  SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: _buildInput("Idade", _idadeController, readOnly: true)),
                    SizedBox(width: 20),
                    Expanded(child: _buildDropdown("Sexo", ["Masculino", "Feminino"], _sexoSelecionado, (v) => setState(() => _sexoSelecionado = v!))),
                    SizedBox(width: 20),
                    Expanded(flex: 2, child: _buildInput("Escola onde estuda", _escolaController)),
                  ]),
                  SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: _buildDropdown("Série", _seriesEscolares, _serieSelecionada, (v) => setState(() => _serieSelecionada = v))),
                    SizedBox(width: 20),
                    Expanded(child: _buildDropdown("Período", ["Manhã", "Tarde", "Noite"], _periodoSelecionado, (v) => setState(() => _periodoSelecionado = v!))),
                  ]),
                  SizedBox(height: 20),
                  Row(children: [
                    Text("Foto 3x4: ", style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(width: 10),
                    CircleAvatar(radius: 30, backgroundImage: _fotoUrl != null ? NetworkImage(_fotoUrl!) : null, backgroundColor: Colors.grey[200]),
                    TextButton(onPressed: _fazerUploadFoto, child: Text("Alterar Foto", style: TextStyle(color: Colors.orange)))
                  ])
                ])),

                SizedBox(height: 20),

                // CARD 2: FILIAÇÃO (NOVO)
                _buildSectionCard("Filiação (Pais)", Icons.family_restroom, Column(children: [
                  Text("Dados da Mãe", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800])),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(flex: 2, child: _buildInput("Nome da Mãe", _nomeMaeController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Profissão", _profMaeController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Telefone/Celular", _telMaeController, mask: maskTel, suffix: Icons.phone)),
                  ]),
                  Divider(height: 30),
                  Text("Dados do Pai", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800])),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(flex: 2, child: _buildInput("Nome do Pai", _nomePaiController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Profissão", _profPaiController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Telefone/Celular", _telPaiController, mask: maskTel, suffix: Icons.phone)),
                  ]),
                ])),

                SizedBox(height: 20),

                // CARD 3: RESPONSÁVEL
                _buildSectionCard("Responsável Financeiro", Icons.attach_money, Row(children: [
                  Expanded(flex: 2, child: _buildInput("Nome", _nomeRespController)),
                  SizedBox(width: 20),
                  Expanded(child: _buildInput("CPF", _cpfRespController, mask: maskCPF)),
                  SizedBox(width: 20),
                  Expanded(child: _buildInput("RG", _rgRespController, mask: maskRG)),
                ])),

                // ... Resto dos Cards (Endereço e Curso) iguais ao anterior ...
                SizedBox(height: 20),
                _buildSectionCard("Endereço", Icons.location_on, Column(children: [
                  Row(children: [
                    Expanded(child: _buildInput("CEP", _cepController, mask: maskCEP, onChanged: (val) { if (val.length == 9) _buscarCep(val); }, suffix: Icons.search)),
                    SizedBox(width: 20),
                    Expanded(flex: 3, child: _buildInput("Logradouro", _logradouroController)),
                  ]),
                  SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: _buildInput("Bairro", _bairroController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Cidade", _cidadeController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("UF", _ufController)),
                  ]),
                ])),

                SizedBox(height: 20),
                _buildSectionCard("Curso", Icons.book, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(children: _diasReforco.keys.map((dia) => SizedBox(width: 100, child: Row(children: [
                    Checkbox(value: _diasReforco[dia], activeColor: Colors.orange, onChanged: (v) => setState(() => _diasReforco[dia] = v!)), Text(dia)
                  ]))).toList()),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _buildInput("Horário", _horarioController, mask: maskHora, suffix: Icons.access_time)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Duração", _duracaoController)),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Valor Mensal", _valorController, customFormatter: CurrencyInputFormatter())),
                  ]),
                ])),

                SizedBox(height: 20),
                Container(
                  padding: EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: TextField(controller: _obsController, maxLines: 3, decoration: InputDecoration(labelText: "Observações", border: OutlineInputBorder())),
                ),

                SizedBox(height: 30),
                Align(alignment: Alignment.centerRight, child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _salvarMatricula,
                  icon: Icon(Icons.save, color: Colors.white),
                  label: Text(widget.docId == null ? "Salvar Matrícula" : "Atualizar Dados", style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20)),
                )),
                SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // WIDGETS AUXILIARES E FORMATTER IGUAIS AO ANTERIOR
  Widget _buildSectionCard(String title, IconData icon, Widget child) {
    return Container(
      padding: EdgeInsets.all(25),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, color: Colors.orange), SizedBox(width: 10), Text(title, style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 18))]),
        Divider(), child
      ]),
    );
  }

  Widget _buildInput(String label, TextEditingController c, {MaskTextInputFormatter? mask, TextInputFormatter? customFormatter, IconData? suffix, Function(String)? onChanged, bool readOnly = false}) {
    List<TextInputFormatter> formatters = [];
    if (mask != null) formatters.add(mask);
    if (customFormatter != null) formatters.add(customFormatter);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey[700])),
      SizedBox(height: 5),
      TextField(
        controller: c, inputFormatters: formatters, onChanged: onChanged, readOnly: readOnly,
        decoration: InputDecoration(suffixIcon: suffix != null ? Icon(suffix) : null, filled: true, fillColor: readOnly ? Colors.grey[200] : Colors.grey[50], border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15)),
      )
    ]);
  }

  Widget _buildDropdown(String label, List<String> items, String? value, Function(String?) onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey[700])),
      SizedBox(height: 5),
      DropdownButtonFormField<String>(
        value: value, items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: onChanged,
        decoration: InputDecoration(filled: true, fillColor: Colors.grey[50], border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15))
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