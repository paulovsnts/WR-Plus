import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../services/cloudinary_service.dart'; // Seu serviço de upload

class CadastroScreen extends StatefulWidget {
  @override
  _CadastroScreenState createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  // Controladores de Texto
  final _nomeController = TextEditingController();
  final _dataNascController = TextEditingController();
  
  // Variáveis de Estado
  String? _fotoUrl;
  bool _enviandoFoto = false;
  String _sexoSelecionado = 'Masculino';
  String _periodoSelecionado = 'Manhã';
  
  // Máscara de Data
  var maskData = MaskTextInputFormatter(
      mask: '##/##/####', filter: { "#": RegExp(r'[0-9]') });

  final CloudinaryService _cloudinary = CloudinaryService();

  // Função de Upload (igual à que fizemos)
  Future<void> _fazerUploadFoto() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() => _enviandoFoto = true);
      String? url = await _cloudinary.uploadImage(image);
      setState(() {
        _fotoUrl = url;
        _enviandoFoto = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Topbar igual ao print
      appBar: AppBar(
        backgroundColor: Color(0xFF1E40AF), // Azul
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.atom, color: Colors.orange, size: 28), // Logo fake
            SizedBox(width: 8),
            Text("WR+", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.white)),
          ],
        ),
        actions: [
          _menuButton("Ver Matrículas", Icons.list),
          SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: () {}, 
            icon: Icon(Icons.add, color: Colors.white),
            label: Text("Nova Matrícula", style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange[800], // Botão Laranja ativo
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          SizedBox(width: 10),
          _menuButton("Configurações", Icons.settings),
          SizedBox(width: 20),
        ],
      ),
      
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Nova Matrícula", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
            SizedBox(height: 20),

            // --- BLOCO 1: DADOS DO ALUNO ---
            _buildSectionCard(
              title: "Dados do Aluno",
              icon: Icons.person_outline,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Coluna Esquerda (Campos)
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: _buildInput("Nome Completo", _nomeController)),
                            SizedBox(width: 16),
                            Expanded(child: _buildInput("Data de Nascimento", _dataNascController, mask: maskData, suffix: Icons.calendar_today)),
                          ],
                        ),
                        SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _buildInput("Idade", TextEditingController())), // Calculada auto depois
                            SizedBox(width: 16),
                            Expanded(
                              child: _buildDropdown("Sexo", ["Masculino", "Feminino"], _sexoSelecionado, (v) => setState(() => _sexoSelecionado = v!))
                            ),
                            SizedBox(width: 16),
                            Expanded(child: _buildInput("Escola onde estuda", TextEditingController())),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(width: 30),

                  // Coluna Direita (Foto)
                  Column(
                    children: [
                      Text("Foto 3x4", style: TextStyle(color: Colors.grey[700])),
                      SizedBox(height: 8),
                      InkWell(
                        onTap: _fazerUploadFoto,
                        child: Container(
                          width: 100,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(60), // Redondo
                            image: _fotoUrl != null 
                              ? DecorationImage(image: NetworkImage(_fotoUrl!), fit: BoxFit.cover)
                              : null
                          ),
                          child: _enviandoFoto 
                            ? Center(child: CircularProgressIndicator())
                            : (_fotoUrl == null ? Icon(Icons.person, size: 40, color: Colors.grey) : null),
                        ),
                      ),
                      TextButton(
                        onPressed: _fazerUploadFoto, 
                        child: Text("Selecionar foto", style: TextStyle(color: Colors.orange))
                      )
                    ],
                  )
                ],
              ),
            ),

            SizedBox(height: 20),

            // --- BLOCO 2: RESPONSÁVEL ---
            _buildSectionCard(
              title: "Responsável Financeiro (Contratante)",
              icon: Icons.attach_money,
              child: Row(
                children: [
                  Expanded(flex: 2, child: _buildInput("Nome Completo", TextEditingController())),
                  SizedBox(width: 16),
                  Expanded(child: _buildInput("CPF", TextEditingController(), placeholder: "000.000.000-00")),
                  SizedBox(width: 16),
                  Expanded(child: _buildInput("RG", TextEditingController(), placeholder: "00.000.000-0")),
                ],
              ),
            ),
            
            SizedBox(height: 20),

            // BOTÃO SALVAR (No final)
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Aqui chamaremos a função de salvar no Firestore
                  print("Salvando..."); 
                },
                icon: Icon(Icons.save, color: Colors.white),
                label: Text("Salvar Matrícula", style: TextStyle(fontSize: 16, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS AUXILIARES PARA FICAR LIMPO ---

  Widget _menuButton(String text, IconData icon) {
    return TextButton.icon(
      onPressed: () {},
      icon: Icon(icon, color: Colors.white70, size: 20),
      label: Text(text, style: TextStyle(color: Colors.white70)),
    );
  }

  Widget _buildSectionCard({required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.orange, size: 20),
              SizedBox(width: 8),
              Text(title, style: TextStyle(color: Colors.orange, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          Divider(height: 30),
          child,
        ],
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController controller, {String? placeholder, IconData? suffix, MaskTextInputFormatter? mask}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 13)),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          inputFormatters: mask != null ? [mask] : [],
          decoration: InputDecoration(
            hintText: placeholder,
            suffixIcon: suffix != null ? Icon(suffix, size: 20) : null,
            contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 12), // Altura compacta
          ),
        ),
      ],
    );
  }
  
  Widget _buildDropdown(String label, List<String> items, String value, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 13)),
        SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
          decoration: InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12)),
        ),
      ],
    );
  }
}