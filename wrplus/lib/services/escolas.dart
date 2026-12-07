import 'package:cloud_firestore/cloud_firestore.dart';

DocumentReference<Map<String, dynamic>> _documento() => FirebaseFirestore.instance.collection('configuracoes').doc('escolas');

// Escolas adicionadas pelo usuário. Pode ser trocada para exibir dados fictícios
Stream<List<String>> Function() observarEscolasAdicionadas =
    () => _documento().snapshots().map((d) => List<String>.from(d.data()?['adicionadas'] ?? const []));

Future<void> adicionarEscola(String nome) => _documento().set({'adicionadas': FieldValue.arrayUnion([nome])}, SetOptions(merge: true));

Future<void> removerEscola(String nome) => _documento().set({'adicionadas': FieldValue.arrayRemove([nome])}, SetOptions(merge: true));
