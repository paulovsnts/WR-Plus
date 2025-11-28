import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:http/http.dart' as http; 
import 'dart:convert'; 
import '../services/cloudinary.dart';

class CadastroScreen extends StatefulWidget {
  @override
  _CadastroScreenState createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  // --- CONTROLADORES ---
  final _nomeController = TextEditingController();
  final _dataNascController = TextEditingController();
  final _idadeController = TextEditingController(); 
  final _escolaController = TextEditingController();
  // Série agora é variável de estado (Dropdown), não controller
  
  final _nomeRespController = TextEditingController();
  final _cpfRespController = TextEditingController();
  final _rgRespController = TextEditingController();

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
  String? _serieSelecionada; // Novo Dropdown

  // Lista de Séries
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
  // Para dinheiro, usaremos input type number com prefixo no layout, mas a máscara ajuda na formatação visual
  var maskDinheiro = MaskTextInputFormatter(mask: 'R\$ #.###,##', filter: { "#": RegExp(r'[0-9,.]') });

  final CloudinaryService _cloudinary = CloudinaryService();

  // --- LÓGICA DE NEGÓCIO ---

  // 1. Busca CEP Automática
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
      print("Erro CEP: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // 2. Cálculo Automático de Idade
  void _calcularIdade(String data) {
    if (data.length != 10) return; // Espera dd/mm/aaaa
    try {
      List<String> partes = data.split('/');
      DateTime nascimento = DateTime(int.parse(partes[2]), int.parse(partes[1]), int.parse(partes[0]));
      DateTime hoje = DateTime.now();
      int idade = hoje.year - nascimento.year;
      if (hoje.month < nascimento.month || (hoje.month == nascimento.month && hoje.day < nascimento.day)) {
        idade--;
      }
      _idadeController.text = "$idade anos";
    } catch (e) {
      // Data inválida, ignora
    }
  }

  Future<void> _fazerUploadFoto() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _isLoading = true);
      String? url = await _cloudinary.uploadImage(image);
      setState(() { _fotoUrl = url; _isLoading = false; });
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
        'status': 'Ativo',
        'data_matricula': DateTime.now().toIso8601String(),
        'aluno': {
          'nome': _nomeController.text,
          'nascimento': _dataNascController.text,
          'idade': _idadeController.text,
          'sexo': _sexoSelecionado,
          'escola': _escolaController.text,
          'serie': _serieSelecionada, // Agora vem do Dropdown
          'periodo': _periodoSelecionado,
          'foto_url': _fotoUrl ?? '',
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

      await FirebaseFirestore.instance.collection('alunos').add(dadosCompletos);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Salvo com sucesso!"), backgroundColor: Colors.green));
      _limparCampos();

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e"), backgroundColor: Colors.red));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _limparCampos() {
    _nomeController.clear(); _dataNascController.clear(); _idadeController.clear(); _escolaController.clear();
    _nomeRespController.clear(); _cpfRespController.clear(); _rgRespController.clear();
    _cepController.clear(); _logradouroController.clear(); _bairroController.clear(); _cidadeController.clear(); _ufController.clear();
    _horarioController.clear(); _duracaoController.clear(); _valorController.clear(); _obsController.clear();
    setState(() { _fotoUrl = null; _serieSelecionada = null; _diasReforco.updateAll((key, value) => false); });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF),
        title: Row(
          children: [Icon(Icons.science, color: Colors.orange), SizedBox(width: 8), Text("WR+", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))],
        ),
        // MENU DE NAVEGAÇÃO ENTRE AS TELAS
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), // Volta pra lista se tiver vindo dela
            child: Text("Ver Matrículas", style: TextStyle(color: Colors.white70))
          ),
          SizedBox(width: 20),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Nova Matrícula", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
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
                    Expanded(child: _buildInput("Idade", _idadeController, readOnly: true)), // Somente leitura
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
                  // FOTO
                  Row(children: [
                    Text("Foto 3x4: ", style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(width: 10),
                    CircleAvatar(
                      radius: 30, 
                      backgroundImage: _fotoUrl != null ? NetworkImage(_fotoUrl!) : null,
                      backgroundColor: Colors.grey[200],
                      child: _fotoUrl == null ? Icon(Icons.person, color: Colors.grey) : null,
                    ),
                    TextButton(onPressed: _fazerUploadFoto, child: Text("Enviar Foto", style: TextStyle(color: Colors.orange)))
                  ])
                ])),

                SizedBox(height: 20),

                // CARD 2: RESPONSÁVEL
                _buildSectionCard("Responsável", Icons.person_pin, Row(children: [
                  Expanded(flex: 2, child: _buildInput("Nome", _nomeRespController)),
                  SizedBox(width: 20),
                  Expanded(child: _buildInput("CPF", _cpfRespController, mask: maskCPF)),
                  SizedBox(width: 20),
                  Expanded(child: _buildInput("RG", _rgRespController, mask: maskRG)),
                ])),

                SizedBox(height: 20),

                // CARD 3: ENDEREÇO (Com Busca de CEP)
                _buildSectionCard("Endereço", Icons.location_on, Column(children: [
                  Row(children: [
                    Expanded(child: _buildInput("CEP (Digite para buscar)", _cepController, mask: maskCEP, onChanged: (val) {
                      if (val.length == 9) _buscarCep(val);
                    }, suffix: Icons.search)),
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

                // CARD 4: CURSO
                _buildSectionCard("Curso", Icons.book, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("Dias:", style: TextStyle(fontWeight: FontWeight.bold)),
                  Wrap(children: _diasReforco.keys.map((dia) => SizedBox(width: 100, child: Row(children: [
                    Checkbox(value: _diasReforco[dia], activeColor: Colors.orange, onChanged: (v) => setState(() => _diasReforco[dia] = v!)),
                    Text(dia)
                  ]))).toList()),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _buildInput("Horário", _horarioController, mask: maskHora, suffix: Icons.access_time, placeholder: "14:00")),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Duração", _duracaoController, placeholder: "1h")),
                    SizedBox(width: 20),
                    Expanded(child: _buildInput("Valor (R\$)", _valorController, mask: maskDinheiro)),
                  ]),
                ])),

                SizedBox(height: 20),

                // OBSERVAÇÕES
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: TextField(controller: _obsController, maxLines: 3, decoration: InputDecoration(labelText: "Observações", border: OutlineInputBorder())),
                ),

                SizedBox(height: 30),
                Align(alignment: Alignment.centerRight, child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _salvarMatricula,
                  icon: Icon(Icons.save, color: Colors.white),
                  label: Text("Salvar Matrícula", style: TextStyle(color: Colors.white)),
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

  // Widgets Auxiliares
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

  Widget _buildInput(String label, TextEditingController c, {MaskTextInputFormatter? mask, IconData? suffix, Function(String)? onChanged, bool readOnly = false, String? placeholder}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey[700])),
      SizedBox(height: 5),
      TextField(
        controller: c, inputFormatters: mask != null ? [mask] : [], onChanged: onChanged, readOnly: readOnly,
        decoration: InputDecoration(
          hintText: placeholder,
          suffixIcon: suffix != null ? Icon(suffix) : null,
          filled: true, fillColor: readOnly ? Colors.grey[200] : Colors.grey[50],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15)
        ),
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