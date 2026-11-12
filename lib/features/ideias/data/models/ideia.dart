// Ideia legislativa (linha de /api/ai/ideias). Sem dados simulados: tudo vem
// da API e campos ausentes ficam nulos.

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
String? _txt(Object? v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class Ideia {
  final int id;
  final String titulo;
  final String? descricao;
  final String? tema;
  final String esfera;
  final String? tipoProposicao;
  final String? seloRisco; // verde | amarelo | vermelho
  final String? recomendacaoMotor;
  final String status;
  final int votosPositivos;
  final int votosNegativos;
  final int? meuVoto; // 1, -1 ou null
  final int? projetoLeiId;
  final String? projetoTipo;
  final String? criadoPorNome;
  final DateTime? criadoEm;

  const Ideia({
    required this.id,
    required this.titulo,
    required this.esfera,
    required this.status,
    this.descricao,
    this.tema,
    this.tipoProposicao,
    this.seloRisco,
    this.recomendacaoMotor,
    this.votosPositivos = 0,
    this.votosNegativos = 0,
    this.meuVoto,
    this.projetoLeiId,
    this.projetoTipo,
    this.criadoPorNome,
    this.criadoEm,
  });

  factory Ideia.fromJson(Map<String, dynamic> j) => Ideia(
    id: _int(j['id']),
    titulo: _txt(j['titulo']) ?? '(sem título)',
    descricao: _txt(j['descricao']),
    tema: _txt(j['tema']),
    esfera: _txt(j['esfera']) ?? 'municipal',
    tipoProposicao: _txt(j['tipo_proposicao']),
    seloRisco: _txt(j['selo_risco']),
    recomendacaoMotor: _txt(j['recomendacao_motor']),
    status: _txt(j['status']) ?? 'rascunho',
    votosPositivos: _int(j['votos_positivos']),
    votosNegativos: _int(j['votos_negativos']),
    meuVoto: j['meu_voto'] == null ? null : _int(j['meu_voto']),
    projetoLeiId: j['projeto_lei_id'] == null
        ? null
        : _int(j['projeto_lei_id']),
    projetoTipo: _txt(j['projeto_tipo']),
    criadoPorNome: _txt(j['criado_por_nome']),
    criadoEm: DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal(),
  );

  Ideia comVotos(int pos, int neg, int? meu) => Ideia(
    id: id,
    titulo: titulo,
    esfera: esfera,
    status: status,
    descricao: descricao,
    tema: tema,
    tipoProposicao: tipoProposicao,
    seloRisco: seloRisco,
    recomendacaoMotor: recomendacaoMotor,
    votosPositivos: pos,
    votosNegativos: neg,
    meuVoto: meu,
    projetoLeiId: projetoLeiId,
    projetoTipo: projetoTipo,
    criadoPorNome: criadoPorNome,
    criadoEm: criadoEm,
  );

  bool get bloqueadaPeloMotor => recomendacaoMotor == 'bloquear';
  bool get editavel =>
      const ['rascunho', 'analisada', 'aprovada'].contains(status);
  bool get excluivel => status == 'rascunho' || status == 'arquivada';
}
