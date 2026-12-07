import 'package:flutter_test/flutter_test.dart';
import 'package:wrplus/services/matriculas.dart';
import 'package:wrplus/services/mensalidades.dart';

Matricula m(String id, String nome, {int ano = 2026, String status = 'Ativo', String? motivo, int? vence, String? matriculadoEm, String? saiuEm}) => Matricula(id, {
      'ano_letivo': ano,
      'status': status,
      if (motivo != null) 'observacao_status': motivo,
      'aluno': {'nome': nome},
      'curso': {'valor': "R\$ 250,00", if (vence != null) 'dia_vencimento': vence},
      if (matriculadoEm != null) 'data_matricula': matriculadoEm,
      if (saiuEm != null) 'data_inativacao': saiuEm,
    });

void main() {
  final novembro = DateTime(2026, 11);
  final matriculas = [
    m("a", "Ana"),
    m("b", "Bia", status: 'Inativo', motivo: motivoConclusao),
    m("c", "Caio", status: 'Inativo'), // saiu no meio do ano
    m("d", "Davi", ano: 2027),
  ];

  test('lista ativos e concluintes do ano, em aberto por padrão', () {
    final lista = mensalidadesDoMes(matriculas, [], novembro);
    expect(lista.map((e) => e.nome), ["Ana", "Bia"]);
    expect(lista.every((e) => e.situacao == Situacao.emAberto && e.centavos == 25000), isTrue);
  });

  test('usa a situação registrada no mês, mesmo de quem já saiu', () {
    final registro = Mensalidade(matriculaId: "c", mes: novembro, nome: "Caio", centavos: 20000, situacao: Situacao.atrasada);
    final lista = mensalidadesDoMes(matriculas, [registro], novembro);
    expect(lista.map((e) => "${e.nome}:${e.situacao.name}"), ["Ana:emAberto", "Bia:emAberto", "Caio:atrasada"]);
    expect(mensalidadesDoMes(matriculas, [registro], DateTime(2026, 12)).length, 2);
  });

  List<String> situacoes(List<Matricula> alunos, DateTime mes, DateTime hoje, [List<Mensalidade> registros = const []]) =>
      [for (final e in mensalidadesDoMes(alunos, registros, mes, hoje: hoje)) "${e.nome}:${e.situacao.name}"];

  test('atrasa no dia seguinte ao vencimento', () {
    final alunos = [m("a", "Ana", vence: 10), m("b", "Bia")];
    final dezembro = DateTime(2026, 12);
    expect(situacoes(alunos, dezembro, DateTime(2026, 12, 10, 18)), ["Ana:emAberto", "Bia:emAberto"]);
    expect(situacoes(alunos, dezembro, DateTime(2026, 12, 11)), ["Ana:atrasada", "Bia:emAberto"]);
  });

  test('marcação manual vale mais que o vencimento', () {
    final dezembro = DateTime(2026, 12);
    final paga = Mensalidade.doMapa(Mensalidade(matriculaId: "a", mes: dezembro, nome: "Ana", centavos: 1, situacao: Situacao.paga).paraMapa());
    expect(situacoes([m("a", "Ana", vence: 1)], dezembro, DateTime(2026, 12, 20), [paga]), ["Ana:paga"]);
  });

  test('não atrasa antes do controle nem antes da matrícula', () {
    final hoje = DateTime(2027, 3, 20);
    expect(situacoes([m("a", "Ana", vence: 5)], novembro, hoje), ["Ana:emAberto"]);
    final tardio = [m("b", "Bia", ano: 2027, vence: 5, matriculadoEm: "2027-02-20T10:00:00")];
    expect(situacoes(tardio, DateTime(2027, 2), hoje), ["Bia:emAberto"]);
    expect(situacoes(tardio, DateTime(2027, 3), hoje), ["Bia:atrasada"]);
  });

  test('quem saiu depois do vencimento continua devendo', () {
    final aluno = [m("c", "Caio", ano: 2027, vence: 5, status: 'Inativo', saiuEm: "2027-03-12T09:00:00")];
    expect(situacoes(aluno, DateTime(2027, 3), DateTime(2027, 4, 20)), ["Caio:atrasada"]);
    expect(situacoes(aluno, DateTime(2027, 4), DateTime(2027, 4, 20)), isEmpty);
  });

  test('dia 31 cai no último dia do mês curto', () {
    expect(vencimentoDe(m("a", "Ana", vence: 31), DateTime(2027, 2)), DateTime(2027, 2, 28));
  });

  test('pagamento gera a receita na data em que foi pago', () {
    final paga = mensalidadesDoMes(matriculas, [], novembro).first.com(Situacao.paga, pagoEm: DateTime(2026, 12, 3), centavos: 24000);
    final receitaGerada = paga.paraLancamento();
    expect(receitaGerada.id, "mensalidade_a_2026-11");
    expect(receitaGerada.ehReceita, isTrue);
    expect([receitaGerada.centavos, receitaGerada.data, receitaGerada.descricao], [24000, DateTime(2026, 12, 3), "Ana · ref. 11/2026"]);
    expect(Mensalidade.doMapa(paga.paraMapa()).paraMapa(), paga.paraMapa());
  });
}
