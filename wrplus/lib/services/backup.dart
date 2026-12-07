import 'dart:convert';
import 'dart:js_interop';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:web/web.dart' as web;

// Coleções usadas pelo sistema
const _colecoes = ['alunos', 'configuracoes', 'lancamentos', 'mensalidades'];

// Lê tudo do servidor e baixa um arquivo JSON. Não altera nada no banco.
// Retorna a quantidade de matrículas salvas.
Future<int> baixarBackup() async {
  final backup = <String, dynamic>{'gerado_em': DateTime.now().toIso8601String()};
  for (final nome in _colecoes) {
    final consulta = await FirebaseFirestore.instance.collection(nome).get(const GetOptions(source: Source.server));
    backup[nome] = [for (final d in consulta.docs) {'id': d.id, 'dados': d.data()}];
  }

  final texto = JsonEncoder.withIndent('  ', (valor) => valor is Timestamp ? valor.toDate().toIso8601String() : valor.toString()).convert(backup);
  _salvarArquivo(texto, "backup-wrplus-${DateTime.now().toIso8601String().substring(0, 10)}.json");
  return (backup['alunos'] as List).length;
}

void _salvarArquivo(String texto, String nome) {
  final arquivo = web.Blob([texto.toJS].toJS, web.BlobPropertyBag(type: 'application/json;charset=utf-8'));
  final url = web.URL.createObjectURL(arquivo);
  final link = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = nome;
  web.document.body!.appendChild(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
}
