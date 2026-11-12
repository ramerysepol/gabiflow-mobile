import '../../domain/comparativo_logica.dart';
import '../models/comparativo_bairro_model.dart';
import '../../../../core/utils/texto.dart';

/// Coluna de uma aba (título, largura em caracteres, se é numérica).
class ColunaXlsx {
  final String titulo;
  final double largura;
  const ColunaXlsx(this.titulo, this.largura);
}

/// Aba em formato neutro (sem dependência do pacote excel) — facilita testes.
/// Valores das células: int, String ou null.
class AbaXlsx {
  final String nome;
  final List<ColunaXlsx> colunas;
  final List<List<Object?>> linhas;
  final List<Object?>? linhaTotais;
  const AbaXlsx(this.nome, this.colunas, this.linhas, {this.linhaTotais});
}

Object _numOuTexto(String s) => int.tryParse(s) ?? s;

String _descricao(CandidatoResumoModel c) =>
    '${c.nomeUrna} · ${c.partido} ${c.numero} · ${c.cargo}';

/// Monta as abas "Resumo", "Por zona" e "Seções" (espelha export-excel.ts da web).
List<AbaXlsx> montarAbasSecoes({
  required SecoesComparativoModel m,
  required String bairro,
  required String municipio,
  required int ano,
  String? zonaFiltrada,
}) {
  final a = m.a.nomeUrna;
  final b = m.b.nomeUrna;

  final resumo = AbaXlsx(
    'Resumo',
    const [ColunaXlsx('Campo', 34), ColunaXlsx('Valor', 55)],
    [
      ['Candidato A', _descricao(m.a)],
      ['Candidato B', _descricao(m.b)],
      ['Bairro', bairro],
      if (zonaFiltrada != null && zonaFiltrada.isNotEmpty)
        ['Zona filtrada', zonaFiltrada],
      ['Município', municipio],
      ['Ano da eleição', ano],
      ['Votos de $a no bairro', m.totalVotosA],
      ['Votos de $b no bairro', m.totalVotosB],
      ['Seções no bairro', m.totalSecoes],
      ['Seções em que ambos pontuaram', m.secoesComAmbos],
      ['Seções só com votos de $a (A)', m.secoesSoA],
      ['Seções só com votos de $b (B)', m.secoesSoB],
      ['Seções sem voto de nenhum', m.secoesSemNenhum],
    ],
  );

  final zonas = agruparPorZona(m.secoes);
  final porZona = AbaXlsx(
    'Por zona',
    [
      const ColunaXlsx('Zona', 8),
      const ColunaXlsx('Seções', 10),
      ColunaXlsx('Votos $a', 18),
      ColunaXlsx('Votos $b', 18),
      const ColunaXlsx('Diferença (A-B)', 16),
      const ColunaXlsx('Seções só A', 14),
      const ColunaXlsx('Seções só B', 14),
      const ColunaXlsx('Seções com ambos', 18),
      const ColunaXlsx('Seções sem nenhum', 18),
    ],
    [
      for (final z in zonas)
        [
          _numOuTexto(z.zona),
          z.qtdSecoes,
          z.votosA,
          z.votosB,
          z.diferenca,
          z.soA,
          z.soB,
          z.ambos,
          z.nenhum,
        ],
    ],
    linhaTotais: [
      'Total',
      m.totalSecoes,
      m.totalVotosA,
      m.totalVotosB,
      m.totalVotosA - m.totalVotosB,
      m.secoesSoA,
      m.secoesSoB,
      m.secoesComAmbos,
      m.secoesSemNenhum,
    ],
  );

  final secoes = AbaXlsx(
    'Seções',
    [
      const ColunaXlsx('Zona', 8),
      const ColunaXlsx('Seção', 8),
      const ColunaXlsx('Local de votação', 42),
      const ColunaXlsx('Endereço', 42),
      ColunaXlsx('Votos $a', 18),
      ColunaXlsx('Votos $b', 18),
      const ColunaXlsx('Diferença (A-B)', 16),
    ],
    [
      for (final s in m.secoes)
        [
          _numOuTexto(s.zona),
          _numOuTexto(s.secao),
          s.local,
          s.endereco,
          s.votosA,
          s.votosB,
          s.diferenca,
        ],
    ],
    linhaTotais: [
      'Total',
      '',
      '',
      '',
      m.totalVotosA,
      m.totalVotosB,
      m.totalVotosA - m.totalVotosB,
    ],
  );

  return [resumo, porZona, secoes];
}

/// Nome do arquivo: `comparativo-bairro-SLUG-ANO.xlsx`.
String nomeArquivoSecoes(String bairro, int ano) {
  final slug = semAcento(
    bairro,
  ).replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return 'comparativo-bairro-${slug.isEmpty ? 'bairro' : slug}-$ano.xlsx';
}
