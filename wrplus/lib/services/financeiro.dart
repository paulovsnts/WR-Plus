import 'package:cloud_firestore/cloud_firestore.dart';

const origens = ["Reforço Escolar", "Casa"];
const receita = "Receita";
const despesa = "Despesa";

const categoriasPadrao = {
  receita: ["Mensalidades Reforço", "Matrículas", "Outras receitas"],
  despesa: ["Colaborador", "Água", "Luz", "Internet", "Aluguel", "Outras despesas"],
};

class Lancamento {
  const Lancamento({this.id, required this.data, required this.origem, required this.tipo, required this.categoria, this.descricao = "", required this.centavos, this.mensalidade});

  final String? id;
  final DateTime data;
  final String origem;
  final String tipo;
  final String categoria;
  final String descricao;
  // Guardado em centavos para as somas não terem erro de arredondamento
  final int centavos;
  // Preenchido quando a receita foi gerada por uma mensalidade paga
  final String? mensalidade;

  bool get ehReceita => tipo == receita;

  factory Lancamento.doMapa(String id, Map<String, dynamic> m) => Lancamento(
        id: id,
        data: DateTime.tryParse(m['data'] ?? "") ?? DateTime(2000),
        origem: m['origem'] ?? origens.first,
        tipo: m['tipo'] ?? despesa,
        categoria: m['categoria'] ?? "",
        descricao: m['descricao'] ?? "",
        centavos: (m['centavos'] as num?)?.toInt() ?? 0,
        mensalidade: m['mensalidade'],
      );

  Map<String, dynamic> paraMapa() => {
        'data': data.toIso8601String().substring(0, 10),
        'origem': origem,
        'tipo': tipo,
        'categoria': categoria,
        'descricao': descricao,
        'centavos': centavos,
        if (mensalidade != null) 'mensalidade': mensalidade,
      };
}

class Totais {
  int receitas = 0;
  int despesas = 0;
  int get saldo => receitas - despesas;

  void somar(Lancamento l) => l.ehReceita ? receitas += l.centavos : despesas += l.centavos;
}

Totais totaisDe(Iterable<Lancamento> lancamentos) {
  final totais = Totais();
  lancamentos.forEach(totais.somar);
  return totais;
}

// Despesas de uma origem, da maior para a menor
List<MapEntry<String, int>> despesasPorCategoria(Iterable<Lancamento> lancamentos, String origem) {
  final soma = <String, int>{};
  for (final l in lancamentos.where((l) => l.origem == origem && !l.ehReceita)) {
    soma[l.categoria] = (soma[l.categoria] ?? 0) + l.centavos;
  }
  return soma.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

// mes == null considera o ano inteiro
List<Lancamento> doPeriodo(Iterable<Lancamento> lancamentos, int ano, int? mes) {
  return lancamentos.where((l) => l.data.year == ano && (mes == null || l.data.month == mes)).toList()
    ..sort((a, b) => b.data.compareTo(a.data));
}

CollectionReference<Map<String, dynamic>> _colecao() => FirebaseFirestore.instance.collection('lancamentos');

// Pode ser trocada para exibir dados fictícios sem acessar o banco
Stream<List<Lancamento>> Function() observarLancamentos =
    () => _colecao().snapshots().map((s) => s.docs.map((d) => Lancamento.doMapa(d.id, d.data())).toList());

Future<void> salvarLancamento(Lancamento l) => l.id == null ? _colecao().add(l.paraMapa()) : _colecao().doc(l.id).set(l.paraMapa());

Future<void> excluirLancamento(String id) => _colecao().doc(id).delete();
