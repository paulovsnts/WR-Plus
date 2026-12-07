import 'package:flutter/material.dart';

const caminhoLogo = 'assets/images/logo.png';

// Átomo da marca num círculo branco, para usar sobre as barras azuis
class MarcaAtomo extends StatelessWidget {
  const MarcaAtomo({super.key, this.tamanho = 36});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      padding: EdgeInsets.all(tamanho * 0.08),
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: Image.asset('assets/images/atomo.png', filterQuality: FilterQuality.medium),
    );
  }
}
