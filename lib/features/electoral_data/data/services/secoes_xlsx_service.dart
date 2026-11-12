import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/comparativo_bairro_model.dart';
import 'secoes_xlsx_abas.dart';

/// Gera o relatório de seções (A×B) em .xlsx e abre o share sheet.
/// Abas: Resumo, Por zona, Seções (espelha export-excel.ts da web).
class SecoesXlsxService {
  const SecoesXlsxService._();

  static Future<void> compartilhar({
    required SecoesComparativoModel m,
    required String municipio,
    required String bairro,
    required int ano,
    required String estado,
    String? zona,
  }) async {
    final abas = montarAbasSecoes(
      m: m,
      bairro: bairro,
      municipio: municipio,
      ano: ano,
      zonaFiltrada: zona,
    );
    final bytes = _gerarBytes(abas);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${nomeArquivoSecoes(bairro, ano)}');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([
      XFile(
        file.path,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      ),
    ], subject: 'Seções — $bairro ($municipio · $estado $ano)');
  }

  static List<int> _gerarBytes(List<AbaXlsx> abas) {
    final excel = Excel.createExcel();
    final negrito = CellStyle(bold: true);
    for (final aba in abas) {
      final sheet = excel[aba.nome];
      for (var c = 0; c < aba.colunas.length; c++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0),
        );
        cell.value = TextCellValue(aba.colunas[c].titulo);
        cell.cellStyle = negrito;
        sheet.setColumnWidth(c, aba.colunas[c].largura);
      }
      for (var r = 0; r < aba.linhas.length; r++) {
        _escreverLinha(sheet, r + 1, aba.linhas[r], null);
      }
      if (aba.linhaTotais != null) {
        _escreverLinha(sheet, aba.linhas.length + 1, aba.linhaTotais!, negrito);
      }
    }
    excel.delete('Sheet1');
    excel.setDefaultSheet(abas.first.nome);
    final bytes = excel.encode();
    if (bytes == null) throw Exception('Falha ao gerar o arquivo Excel');
    return bytes;
  }

  static void _escreverLinha(
    Sheet sheet,
    int linha,
    List<Object?> valores,
    CellStyle? estilo,
  ) {
    for (var c = 0; c < valores.length; c++) {
      final v = valores[c];
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: linha),
      );
      cell.value = v is int
          ? IntCellValue(v)
          : TextCellValue(v?.toString() ?? '');
      if (estilo != null) cell.cellStyle = estilo;
    }
  }
}
