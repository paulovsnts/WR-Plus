import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../widgets/marca.dart';
import 'matriculas.dart';

class GeradorFicha {
  
  static Future<void> gerarPDF(Map<String, dynamic> dados) async {
    final pdf = pw.Document();
    
    // Extraindo dados
    final aluno = dados['aluno'] ?? {};
    final filiacao = dados['filiacao'] ?? {};
    final resp = dados['responsavel'] ?? {};
    final end = dados['endereco'] ?? {};
    final curso = dados['curso'] ?? {};
    
    // Foto (Tenta carregar se existir)
    pw.ImageProvider? fotoAluno;
    if (aluno['foto_url'] != null && aluno['foto_url'].toString().isNotEmpty) {
      try {
        fotoAluno = await networkImage(aluno['foto_url']);
      } catch (e) {
        fotoAluno = null; // Se falhar, fica sem foto
      }
    }

    final String dataHoje = DateFormat("dd/MM/yyyy").format(DateTime.now());
    final logo = pw.MemoryImage((await rootBundle.load(caminhoLogo)).buffer.asUint8List());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(30), // Margem menor para caber tudo
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // --- CABEÇALHO ---
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Image(logo, height: 45),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text("FICHA DE MATRÍCULA ${anoLetivoDe(dados)}", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                      pw.Text("Emissão: $dataHoje", style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                    ]
                  )
                ]
              ),
              pw.Divider(thickness: 2, color: PdfColors.orange),
              pw.SizedBox(height: 10),

              // --- DADOS DO ALUNO ---
              _tituloSecao("DADOS DO ALUNO"),
              pw.Container(
                decoration: _boxDecoration(),
                padding: pw.EdgeInsets.all(10),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Área da Foto
                    pw.Container(
                      width: 70, height: 90,
                      decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400), color: PdfColors.grey100),
                      child: fotoAluno != null 
                        ? pw.Image(fotoAluno, fit: pw.BoxFit.cover)
                        : pw.Center(child: pw.Text("FOTO", style: pw.TextStyle(fontSize: 8, color: PdfColors.grey))),
                    ),
                    pw.SizedBox(width: 15),
                    // Campos
                    pw.Expanded(
                      child: pw.Column(
                        children: [
                          _linhaCampo("Nome Completo:", aluno['nome']),
                          pw.SizedBox(height: 5),
                          pw.Row(children: [
                            pw.Expanded(child: _campo("Nascimento:", aluno['nascimento'])),
                            pw.Expanded(child: _campo("Idade:", aluno['idade'])),
                            pw.Expanded(child: _campo("Sexo:", aluno['sexo'])),
                          ]),
                          pw.SizedBox(height: 5),
                          pw.Row(children: [
                            pw.Expanded(child: _campo("Escola:", aluno['escola'])),
                            pw.Expanded(child: _campo("Série:", aluno['serie'])),
                            pw.Expanded(child: _campo("Período:", aluno['periodo'])),
                          ]),
                        ]
                      )
                    )
                  ]
                )
              ),
              
              pw.SizedBox(height: 10),

              // --- FILIAÇÃO ---
              _tituloSecao("FILIAÇÃO"),
              pw.Container(
                decoration: _boxDecoration(),
                padding: pw.EdgeInsets.all(10),
                child: pw.Column(
                  children: [
                    pw.Row(children: [
                      pw.Expanded(flex: 2, child: _campo("Mãe:", filiacao['mae_nome'])),
                      pw.Expanded(child: _campo("Profissão:", filiacao['mae_prof'])),
                      pw.Expanded(child: _campo("Tel:", filiacao['mae_tel'])),
                    ]),
                    pw.SizedBox(height: 5),
                    pw.Divider(color: PdfColors.grey300),
                    pw.SizedBox(height: 5),
                    pw.Row(children: [
                      pw.Expanded(flex: 2, child: _campo("Pai:", filiacao['pai_nome'])),
                      pw.Expanded(child: _campo("Profissão:", filiacao['pai_prof'])),
                      pw.Expanded(child: _campo("Tel:", filiacao['pai_tel'])),
                    ]),
                  ]
                )
              ),

              pw.SizedBox(height: 10),

              // --- RESPONSÁVEL E ENDEREÇO ---
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Coluna Responsável
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _tituloSecao("RESPONSÁVEL FINANCEIRO"),
                        pw.Container(
                          height: 80, // Altura fixa para alinhar
                          decoration: _boxDecoration(),
                          padding: pw.EdgeInsets.all(8),
                          child: pw.Column(
                            children: [
                              _linhaCampo("Nome:", resp['nome']),
                              pw.SizedBox(height: 5),
                              pw.Row(children: [
                                pw.Expanded(child: _campo("CPF:", resp['cpf'])),
                                pw.Expanded(child: _campo("RG:", resp['rg'])),
                              ]),
                            ]
                          )
                        )
                      ]
                    )
                  ),
                  pw.SizedBox(width: 10),
                  // Coluna Endereço
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _tituloSecao("ENDEREÇO RESIDENCIAL"),
                        pw.Container(
                          height: 80,
                          decoration: _boxDecoration(),
                          padding: pw.EdgeInsets.all(8),
                          child: pw.Column(
                            children: [
                               _linhaCampo("Logradouro:", "${end['logradouro']}, ${end['bairro']}"),
                               pw.SizedBox(height: 5),
                               pw.Row(children: [
                                 pw.Expanded(child: _campo("Cidade:", "${end['cidade']}/${end['uf']}")),
                                 pw.Expanded(child: _campo("CEP:", end['cep'])),
                               ]),
                            ]
                          )
                        )
                      ]
                    )
                  ),
                ]
              ),

              pw.SizedBox(height: 10),

              // --- DADOS DO CURSO (CONTRATADO) ---
              _tituloSecao("PLANO CONTRATADO"),
              pw.Container(
                decoration: _boxDecoration(),
                padding: pw.EdgeInsets.all(10),
                child: pw.Row(
                  children: [
                    pw.Expanded(flex: 2, child: _campo("Dias da Semana:", (curso['dias'] as List?)?.join(", ") ?? "-")),
                    pw.Expanded(child: _campo("Horário:", curso['horario'])),
                    pw.Expanded(child: _campo("Duração:", curso['duracao'])),
                    pw.Expanded(child: _campo("Valor:", curso['valor'])),
                    pw.Expanded(child: _campo("Vencimento:", curso['dia_vencimento'] == null ? "-" : "Dia ${curso['dia_vencimento']}")),
                  ]
                )
              ),

              pw.SizedBox(height: 10),

              // --- OBSERVAÇÕES ---
              _tituloSecao("OBSERVAÇÕES"),
              pw.Container(
                width: double.infinity,
                height: 40,
                decoration: _boxDecoration(),
                padding: pw.EdgeInsets.all(8),
                child: pw.Text(dados['observacoes'] ?? "", style: pw.TextStyle(fontSize: 10))
              ),

              pw.Spacer(), // Empurra as assinaturas para o final da folha

              // --- ASSINATURAS ---
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Container(width: 180, height: 1, color: PdfColors.black),
                      pw.SizedBox(height: 5),
                      pw.Text("WR+ Educacional", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    ]
                  ),
                  pw.Column(
                    children: [
                      pw.Container(width: 180, height: 1, color: PdfColors.black),
                      pw.SizedBox(height: 5),
                      pw.Text("Responsável Legal", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                      pw.Text("CPF: ${resp['cpf']}", style: pw.TextStyle(fontSize: 8)),
                    ]
                  ),
                ]
              ),
              
              pw.SizedBox(height: 20),
              pw.Center(child: pw.Text("Declaro que as informações acima são verdadeiras.", style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic))),
            ]
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Ficha_${aluno['nome']}.pdf',
    );
  }

  // --- Helpers de Estilo ---
  static pw.Widget _tituloSecao(String texto) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 2),
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      color: PdfColors.orange100,
      width: double.infinity,
      child: pw.Text(texto, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.orange900))
    );
  }

  static pw.BoxDecoration _boxDecoration() {
    return pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
      borderRadius: pw.BorderRadius.circular(4),
    );
  }

  static pw.Widget _campo(String label, String? value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.Text(value ?? "-", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
      ]
    );
  }

  static pw.Widget _linhaCampo(String label, String? value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.SizedBox(width: 4),
        pw.Text(value ?? "-", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
      ]
    );
  }
}