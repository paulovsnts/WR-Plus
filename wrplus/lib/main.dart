import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/cadastro.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(WRPlusApp());
}

class WRPlusApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WR+ Gestão',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Cores extraídas do seu print
        scaffoldBackgroundColor: Color(0xFF1E40AF), // O Azul do fundo
        primaryColor: Color(0xFF1E40AF),
        colorScheme: ColorScheme.fromSwatch().copyWith(
          secondary: Color(0xFFFF6D00), // O Laranja dos botões
        ),
        
        // Estilo padrão dos Inputs (borda arredondada branca)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        
        // Estilo dos Cards
        cardTheme: CardTheme(
          color: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: CadastroScreen(),
    );
  }
}