import 'package:flutter_test/flutter_test.dart';
import 'package:wrplus/services/financeiro.dart';

Lancamento l(String tipo, int centavos, {String origem = "Reforço Escolar", String categoria = "Colaborador", DateTime? data}) =>
    Lancamento(data: data ?? DateTime(2026, 11, 5), origem: origem, tipo: tipo, categoria: categoria, centavos: centavos);

void main() {
  // Mesmos valores da planilha: receita 30, despesas 5 + 5
  final planilha = [l(receita, 3000, categoria: "Mensalidades Reforço"), l(despesa, 500), l(despesa, 500)];

  test('totais batem com a planilha', () {
    final totais = totaisDe(planilha);
    expect([totais.receitas, totais.despesas, totais.saldo], [3000, 1000, 2000]);
  });

  test('despesas por categoria, da maior para a menor e separadas por origem', () {
    final todos = [...planilha, l(despesa, 5000, categoria: "Aluguel"), l(despesa, 900, origem: "Casa", categoria: "Luz")];
    expect(despesasPorCategoria(todos, "Reforço Escolar").map((e) => "${e.key}=${e.value}"), ["Aluguel=5000", "Colaborador=1000"]);
    expect(despesasPorCategoria(todos, "Casa").single.value, 900);
  });

  test('filtra por mês ou pelo ano inteiro', () {
    final todos = [l(despesa, 1), l(despesa, 2, data: DateTime(2026, 12, 1)), l(despesa, 3, data: DateTime(2025, 11, 1))];
    expect(doPeriodo(todos, 2026, 11).map((e) => e.centavos), [1]);
    expect(doPeriodo(todos, 2026, null).map((e) => e.centavos), [2, 1]);
  });

  test('salva e lê sem perder dados', () {
    final original = l(receita, 12345, data: DateTime(2026, 11, 5));
    final lido = Lancamento.doMapa("x", original.paraMapa());
    expect(lido.paraMapa(), original.paraMapa());
  });
}
