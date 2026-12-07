import 'package:flutter_test/flutter_test.dart';
import 'package:wrplus/models/escolas.dart';
import 'package:wrplus/services/matriculas.dart';

Matricula matricula(String id, {int? ano, String status = 'Inativo', String? alunoId, String nome = 'A'}) => Matricula(id, {
      'status': status,
      'aluno': {'nome': nome},
      if (ano != null) 'ano_letivo': ano,
      if (alunoId != null) 'aluno_id': alunoId,
    });

void main() {
  test('registro antigo sem ano pertence a 2026', () {
    expect(matricula('1').anoLetivo, 2026);
  });

  test('em dezembro de 2026 as abas já incluem 2027', () {
    expect(anosLetivos(const [], hoje: DateTime(2026, 12, 7)), [2026, 2027]);
  });

  test('rematrícula oferece só inativos do ano anterior ainda não rematriculados', () {
    final todas = [
      matricula('livre', nome: 'Bia'),
      matricula('ativo', status: 'Ativo'),
      matricula('jaFeito'),
      matricula('novo2027', ano: 2027, status: 'Ativo', alunoId: 'jaFeito'),
    ];
    expect(candidatosRematricula(todas, 2027).map((m) => m.id), ['livre']);
  });

  test('reconhece as formas já digitadas da mesma escola', () {
    for (final texto in ['Colegio Opção', 'colégio opçaõ', ' Colégio  Opção ']) {
      expect(nomeOficialEscola(texto), 'Colégio Opção');
    }
    expect(nomeOficialEscola('Escola De Aplica Ção Sagrado Coração De Jesus'), Escola.sagradoCoracao.nome);
    expect(nomeOficialEscola('Curso E Colégio Alternativo'), Escola.alternativo.nome);
    expect(nomeOficialEscola('Escola Desconhecida'), 'Escola Desconhecida');
  });

  test('todas as escolas informadas pela escola estão na lista', () {
    expect(
      escolasDisponiveis(const []),
      unorderedEquals([
        'Colégio e Curso Alternativo',
        'Colégio Magnus',
        'Colégio Dom Bosco',
        'Colégio O Saber',
        'Instituto Federal de Sergipe',
        'Monteiro Lobato',
        'Escola de Aplicação Sagrado Coração de Jesus',
        'Colégio Opção',
        'Centro de Excelência Gentil Tavares da Mota',
        'Colégio Estadual Martinho Garcez',
        'Escola Municipal Alice Oliveira',
        'Escola Municipal Cônego João Lima Feitosa',
      ]),
    );
  });

  test('lista de escolas não repete nomes adicionados', () {
    final lista = escolasDisponiveis(['colegio opcao', 'Colégio Novo']);
    expect(lista.length, Escola.values.length + 1);
    expect(lista, contains('Colégio Novo'));
  });

  test('sugere a série seguinte', () {
    expect(proximaSerie('5º Ano Fund.'), '6º Ano Fund.');
    expect(proximaSerie('3º Ano Médio'), '3º Ano Médio');
    expect(proximaSerie(null), null);
  });
}
