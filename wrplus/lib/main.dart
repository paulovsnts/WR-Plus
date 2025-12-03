import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; 
import 'screens/cadastro.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/lista_matriculas.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await dotenv.load(fileName: ".env");

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(WRPlusApp());
}

class WRPlusApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WR+ Gestão',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Cores extraídas do seu design
        scaffoldBackgroundColor: Color(0xFF1E40AF), // Azul Royal Fundo
        primaryColor: Color(0xFF1E40AF),
        
        colorScheme: ColorScheme.fromSwatch().copyWith(
          secondary: Color(0xFFFF6D00), // Laranja Botões
        ),
        
        // Estilo padrão dos Inputs (Campos de texto)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
      ),
      home: ListaMatriculasScreen(),
    );
  }
}