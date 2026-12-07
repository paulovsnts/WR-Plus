import 'package:flutter_test/flutter_test.dart';
import 'package:wrplus/services/comparativo.dart';
import 'package:wrplus/services/matriculas.dart';

Matricula m(String id, int ano, String nome, String valor, {String? alunoId, String escola = "Colégio Magnus", String status = 'Ativo', String? motivo, String nascimento = ""}) =>
    Matricula(id, {
      'ano_letivo': ano,
      'status': status,
      if (motivo != null) 'observacao_status': motivo,
      if (alunoId != null) 'aluno_id': alunoId,
      'aluno': {'nome': nome, 'escola': escola, 'nascimento': nascimento},
      'curso': {'valor': valor},
    });

List<String> nomes(List<Aluno> alunos) => [for (final a in alunos) a.nome];

void main() {
  Matricula concluida(String id, String nome, String valor, {String escola = "Colégio Magnus", String nascimento = ""}) =>
      m(id, 2026, nome, valor, status: 'Inativo', motivo: motivoConclusao, escola: escola, nascimento: nascimento);

  final todas = [
    concluida("a", "Ana", "R\$ 200,00"),
    concluida("b", "Bia", "R\$ 300,00"),
    concluida("c", "Caio", "R\$ 250,00", escola: "Colégio Magnos"),
    m("d", 2026, "Davi", "R\$ 100,00", status: 'Inativo'), // saiu no meio de 2026
    m("a27", 2027, "Ana", "R\$ 220,00", alunoId: "a", escola: "Colégio Dom Bosco"),
    m("c27", 2027, "Caio", "R\$ 250,00", alunoId: "c"),
    m("e27", 2027, "Eva", "R\$ 400,00"),
    m("f27", 2027, "Fábio", "R\$ 150,00", status: 'Inativo'),
  ];

  test('conta quem entrou, voltou, saiu e mudou de escola', () {
    final r = comparar(todas, 2027);
    expect(nomes(r.novos), ["Eva", "Fábio"]);
    expect(nomes(r.reativados), ["Ana", "Caio"]);
    expect(nomes(r.naoVoltaram), ["Bia", "Davi"]);
    expect(nomes(r.desistiram), ["Fábio"]);
    // Caio só tinha o nome da escola digitado diferente
    expect(nomes(r.mudaramEscola), ["Ana"]);
    expect(r.mudaramEscola.single.detalhe, "De Colégio Magnus para Colégio Dom Bosco");
  });

  test('as parcelas explicam a diferença do faturamento', () {
    final r = comparar(todas, 2027);
    expect([r.mensalidadeAntes, r.mensalidadeAgora], [75000, 87000]);
    expect([r.ganhoEntradas, r.perdaSaidas, r.ajusteMantidos], [40000, 30000, 2000]);
    expect(r.ganhoEntradas - r.perdaSaidas + r.ajusteMantidos, r.mensalidadeAgora - r.mensalidadeAntes);
    expect([r.alunosAntes, r.alunosAgora], [3, 3]);
  });

  test('reconhece quem foi cadastrado de novo sem usar a rematrícula', () {
    final r = comparar([
      concluida("a", "José da Silva", "R\$ 200,00", nascimento: "01/02/2015"),
      m("novo", 2027, "jose da silva", "R\$ 200,00", nascimento: "01/02/2015"),
    ], 2027);
    expect(r.novos, isEmpty);
    expect(r.naoVoltaram, isEmpty);
    expect(r.reativados.length, 1);
  });

  test('quem pulou um ano volta como reativado', () {
    final r = comparar([concluida("a", "Ana", "R\$ 200,00"), m("a28", 2028, "Ana", "R\$ 200,00", alunoId: "a")], 2028);
    expect(r.reativados.length, 1);
    expect(r.novos, isEmpty);
  });
}
