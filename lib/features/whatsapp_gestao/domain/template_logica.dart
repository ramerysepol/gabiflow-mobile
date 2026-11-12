// Templates da Meta: leitura da lista, filtros e montagem do corpo enviado
// para aprovacao (espelha app/dashboard/whatsapp/templates/page.tsx e a
// funcao prepareComponents da rota /templates/meta/submit).
import 'dart:convert';

class TemplateMeta {
  const TemplateMeta({
    this.id,
    required this.nome,
    required this.metaNome,
    required this.categoria,
    required this.status,
    required this.idioma,
    this.motivoRejeicao,
    this.componentes = const [],
    this.textoCorpo = '',
  });

  final int? id;
  final String nome;
  final String? metaNome;
  final String categoria;
  final String status;
  final String idioma;
  final String? motivoRejeicao;
  final List<Map<String, dynamic>> componentes;
  final String textoCorpo;

  /// Nome usado para excluir na Meta (a web envia id + nome).
  String get nomeParaExcluir => metaNome ?? nome;

  Map<String, dynamic>? componente(String tipo) {
    for (final c in componentes) {
      if (c['type'] == tipo) return c;
    }
    return null;
  }

  factory TemplateMeta.fromJson(Map<String, dynamic> j) {
    dynamic comps = j['meta_components'] ?? j['components'];
    if (comps is String) {
      try {
        comps = jsonDecode(comps);
      } catch (_) {
        comps = null;
      }
    }
    final lista = comps is List
        ? [
            for (final c in comps)
              if (c is Map) c.cast<String, dynamic>(),
          ]
        : <Map<String, dynamic>>[];
    final corpo = lista.where((c) => c['type'] == 'BODY').firstOrNull;
    final nome = (j['nome'] ?? j['meta_template_name'] ?? '').toString();
    return TemplateMeta(
      id: int.tryParse('${j['id']}'),
      nome: nome,
      metaNome: j['meta_template_name']?.toString(),
      categoria: (j['meta_category'] ?? j['categoria'] ?? 'UTILITY').toString(),
      status: (j['meta_status'] ?? 'LOCAL_ONLY').toString(),
      idioma: (j['meta_language'] ?? j['language'] ?? 'pt_BR').toString(),
      motivoRejeicao: j['meta_rejection_reason']?.toString(),
      componentes: lista,
      textoCorpo: (corpo?['text'] ?? j['texto_template'] ?? '').toString(),
    );
  }
}

const List<(String?, String)> filtrosTemplate = [
  (null, 'Todos'),
  ('APPROVED', 'Aprovados'),
  ('PENDING', 'Pendentes'),
  ('REJECTED', 'Rejeitados'),
];

List<TemplateMeta> filtrarTemplates(List<TemplateMeta> l, String? status) =>
    status == null ? l : l.where((t) => t.status == status).toList();

String rotuloStatusTemplate(String s) => switch (s) {
  'APPROVED' => 'Aprovado',
  'PENDING' => 'Pendente',
  'REJECTED' => 'Rejeitado',
  'NOT_FOUND' => 'Não encontrado',
  _ => 'Apenas local',
};

String rotuloCategoriaTemplate(String c) => switch (c.toUpperCase()) {
  'UTILITY' => 'Utilidade',
  'MARKETING' => 'Marketing',
  'AUTHENTICATION' => 'Autenticação',
  _ => c,
};

const List<(String, String)> categoriasTemplate = [
  ('UTILITY', 'Utilidade'),
  ('MARKETING', 'Marketing'),
  ('AUTHENTICATION', 'Autenticação'),
];

const List<(String, String)> idiomasTemplate = [
  ('pt_BR', 'Português (BR)'),
  ('en_US', 'English (US)'),
  ('es_ES', 'Español'),
];

const List<(String, String)> formatosCabecalho = [
  ('NONE', 'Nenhum'),
  ('TEXT', 'Texto'),
  ('IMAGE', 'Imagem'),
  ('VIDEO', 'Vídeo'),
  ('DOCUMENT', 'Documento (PDF)'),
];

/// Resultado de POST /templates/meta/sync.
String resumoSincronizacao(Map<String, dynamic> data) {
  final r = data['syncResults'];
  if (r is Map) {
    return 'Sincronização concluída: ${r['updated'] ?? 0} atualizados, '
        '${r['unchanged'] ?? 0} sem mudanças';
  }
  return 'Sincronização concluída';
}

// ── Rascunho do formulario ───────────────────────────────────────────────

class BotaoTemplate {
  const BotaoTemplate({
    this.tipo = 'QUICK_REPLY',
    this.texto = '',
    this.valor = '',
    this.exemplo = '',
  });
  final String tipo; // QUICK_REPLY | URL | PHONE_NUMBER
  final String texto;
  final String valor; // url ou telefone
  final String exemplo; // exemplo de {{1}} da URL

  BotaoTemplate copiar({
    String? tipo,
    String? texto,
    String? valor,
    String? exemplo,
  }) => BotaoTemplate(
    tipo: tipo ?? this.tipo,
    texto: texto ?? this.texto,
    valor: valor ?? this.valor,
    exemplo: exemplo ?? this.exemplo,
  );
}

/// Variaveis {{n}} distintas, em ordem numerica ({{1}}, {{2}}...).
List<String> variaveisDoTexto(String texto) {
  final achadas = RegExp(
    r'\{\{(\d+)\}\}',
  ).allMatches(texto).map((m) => m.group(0)!).toSet().toList();
  achadas.sort(
    (a, b) => int.parse(
      a.replaceAll(RegExp(r'[{}]'), ''),
    ).compareTo(int.parse(b.replaceAll(RegExp(r'[{}]'), ''))),
  );
  return achadas;
}

/// Proxima variavel a inserir: {{quantidade+1}} (mesma regra da web).
String proximaVariavel(String corpo) =>
    '{{${RegExp(r'\{\{\d+\}\}').allMatches(corpo).length + 1}}}';

final _nomeValido = RegExp(r'^[a-z0-9_]+$');

/// "Meu Template 1" -> "meu_template_1" (ajuda a digitar o nome).
String sugerirNomeTemplate(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  var r = s.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    r = r.replaceAll(de[i], para[i]);
  }
  return r
      .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}

class RascunhoTemplate {
  const RascunhoTemplate({
    this.nome = '',
    this.categoria = 'UTILITY',
    this.idioma = 'pt_BR',
    this.formatoCabecalho = 'NONE',
    this.textoCabecalho = '',
    this.corpo = '',
    this.rodape = '',
    this.botoes = const [],
    this.exemplos = const {},
    this.exemplosCabecalho = const {},
  });

  final String nome;
  final String categoria;
  final String idioma;
  final String formatoCabecalho;
  final String textoCabecalho;
  final String corpo;
  final String rodape;
  final List<BotaoTemplate> botoes;

  /// Exemplos das variaveis do CORPO (chave "{{n}}").
  final Map<String, String> exemplos;

  /// Exemplos das variaveis do CABECALHO de texto (chave "{{n}}"): ficam
  /// separados porque corpo e cabecalho tem, cada um, o seu {{1}}.
  final Map<String, String> exemplosCabecalho;

  bool get cabecalhoMidia =>
      const ['IMAGE', 'VIDEO', 'DOCUMENT'].contains(formatoCabecalho);

  RascunhoTemplate copiar({
    String? nome,
    String? categoria,
    String? idioma,
    String? formatoCabecalho,
    String? textoCabecalho,
    String? corpo,
    String? rodape,
    List<BotaoTemplate>? botoes,
    Map<String, String>? exemplos,
    Map<String, String>? exemplosCabecalho,
  }) => RascunhoTemplate(
    nome: nome ?? this.nome,
    categoria: categoria ?? this.categoria,
    idioma: idioma ?? this.idioma,
    formatoCabecalho: formatoCabecalho ?? this.formatoCabecalho,
    textoCabecalho: textoCabecalho ?? this.textoCabecalho,
    corpo: corpo ?? this.corpo,
    rodape: rodape ?? this.rodape,
    botoes: botoes ?? this.botoes,
    exemplos: exemplos ?? this.exemplos,
    exemplosCabecalho: exemplosCabecalho ?? this.exemplosCabecalho,
  );

  /// Variaveis do CORPO (vao em `example.body_text`).
  List<String> get variaveis => variaveisDoTexto(corpo);

  /// Variaveis do cabecalho de texto (vao em `example.header_text`).
  List<String> get variaveisCabecalho =>
      formatoCabecalho == 'TEXT' ? variaveisDoTexto(textoCabecalho) : const [];

  /// Primeira etapa (mesmas regras de handleNextStep). null = ok.
  String? validarEtapa1() {
    if (nome.isEmpty) return 'Nome do template é obrigatório';
    if (!_nomeValido.hasMatch(nome)) {
      return 'Nome deve conter apenas letras minúsculas, números e underscore';
    }
    if (corpo.trim().isEmpty) return 'Adicione o texto do corpo da mensagem';
    if (formatoCabecalho == 'TEXT' && textoCabecalho.trim().isEmpty) {
      return 'Digite o texto do cabeçalho ou escolha "Nenhum"';
    }
    if (variaveisCabecalho.length > 1 ||
        (variaveisCabecalho.isNotEmpty &&
            variaveisCabecalho.first != '{{1}}')) {
      return 'O cabeçalho aceita no máximo uma variável, {{1}}';
    }
    return validarBotoes();
  }

  /// Limites da Meta: 10 botoes, 2 links, 1 ligacao, 25 caracteres no texto.
  String? validarBotoes() {
    if (botoes.length > 10) return 'Máximo de 10 botões';
    if (botoes.where((b) => b.tipo == 'URL').length > 2) {
      return 'Máximo de 2 botões de link';
    }
    if (botoes.where((b) => b.tipo == 'PHONE_NUMBER').length > 1) {
      return 'Apenas 1 botão de ligação';
    }
    for (final b in botoes) {
      if (b.texto.trim().isEmpty) return 'Todo botão precisa de texto';
      if (b.tipo == 'URL' && b.valor.trim().length < 10) {
        return 'O botão "${b.texto}" precisa de uma URL válida';
      }
      if (b.tipo == 'PHONE_NUMBER' &&
          b.valor.replaceAll(RegExp(r'[^\d]'), '').length < 10) {
        return 'O botão "${b.texto}" precisa de telefone com código do país';
      }
      if (b.tipo == 'URL' &&
          b.valor.contains('{{1}}') &&
          b.exemplo.trim().isEmpty) {
        return 'O botão "${b.texto}" precisa de um exemplo para {{1}}';
      }
    }
    return null;
  }

  /// Segunda etapa: todo {{n}} precisa de exemplo (a Meta recusa sem).
  String? validarExemplos() {
    for (final v in variaveis) {
      if ((exemplos[v] ?? '').trim().isEmpty) return 'Preencha o exemplo de $v';
    }
    for (final v in variaveisCabecalho) {
      if ((exemplosCabecalho[v] ?? '').trim().isEmpty) {
        return 'Preencha o exemplo de $v do cabeçalho';
      }
    }
    return null;
  }

  /// Corpo de POST /templates/meta/submit.
  Map<String, dynamic> corpoEnvio({String? handleCabecalho}) {
    final vars = variaveis;
    return {
      'name': nome,
      'category': categoria,
      'language': idioma,
      'components': [
        if (formatoCabecalho != 'NONE')
          {
            'type': 'HEADER',
            'format': formatoCabecalho,
            if (formatoCabecalho == 'TEXT') 'text': textoCabecalho,
            if (variaveisCabecalho.isNotEmpty)
              'example': {
                'header_text': [
                  for (final v in variaveisCabecalho)
                    exemplosCabecalho[v] ?? 'Exemplo $v',
                ],
              },
            if (cabecalhoMidia && handleCabecalho != null)
              'example': {
                'header_handle': [handleCabecalho],
              },
          },
        {
          'type': 'BODY',
          'text': corpo,
          if (vars.isNotEmpty)
            'example': {
              'body_text': [
                [for (final v in vars) exemplos[v] ?? 'Exemplo $v'],
              ],
            },
        },
        if (rodape.trim().isNotEmpty) {'type': 'FOOTER', 'text': rodape},
        if (botoes.isNotEmpty)
          {
            'type': 'BUTTONS',
            'buttons': [
              for (final b in botoes)
                {
                  'type': b.tipo,
                  'text': b.texto,
                  if (b.tipo == 'URL') 'url': b.valor,
                  if (b.tipo == 'URL' && b.exemplo.isNotEmpty)
                    'example': [b.exemplo],
                  if (b.tipo == 'PHONE_NUMBER') 'phone_number': b.valor,
                },
            ],
          },
      ],
    };
  }
}

/// Pre-visualizacao com os exemplos no lugar das variaveis.
String previaTexto(String texto, Map<String, String> exemplos) {
  var r = texto;
  exemplos.forEach((v, e) {
    if (e.isNotEmpty) r = r.replaceAll(v, e);
  });
  return r;
}

/// MIME do arquivo do cabecalho a partir da extensao (null = nao aceito).
String? mimeCabecalho(String formato, String nomeArquivo) {
  final ext = nomeArquivo.split('.').last.toLowerCase();
  return switch ((formato, ext)) {
    ('IMAGE', 'jpg' || 'jpeg') => 'image/jpeg',
    ('IMAGE', 'png') => 'image/png',
    ('VIDEO', 'mp4') => 'video/mp4',
    ('VIDEO', '3gp') => 'video/3gpp',
    ('DOCUMENT', 'pdf') => 'application/pdf',
    _ => null,
  };
}

/// Limite de upload por formato (bytes) — igual ao da rota.
int limiteMidiaCabecalho(String formato) => switch (formato) {
  'IMAGE' => 5 * 1024 * 1024,
  'VIDEO' => 16 * 1024 * 1024,
  _ => 100 * 1024 * 1024,
};

// ── Analise de risco (POST /api/whatsapp/analyze-template) ───────────────

class FatorRisco {
  const FatorRisco(this.titulo, this.descricao, this.impacto, this.sugestao);
  final String titulo;
  final String descricao;
  final String impacto;
  final String? sugestao;
}

class AnaliseRisco {
  const AnaliseRisco({
    required this.categoriaPedida,
    required this.categoriaPrevista,
    required this.pontuacao,
    required this.nivel,
    required this.fatores,
    required this.positivos,
    required this.sugestoes,
    required this.resumo,
    required this.probAprovacao,
  });

  final String categoriaPedida;
  final String categoriaPrevista;
  final int pontuacao;
  final String nivel; // low | medium | high | certain
  final List<FatorRisco> fatores;
  final List<FatorRisco> positivos;
  final List<String> sugestoes;
  final String resumo;
  final int probAprovacao;

  bool get serReclassificado => categoriaPrevista != categoriaPedida;

  static List<FatorRisco> _fatores(dynamic l) => l is List
      ? [
          for (final f in l)
            if (f is Map)
              FatorRisco(
                '${f['factor'] ?? ''}',
                '${f['description'] ?? ''}',
                '${f['impact'] ?? 'low'}',
                f['suggestion']?.toString(),
              ),
        ]
      : const [];

  factory AnaliseRisco.fromJson(Map<String, dynamic> j) => AnaliseRisco(
    categoriaPedida: '${j['requestedCategory'] ?? ''}',
    categoriaPrevista: '${j['predictedCategory'] ?? ''}',
    pontuacao: (num.tryParse('${j['riskScore']}') ?? 0).round(),
    nivel: '${j['riskLevel'] ?? 'low'}',
    fatores: _fatores(j['riskFactors']),
    positivos: _fatores(j['positiveFactors']),
    sugestoes: j['suggestions'] is List
        ? [for (final s in (j['suggestions'] as List)) '$s']
        : const [],
    resumo: '${j['summary'] ?? ''}',
    probAprovacao: (num.tryParse('${j['approvalProbability']}') ?? 0).round(),
  );
}

String rotuloNivelRisco(String n) => switch (n) {
  'low' => 'Baixo',
  'medium' => 'Médio',
  'high' => 'Alto',
  'certain' => 'Certo',
  _ => n,
};
