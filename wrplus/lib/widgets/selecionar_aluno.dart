import 'package:flutter/material.dart';
import '../services/matriculas.dart';
import '../theme/tema.dart';
import 'esqueleto.dart';

// Busca um aluno inativo do ano anterior para a rematrícula
class SelecionarAluno extends StatefulWidget {
  const SelecionarAluno({super.key, required this.ano});

  final int ano;

  @override
  State<SelecionarAluno> createState() => _SelecionarAlunoState();
}

class _SelecionarAlunoState extends State<SelecionarAluno> {
  late final _matriculas = observarMatriculas();
  String _busca = "";

  @override
  Widget build(BuildContext context) {
    final anterior = widget.ano - 1;
    return AlertDialog(
      title: Text("Alunos de $anterior"),
      content: SizedBox(
        width: 500,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(hintText: "Pesquisar por nome...", prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _busca = v.toLowerCase()),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<List<Matricula>>(
                stream: _matriculas,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const ErroCarregamento();
                  if (!snapshot.hasData) return const Column(children: [Esqueleto(altura: 48), SizedBox(height: 8), Esqueleto(altura: 48)]);

                  final alunos = candidatosRematricula(snapshot.data!, widget.ano).where((m) => m.nome.toLowerCase().contains(_busca)).toList();
                  if (alunos.isEmpty) {
                    return Center(
                      child: Text(
                        "Nenhum aluno disponível.\nAparecem aqui os inativos de $anterior ainda sem matrícula em ${widget.ano}.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Cores.textoSuave),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: alunos.length,
                    itemBuilder: (context, i) {
                      final m = alunos[i];
                      return ListTile(
                        title: Text(m.nome),
                        subtitle: Text("${m.aluno['serie'] ?? '-'} | ${m.observacaoStatus ?? 'Arquivado'}"),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pop(context, m),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar"))],
    );
  }
}
