import '../models/escolas.dart';
import 'matriculas.dart';

class Aluno {
  const Aluno(this.nome, [this.detalhe = ""]);

  final String nome;
  final String detalhe;
}

class Comparativo {
  final novos = <Aluno>[]; // nunca tinham sido matriculados
  final reativados = <Aluno>[]; // voltaram de um ano anterior
  final naoVoltaram = <Aluno>[]; // estavam no ano anterior e não têm matrícula neste
  final mudaramEscola = <Aluno>[];
  final desistiram = <Aluno>[]; // arquivados no meio do ano

  int alunosAntes = 0;
  int alunosAgora = 0;

  // Mensalidade somada, em centavos
  int mensalidadeAntes = 0;
  int mensalidadeAgora = 0;

  // As três parcelas somam a diferença entre os dois anos
  int ganhoEntradas = 0;
  int perdaSaidas = 0;
  int ajusteMantidos = 0;
}

// Conta para o ano quem está ativo ou terminou o ano letivo
bool _ficou(Matricula m) => m.ativa || m.observacaoStatus == motivoConclusao;

int _centavos(Matricula m) => (m.mensalidade * 100).round();

// Agrupa as matrículas por ano e por aluno. Quem foi cadastrado de novo, sem
// usar a rematrícula, é reconhecido pelo nome e data de nascimento.
Map<int, Map<String, Matricula>> _porAnoEAluno(List<Matricula> todas) {
  final porPessoa = <String, String>{};
  final anos = <int, Map<String, Matricula>>{};
  for (final m in [...todas]..sort((a, b) => a.anoLetivo.compareTo(b.anoLetivo))) {
    final nascimento = m.aluno['nascimento']?.toString() ?? "";
    final pessoa = m.nome.isEmpty || nascimento.isEmpty ? null : "${chaveEscola(m.nome)}|$nascimento";
    final chave = m.dados['aluno_id']?.toString() ?? porPessoa[pessoa] ?? m.id;
    if (pessoa != null) porPessoa[pessoa] = chave;

    final doAno = anos.putIfAbsent(m.anoLetivo, () => {});
    // Com registro repetido no mesmo ano, vale o que continua valendo
    if (doAno[chave] == null || !_ficou(doAno[chave]!)) doAno[chave] = m;
  }
  return anos;
}

Comparativo comparar(List<Matricula> todas, int ano) {
  final anos = _porAnoEAluno(todas);
  final antes = anos[ano - 1] ?? {};
  final agora = anos[ano] ?? {};
  final jaEstudaram = {for (final e in anos.entries) if (e.key < ano) ...e.value.keys};
  final r = Comparativo();

  agora.forEach((chave, m) {
    if (!jaEstudaram.contains(chave)) {
      r.novos.add(Aluno(m.nome));
    } else {
      r.reativados.add(Aluno(m.nome));
    }
    if (!_ficou(m)) r.desistiram.add(Aluno(m.nome));

    final anterior = antes[chave];
    if (anterior != null) {
      final de = nomeOficialEscola(anterior.aluno['escola']?.toString() ?? "");
      final para = nomeOficialEscola(m.aluno['escola']?.toString() ?? "");
      if (de.isNotEmpty && para.isNotEmpty && chaveEscola(de) != chaveEscola(para)) {
        r.mudaramEscola.add(Aluno(m.nome, "De $de para $para"));
      }
    }
  });
  antes.forEach((chave, m) {
    if (!agora.containsKey(chave)) r.naoVoltaram.add(Aluno(m.nome));
  });

  final baseAntes = {for (final e in antes.entries) if (_ficou(e.value)) e.key: _centavos(e.value)};
  final baseAgora = {for (final e in agora.entries) if (_ficou(e.value)) e.key: _centavos(e.value)};
  r.alunosAntes = baseAntes.length;
  r.alunosAgora = baseAgora.length;
  baseAgora.forEach((chave, valor) {
    r.mensalidadeAgora += valor;
    if (baseAntes.containsKey(chave)) {
      r.ajusteMantidos += valor - baseAntes[chave]!;
    } else {
      r.ganhoEntradas += valor;
    }
  });
  baseAntes.forEach((chave, valor) {
    r.mensalidadeAntes += valor;
    if (!baseAgora.containsKey(chave)) r.perdaSaidas += valor;
  });

  for (final lista in [r.novos, r.reativados, r.naoVoltaram, r.mudaramEscola, r.desistiram]) {
    lista.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
  }
  return r;
}
