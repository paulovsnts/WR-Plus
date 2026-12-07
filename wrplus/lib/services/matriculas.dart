import 'package:cloud_firestore/cloud_firestore.dart';

class Matricula {
  const Matricula(this.id, this.dados);

  final String id;
  final Map<String, dynamic> dados;

  Map get aluno => dados['aluno'] ?? {};
  Map get curso => dados['curso'] ?? {};
  String get status => dados['status'] ?? 'Ativo';
  bool get ativa => status == 'Ativo';
  String get nome => aluno['nome']?.toString() ?? "";

  // Converte "R$ 1.234,56" em número
  double get mensalidade {
    final texto = curso['valor']?.toString() ?? "";
    return double.tryParse(texto.replaceAll(RegExp(r'[R$\s.]'), "").replaceAll(",", ".")) ?? 0;
  }
}

// Pode ser trocada para exibir dados fictícios sem acessar o banco
Stream<List<Matricula>> Function() observarMatriculas = () => FirebaseFirestore.instance
    .collection('alunos')
    .snapshots()
    .map((s) => s.docs.map((d) => Matricula(d.id, d.data())).toList());
