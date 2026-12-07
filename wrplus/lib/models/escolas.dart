// Escolas conhecidas. Outras podem ser adicionadas em Configurações.
enum Escola {
  alternativo("Colégio e Curso Alternativo", ["Colégio Alternativo", "Colégio Curso Alternativo", "Curso e Colégio Alternativo"]),
  domBosco("Colégio Dom Bosco", ["Dom Bosco"]),
  martinhoGarcez("Colégio Estadual Martinho Garcez"),
  magnus("Colégio Magnus", ["Colégio Magnos"]),
  oSaber("Colégio O Saber", ["O Saber"]),
  opcao("Colégio Opção"),
  gentilTavares("Centro de Excelência Gentil Tavares da Mota"),
  sagradoCoracao("Escola de Aplicação Sagrado Coração de Jesus"),
  aliceOliveira("Escola Municipal Alice Oliveira"),
  joaoLimaFeitosa("Escola Municipal Cônego João Lima Feitosa"),
  institutoFederal("Instituto Federal de Sergipe", ["IFS"]),
  monteiroLobato("Monteiro Lobato", ["Colégio Monteiro Lobato"]);

  const Escola(this.nome, [this.variacoes = const []]);

  final String nome;
  final List<String> variacoes;
}

// Compara nomes ignorando maiúsculas, acentos, espaços e pontuação
String chaveEscola(String nome) {
  const comAcento = "áàâãäéèêëíìîïóòôõöúùûüç";
  const semAcento = "aaaaaeeeeiiiiooooouuuuc";
  var chave = nome.toLowerCase();
  for (var i = 0; i < comAcento.length; i++) {
    chave = chave.replaceAll(comAcento[i], semAcento[i]);
  }
  return chave.replaceAll(RegExp(r'[^a-z0-9]'), "");
}

// Lista do dropdown: as do enum mais as adicionadas pelo usuário, sem repetir
List<String> escolasDisponiveis(List<String> adicionadas) {
  final porChave = <String, String>{for (final e in Escola.values) chaveEscola(e.nome): e.nome};
  for (final nome in adicionadas) {
    porChave.putIfAbsent(chaveEscola(nome), () => nome);
  }
  return porChave.values.toList()..sort((a, b) => chaveEscola(a).compareTo(chaveEscola(b)));
}

// Devolve o nome oficial; se não reconhecer, mantém o texto original
String nomeOficialEscola(String texto, [List<String> adicionadas = const []]) {
  final chave = chaveEscola(texto);
  for (final e in Escola.values) {
    if ([e.nome, ...e.variacoes].any((n) => chaveEscola(n) == chave)) return e.nome;
  }
  return adicionadas.firstWhere((n) => chaveEscola(n) == chave, orElse: () => texto.trim());
}
