import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'screens/lista_matriculas.dart';
import 'screens/login.dart'; 
import 'screens/dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: "assets/env");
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
        scaffoldBackgroundColor: Colors.grey[50],
        primaryColor: Color(0xFF1E40AF),
        colorScheme: ColorScheme.fromSwatch().copyWith(secondary: Color(0xFFFF6D00)),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(), // Escuta mudanças no login
        builder: (context, snapshot) {
          // Se estiver carregando, mostra tela preta ou loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          
          // Se tem usuário (snapshot.hasData), vai pra Lista
          if (snapshot.hasData) {
            return DashboardScreen();
          }
          
          // Se não tem usuário, vai pro Login
          return LoginScreen();
        },
      ),
    );
  }
}