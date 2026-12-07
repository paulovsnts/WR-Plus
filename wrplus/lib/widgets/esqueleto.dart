import 'package:flutter/material.dart';

// Bloco cinza pulsante exibido enquanto os dados carregam
class Esqueleto extends StatefulWidget {
  const Esqueleto({super.key, this.largura = double.infinity, required this.altura, this.raio = 8});

  final double largura;
  final double altura;
  final double raio;

  @override
  State<Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<Esqueleto> with SingleTickerProviderStateMixin {
  late final _animacao = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _animacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_animacao),
      child: Container(
        width: widget.largura,
        height: widget.altura,
        decoration: BoxDecoration(color: const Color(0xFFE2E7F0), borderRadius: BorderRadius.circular(widget.raio)),
      ),
    );
  }
}

// Mensagem exibida quando o banco recusa ou falha a leitura
class ErroCarregamento extends StatelessWidget {
  const ErroCarregamento({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text("Não foi possível carregar os dados. Verifique a conexão e as permissões da sua conta.", textAlign: TextAlign.center),
      ),
    );
  }
}
