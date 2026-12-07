import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'financeiro.dart';
import 'matriculas.dart';

enum Situacao {
  emAberto("Em aberto"),
  paga("Paga"),
  atrasada("Atrasada"),
  cancelada("Cancelada");

  const Situacao(this.rotulo);

  final String rotulo;
}

// Mensalidade de uma matrícula em um mês
class Mensalidade {
  const Mensalidade({required this.matriculaId, required this.mes, required this.nome, required this.centavos, this.situacao = Situacao.emAberto, this.pagoEm, this.vencimento, this.registrada = false});

  final String matriculaId;
  final DateTime mes;
  final String nome;
  final int centavos;
  final Situacao situacao;
  final DateTime? pagoEm;
  final DateTime? vencimento; // vem da matrícula
  final bool registrada; // marcada à mão, e não calculada

  String get referencia => mes.toIso8601String().substring(0, 7); // 2026-11
  String get id => "${matriculaId}_$referencia";

  Mensalidade com(Situacao nova, {int? centavos, DateTime? pagoEm}) =>
      Mensalidade(matriculaId: matriculaId, mes: mes, nome: nome, centavos: centavos ?? this.centavos, situacao: nova, pagoEm: pagoEm, vencimento: vencimento);

  factory Mensalidade.doMapa(Map<String, dynamic> m) => Mensalidade(
        matriculaId: m['matricula_id'] ?? "",
        mes: DateTime.tryParse("${m['referencia']}-01") ?? DateTime(2000),
        nome: m['nome'] ?? "",
        centavos: (m['centavos'] as num?)?.toInt() ?? 0,
        situacao: Situacao.values.asNameMap()[m['situacao']] ?? Situacao.emAberto,
        pagoEm: DateTime.tryParse(m['pago_em'] ?? ""),
        registrada: true,
      );

  Map<String, dynamic> paraMapa() => {
        'matricula_id': matriculaId,
        'referencia': referencia,
        'nome': nome,
        'centavos': centavos,
        'situacao': situacao.name,
        if (pagoEm != null) 'pago_em': pagoEm!.toIso8601String().substring(0, 10),
      };

  // Receita que aparece no financeiro quando a mensalidade é paga
  Lancamento paraLancamento() => Lancamento(
        id: "mensalidade_$id",
        data: pagoEm!,
        origem: origens.first,
        tipo: receita,
        categoria: categoriasPadrao[receita]!.first,
        descricao: "$nome · ref. ${referencia.substring(5)}/${mes.year}",
        centavos: centavos,
        mensalidade: id,
      );
}

// Antes deste mês não havia controle: o atraso só é marcado à mão
final inicioCobranca = DateTime(2026, 12);

// Em meses curtos, o dia 29, 30 ou 31 cai no último dia
DateTime? vencimentoDe(Matricula m, DateTime mes) {
  final dia = m.diaVencimento;
  if (dia == null) return null;
  return DateTime(mes.year, mes.month, min(dia, DateTime(mes.year, mes.month + 1, 0).day));
}

DateTime? _soData(Object? texto) {
  final d = DateTime.tryParse(texto?.toString() ?? "");
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

// Se o vencimento cobra o aluno: já com o controle ativo e depois da matrícula
bool _cobravel(Matricula m, DateTime vencimento) {
  final matriculado = _soData(m.dados['data_matricula']);
  return !vencimento.isBefore(inicioCobranca) && (matriculado == null || !vencimento.isBefore(matriculado));
}

// Quem deve mensalidade no mês: alunos ativos ou que concluíram o ano, quem saiu
// depois de um vencimento e qualquer um que já tenha a situação registrada.
// Sem marcação, passa a "Atrasada" no dia seguinte ao vencimento.
List<Mensalidade> mensalidadesDoMes(List<Matricula> matriculas, List<Mensalidade> registros, DateTime mes, {DateTime? hoje}) {
  final agora = hoje ?? DateTime.now();
  final dia = DateTime(agora.year, agora.month, agora.day);
  final referencia = mes.toIso8601String().substring(0, 7);
  final registradas = {for (final r in registros) if (r.referencia == referencia) r.matriculaId: r};
  final lista = <Mensalidade>[];

  for (final m in matriculas.where((m) => m.anoLetivo == mes.year)) {
    final vencimento = vencimentoDe(m, mes);
    final registro = registradas.remove(m.id);
    if (registro != null) {
      lista.add(Mensalidade(
          matriculaId: m.id, mes: registro.mes, nome: registro.nome, centavos: registro.centavos,
          situacao: registro.situacao, pagoEm: registro.pagoEm, vencimento: vencimento, registrada: true));
      continue;
    }
    final atrasada = vencimento != null && vencimento.isBefore(dia) && _cobravel(m, vencimento);
    final saida = _soData(m.dados['data_inativacao']);
    final saiuDevendo = atrasada && saida != null && saida.isAfter(vencimento);
    if (m.ativa || m.observacaoStatus == motivoConclusao || saiuDevendo) {
      lista.add(Mensalidade(
          matriculaId: m.id, mes: DateTime(mes.year, mes.month), nome: m.nome, centavos: (m.mensalidade * 100).round(),
          situacao: atrasada ? Situacao.atrasada : Situacao.emAberto, vencimento: vencimento));
    }
  }
  // Registros de matrículas que foram excluídas
  lista.addAll(registradas.values);
  return lista..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
}

CollectionReference<Map<String, dynamic>> _colecao() => FirebaseFirestore.instance.collection('mensalidades');

// Pode ser trocada para exibir dados fictícios sem acessar o banco
Stream<List<Mensalidade>> Function() observarMensalidades =
    () => _colecao().snapshots().map((s) => s.docs.map((d) => Mensalidade.doMapa(d.data())).toList());

// Grava a situação e cria ou remove a receita no mesmo lote
Future<void> salvarMensalidade(Mensalidade m) {
  final banco = FirebaseFirestore.instance;
  final lote = banco.batch();
  final receitaGerada = banco.collection('lancamentos').doc("mensalidade_${m.id}");

  if (m.situacao == Situacao.emAberto) {
    lote.delete(_colecao().doc(m.id));
  } else {
    lote.set(_colecao().doc(m.id), m.paraMapa());
  }
  if (m.situacao == Situacao.paga) {
    lote.set(receitaGerada, m.paraLancamento().paraMapa());
  } else {
    lote.delete(receitaGerada);
  }
  return lote.commit();
}
