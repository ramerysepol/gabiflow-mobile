import '../domain/json_ler.dart';

/// Item da lista (GET /api/ai/projetos-lei/save).
class ProjetoLeiResumo {
  const ProjetoLeiResumo({
    required this.id,
    required this.tema,
    required this.ementa,
    required this.esfera,
    required this.status,
    this.tipoProposicao,
    this.numero,
    this.recomendacao,
    this.criadoEm,
  });

  final int id;
  final String tema;
  final String ementa;
  final String esfera;
  final String status;
  final String? tipoProposicao;
  final String? numero;
  final String? recomendacao;
  final DateTime? criadoEm;

  factory ProjetoLeiResumo.fromJson(Map<String, dynamic> j) => ProjetoLeiResumo(
    id: inteiro(j['id']) ?? 0,
    tema: texto(j['tema']) ?? 'Sem título',
    ementa: texto(j['ementa']) ?? '',
    esfera: texto(j['esfera']) ?? '',
    status: texto(j['status']) ?? 'rascunho',
    tipoProposicao: texto(j['tipo_proposicao']),
    numero: texto(j['numero']),
    recomendacao: texto(j['recomendacao_ai']),
    criadoEm: dataApi(j['created_at']),
  );
}

/// Detalhe (GET /api/ai/projetos-lei/:id) — linha completa de projetos_lei.
class ProjetoLeiDetalhe {
  const ProjetoLeiDetalhe({
    required this.id,
    required this.tema,
    required this.ementa,
    required this.esfera,
    required this.status,
    this.tipoProposicao,
    this.numero,
    this.recomendacao,
    this.ideiaId,
    this.ideiaTitulo,
    this.proposicaoLegislativaId,
    this.criadoEm,
    this.projetoJson,
    this.pesquisa,
    this.analiseJuridica,
    this.analiseImpacto,
  });

  final int id;
  final String tema;
  final String ementa;
  final String esfera;
  final String status;
  final String? tipoProposicao;
  final String? numero;
  final String? recomendacao;
  final int? ideiaId;
  final String? ideiaTitulo;
  final int? proposicaoLegislativaId;
  final DateTime? criadoEm;
  final Map<String, dynamic>? projetoJson;
  final Map<String, dynamic>? pesquisa;
  final Map<String, dynamic>? analiseJuridica;
  final Map<String, dynamic>? analiseImpacto;

  factory ProjetoLeiDetalhe.fromJson(Map<String, dynamic> j) =>
      ProjetoLeiDetalhe(
        id: inteiro(j['id']) ?? 0,
        tema: texto(j['tema']) ?? 'Sem título',
        ementa: texto(j['ementa']) ?? '',
        esfera: texto(j['esfera']) ?? '',
        status: texto(j['status']) ?? 'rascunho',
        tipoProposicao: texto(j['tipo_proposicao']),
        numero: texto(j['numero']),
        recomendacao: texto(j['recomendacao_ai']),
        ideiaId: inteiro(j['ideia_legislativa_id']),
        ideiaTitulo: texto(j['ideia_titulo']),
        proposicaoLegislativaId: inteiro(j['proposicao_legislativa_id']),
        criadoEm: dataApi(j['created_at']),
        projetoJson: mapa(j['projeto_json']),
        pesquisa: mapa(j['pesquisa_json']),
        analiseJuridica: mapa(j['analise_juridica_json']),
        analiseImpacto: mapa(j['analise_impacto_json']),
      );
}

class RevisaoProjeto {
  const RevisaoProjeto({
    required this.id,
    required this.versao,
    this.motivo,
    this.criadoEm,
    this.editadoPor,
  });

  final int id;
  final int versao;
  final String? motivo;
  final DateTime? criadoEm;
  final String? editadoPor;

  factory RevisaoProjeto.fromJson(Map<String, dynamic> j) => RevisaoProjeto(
    id: inteiro(j['id']) ?? 0,
    versao: inteiro(j['versao']) ?? 0,
    motivo: texto(j['motivo']),
    criadoEm: dataApi(j['created_at']),
    editadoPor: texto(j['editado_por_nome']),
  );
}

/// Pergunta de esclarecimento (POST .../clarify).
class PerguntaEsclarecimento {
  const PerguntaEsclarecimento({
    required this.id,
    required this.pergunta,
    this.contexto,
    this.sugestao,
  });

  final String id;
  final String pergunta;
  final String? contexto;
  final String? sugestao;

  factory PerguntaEsclarecimento.fromJson(Map<String, dynamic> j) =>
      PerguntaEsclarecimento(
        id: texto(j['id']) ?? '',
        pergunta: texto(j['pergunta']) ?? '',
        contexto: texto(j['contexto']),
        sugestao: texto(j['sugestao']),
      );
}

/// Dados do formulario inicial (corpo de clarify/generate/save).
class DadosProjeto {
  const DadosProjeto({
    this.tema = '',
    this.descricao = '',
    this.esfera = 'estadual',
    this.cargo = 'deputado_estadual',
    this.contextoAdicional = '',
    this.ideiaId,
  });

  /// Ideia legislativa de origem (vinculo ao gerar/salvar).
  final int? ideiaId;
  final String tema;
  final String descricao;
  final String esfera;
  final String cargo;
  final String contextoAdicional;

  DadosProjeto copiaCom({
    String? tema,
    String? descricao,
    String? esfera,
    String? cargo,
    String? contextoAdicional,
    int? ideiaId,
  }) => DadosProjeto(
    ideiaId: ideiaId ?? this.ideiaId,
    tema: tema ?? this.tema,
    descricao: descricao ?? this.descricao,
    esfera: esfera ?? this.esfera,
    cargo: cargo ?? this.cargo,
    contextoAdicional: contextoAdicional ?? this.contextoAdicional,
  );

  bool get valido => tema.trim().isNotEmpty && descricao.trim().isNotEmpty;

  Map<String, dynamic> paraJson() => {
    'tema': tema.trim(),
    'descricao': descricao.trim(),
    'esfera': esfera,
    'cargo': cargo,
    if (contextoAdicional.trim().isNotEmpty)
      'contexto_adicional': contextoAdicional.trim(),
  };
}
