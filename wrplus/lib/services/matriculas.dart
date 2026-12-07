import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/opcoes_escolares.dart';

// Registros criados antes do controle por ano não têm o campo e são de 2026
const primeiroAnoLetivo = 2026;
const motivoConclusao = "Concluído ano letivo";

int anoLetivoDe(Map<String, dynamic> dados) => (dados['ano_letivo'] as num?)?.toInt() ?? primeiroAnoLetivo;

class Matricula {
  const Matricula(this.id, this.dados);

  final String id;
  final Map<String, dynamic> dados;

  Map get aluno => dados['aluno'] ?? {};
  Map get curso => dados['curso'] ?? {};
  String get status => dados['status'] ?? 'Ativo';
  bool get ativa => status == 'Ativo';
  String get nome => aluno['nome']?.toString() ?? "";
  int get anoLetivo => anoLetivoDe(dados);
  String? get observacaoStatus => dados['observacao_status']?.toString();
  // Identifica o mesmo aluno ao longo dos anos
  String get alunoId => dados['aluno_id']?.toString() ?? id;

  // Dia do mês em que a mensalidade vence
  int? get diaVencimento => (curso['dia_vencimento'] as num?)?.toInt();

  // Converte "R$ 1.234,56" em número
  double get mensalidade {
    final texto = curso['valor']?.toString() ?? "";
    return double.tryParse(texto.replaceAll(RegExp(r'[R$\s.]'), "").replaceAll(",", ".")) ?? 0;
  }
}

// Anos exibidos nas abas: sempre inclui o próximo, para abrir as matrículas
List<int> anosLetivos(Iterable<Matricula> todas, {DateTime? hoje}) {
  final atual = (hoje ?? DateTime.now()).year;
  final anos = {primeiroAnoLetivo, atual, atual + 1, ...todas.map((m) => m.anoLetivo)};
  return anos.where((a) => a >= primeiroAnoLetivo).toList()..sort();
}

int anoLetivoPadrao({DateTime? hoje}) {
  final atual = (hoje ?? DateTime.now()).year;
  return atual < primeiroAnoLetivo ? primeiroAnoLetivo : atual;
}

// Inativos do ano anterior que ainda não foram matriculados no ano informado
List<Matricula> candidatosRematricula(List<Matricula> todas, int ano) {
  final jaMatriculados = todas.where((m) => m.anoLetivo == ano).map((m) => m.alunoId).toSet();
  return todas.where((m) => m.anoLetivo == ano - 1 && !m.ativa && !jaMatriculados.contains(m.alunoId)).toList()
    ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
}

// Série seguinte; mantém a atual quando não há próxima
String? proximaSerie(String? serie) {
  final i = seriesEscolares.indexOf(serie ?? "");
  if (i == -1) return null;
  return seriesEscolares[i + 1 < seriesEscolares.length ? i + 1 : i];
}

// Pode ser trocada para exibir dados fictícios sem acessar o banco
Stream<List<Matricula>> Function() observarMatriculas = () => FirebaseFirestore.instance
    .collection('alunos')
    .snapshots()
    .map((s) => s.docs.map((d) => Matricula(d.id, d.data())).toList());

// Inativa as matrículas, sem apagar nada
Future<void> concluirAnoLetivo(List<Matricula> matriculas) async {
  final banco = FirebaseFirestore.instance;
  // O Firestore aceita no máximo 500 escritas por lote
  for (var i = 0; i < matriculas.length; i += 400) {
    final lote = banco.batch();
    for (final m in matriculas.skip(i).take(400)) {
      lote.update(banco.collection('alunos').doc(m.id), {
        'status': 'Inativo',
        'observacao_status': motivoConclusao,
        'data_inativacao': DateTime.now().toIso8601String(),
      });
    }
    await lote.commit();
  }
}

Future<void> alterarStatus(String id, String novoStatus) {
  final ativa = novoStatus == 'Ativo';
  return FirebaseFirestore.instance.collection('alunos').doc(id).update({
    'status': novoStatus,
    'data_inativacao': ativa ? FieldValue.delete() : DateTime.now().toIso8601String(),
    if (ativa) 'observacao_status': FieldValue.delete(),
  });
}
