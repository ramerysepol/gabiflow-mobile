import '../../../../core/utils/texto.dart';
import '../../../electoral_data/data/services/secoes_xlsx_abas.dart'
    show AbaXlsx, ColunaXlsx;
import '../models/transferencia_models.dart';

export '../../../electoral_data/data/services/secoes_xlsx_abas.dart'
    show AbaXlsx, ColunaXlsx;

const _rotuloAfinidade = {'alta': 'Alta', 'media': 'Média', 'baixa': 'Baixa'};

List<ColunaXlsx> _colunasApoiador(int anoApoio) => [
  const ColunaXlsx('Nome de urna', 30),
  const ColunaXlsx('Cargo', 18),
  const ColunaXlsx('Partido', 12),
  const ColunaXlsx('Número', 10),
  ColunaXlsx('Votos em $anoApoio', 16),
  const ColunaXlsx('Resultado', 18),
];

List<Object?> _linhaApoiador(ApoiadorModel a) => [
  a.nomeUrna,
  a.cargo,
  a.partido,
  a.numero,
  a.votosTotal,
  a.resultado.isEmpty ? null : a.resultado,
];

/// Monta as abas Resumo, Apoiadores e Sugestões (espelha export-excel.ts da
/// web). A aba Sugestões só existe quando há sugestões.
/// Valores das células: int, double, String ou null.
List<AbaXlsx> montarAbasTransferencia({
  required String nomeCandidato,
  required String cargo,
  required int ano,
  required int anoApoio,
  required String uf,
  required String municipio,
  required List<ApoiadorModel> selecionados,
  required List<SugestaoApoiadorModel>? sugestoes,
}) {
  final totalVotos = selecionados.fold<int>(0, (s, a) => s + a.votosTotal);

  final resumo = AbaXlsx(
    'Resumo',
    const [ColunaXlsx('Campo', 34), ColunaXlsx('Valor', 50)],
    [
      ['Candidato', '$nomeCandidato · $cargo'],
      ['Eleição analisada', ano],
      ['Eleição de apoio', anoApoio],
      ['Análise', 'Transferência de votos $anoApoio → $ano'],
      ['UF', uf],
      [
        'Município',
        municipio.trim().isEmpty ? 'O da candidatura' : municipio.trim(),
      ],
      ['Apoiadores selecionados', selecionados.length],
      ['Total de votos dos apoiadores', totalVotos],
      [
        'Sugestões da IA geradas',
        sugestoes == null ? 'Não geradas' : sugestoes.length,
      ],
    ],
  );

  final apoiadores = AbaXlsx(
    'Apoiadores',
    _colunasApoiador(anoApoio),
    selecionados.map(_linhaApoiador).toList(),
    linhaTotais: ['Total', '', '', '', totalVotos, ''],
  );

  final abas = [resumo, apoiadores];

  if (sugestoes != null && sugestoes.isNotEmpty) {
    abas.add(
      AbaXlsx(
        'Sugestões',
        [
          const ColunaXlsx('Afinidade', 12),
          const ColunaXlsx('Score', 10),
          ..._colunasApoiador(anoApoio),
        ],
        sugestoes
            .map(
              (s) => <Object?>[
                _rotuloAfinidade[s.afinidade] ?? s.afinidade,
                s.score,
                ..._linhaApoiador(s.apoiador),
              ],
            )
            .toList(),
      ),
    );
  }
  return abas;
}

/// `transferencia-votos-SLUG-APOIO-ANO.xlsx`.
String nomeArquivoTransferencia(String candidato, int anoApoio, int ano) {
  final slug = semAcento(candidato)
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return 'transferencia-votos-${slug.isEmpty ? 'relatorio' : slug}-$anoApoio-$ano.xlsx';
}
