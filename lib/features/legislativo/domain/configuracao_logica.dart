// Logica pura da tela de configuracao do Legislativo (Casa, fonte, anos,
// alertas, briefing). Espelha components/legislativo/configuracao/** da web.

import '../data/models/casa_config_model.dart';

const esferas = ['municipal', 'estadual', 'federal', 'senado'];
const fontes = [
  'camara_federal',
  'senado',
  'sapl',
  'portal_html',
  'almg',
  'alepe',
  'alesp_xml',
  'splegis',
  'manual',
];
const receitasHtml = ['alba', 'cms_salvador'];
const posicoesBandeira = ['defende', 'combate'];

/// Tipos de alerta que podem ser ligados/desligados (sync_erro e vinculo_pl
/// sao sempre gravados).
const tiposAlertaConfiguraveis = [
  'tramitacao',
  'pauta',
  'votacao',
  'monitorado_proposicao',
  'monitorado_emenda',
];

const _rotEsfera = {
  'municipal': 'Câmara Municipal',
  'estadual': 'Assembleia Legislativa',
  'federal': 'Câmara dos Deputados',
  'senado': 'Senado Federal',
};
const _rotFonte = {
  'camara_federal': 'API da Câmara',
  'senado': 'API do Senado',
  'sapl': 'SAPL (Interlegis)',
  'portal_html': 'Portal da Casa (leitura de página)',
  'almg': 'API da ALMG (Minas Gerais)',
  'alepe': 'API da ALEPE (Pernambuco)',
  'alesp_xml': 'Dados abertos da ALESP (São Paulo)',
  'splegis': 'SPLegis (Câmara de São Paulo)',
  'manual': 'Manual',
};
const _rotReceita = {
  'alba': 'ALBA (Assembleia da Bahia)',
  'cms_salvador': 'Câmara Municipal de Salvador',
};
const _rotPosicaoBandeira = {'defende': 'Defende', 'combate': 'Combate'};

String rotuloEsfera(String v) => _rotEsfera[v] ?? v;
String rotuloFonte(String v) => _rotFonte[v] ?? v;
String rotuloReceita(String v) => _rotReceita[v] ?? v;
String rotuloPosicaoBandeira(String v) => _rotPosicaoBandeira[v] ?? v;

/// Fonte sugerida pela esfera, sem rede ("Detectar" consulta a rede).
String fonteSugerida(String esfera) => switch (esfera) {
  'federal' => 'camara_federal',
  'senado' => 'senado',
  _ => 'manual',
};

/// Anos oferecidos: do atual ate 8 anos atras, mais os ja escolhidos.
List<int> anosDisponiveis(List<int> extras, {int? hoje}) {
  final atual = hoje ?? DateTime.now().year;
  return {...List.generate(9, (i) => atual - i), ...extras}.toList()
    ..sort((a, b) => b.compareTo(a));
}

/// Sem repetidos, so anos validos, do mais novo ao mais velho.
List<int> normalizarAnos(Iterable<int> anos) =>
    anos.where((a) => a > 1900).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

/// Alterna um ano da lista.
List<int> alternarAno(List<int> anos, int ano) => normalizarAnos(
  anos.contains(ano) ? anos.where((a) => a != ano) : [...anos, ano],
);

/// Ano digitado a mao (1990..2100) ou nulo.
int? anoManualValido(String texto) {
  final n = int.tryParse(texto.trim());
  return (n != null && n >= 1990 && n <= 2100) ? n : null;
}

List<String> alternarTipoAlerta(List<String> tipos, String t) =>
    tipos.contains(t) ? tipos.where((x) => x != t).toList() : [...tipos, t];

/// Antecedencia do briefing limitada a 1..168 h (vazio -> 1).
int limitarAntecedencia(String texto) =>
    (int.tryParse(texto.trim()) ?? 1).clamp(1, 168);

/// Rascunho da Casa editado na tela (so os campos que o PUT /casa aceita).
class RascunhoCasa {
  const RascunhoCasa({
    required this.esfera,
    required this.fonte,
    this.receitaHtml,
    this.urlBase,
    this.idParlamentar,
    this.nomeParlamentar,
    this.extraParlamentar,
  });

  final String esfera;
  final String fonte;
  final String? receitaHtml;
  final String? urlBase;
  final String? idParlamentar;
  final String? nomeParlamentar;

  /// `extra` do candidato escolhido (SAPL: id para votos nominais).
  final Map<String, dynamic>? extraParlamentar;

  bool get precisaUrl => fonte == 'sapl' || fonte == 'portal_html';

  factory RascunhoCasa.de(Casa c) => RascunhoCasa(
    esfera: c.esfera,
    fonte: c.fonte,
    receitaHtml: c.receitaHtml,
    urlBase: c.urlBase,
    idParlamentar: c.idParlamentarExterno,
    nomeParlamentar: c.nomeParlamentarExterno,
  );

  RascunhoCasa copyWith({
    String? esfera,
    String? fonte,
    String? Function()? receitaHtml,
    String? Function()? urlBase,
    String? Function()? idParlamentar,
    String? Function()? nomeParlamentar,
    Map<String, dynamic>? Function()? extraParlamentar,
  }) => RascunhoCasa(
    esfera: esfera ?? this.esfera,
    fonte: fonte ?? this.fonte,
    receitaHtml: receitaHtml != null ? receitaHtml() : this.receitaHtml,
    urlBase: urlBase != null ? urlBase() : this.urlBase,
    idParlamentar: idParlamentar != null ? idParlamentar() : this.idParlamentar,
    nomeParlamentar: nomeParlamentar != null
        ? nomeParlamentar()
        : this.nomeParlamentar,
    extraParlamentar: extraParlamentar != null
        ? extraParlamentar()
        : this.extraParlamentar,
  );

  /// Troca a fonte; fora do portal_html a receita some.
  RascunhoCasa comFonte(String nova) => copyWith(
    fonte: nova,
    receitaHtml: () => nova == 'portal_html' ? receitaHtml : null,
  );

  /// Troca a esfera; com fonte manual adota a sugestao da nova esfera.
  RascunhoCasa comEsfera(String nova) => copyWith(
    esfera: nova,
    fonte: fonte == 'manual' ? fonteSugerida(nova) : fonte,
  );

  /// Aplica a sugestao do assistente de fonte; o parlamentar e' zerado se a
  /// fonte mudou.
  RascunhoCasa comSugestao(String novaEsfera, SugestaoFonte s) {
    final mesma = s.fonte == fonte;
    return RascunhoCasa(
      esfera: novaEsfera,
      fonte: s.fonte,
      receitaHtml: s.receitaHtml,
      urlBase: s.urlBase ?? (mesma ? urlBase : null),
      idParlamentar: mesma ? idParlamentar : null,
      nomeParlamentar: mesma ? nomeParlamentar : null,
      extraParlamentar: mesma ? extraParlamentar : null,
    );
  }

  bool diferenteDe(Casa original) {
    final o = RascunhoCasa.de(original);
    return o.esfera != esfera ||
        o.fonte != fonte ||
        (o.receitaHtml ?? '') != (receitaHtml ?? '') ||
        (o.urlBase ?? '') != (urlBase ?? '') ||
        (o.idParlamentar ?? '') != (idParlamentar ?? '') ||
        (o.nomeParlamentar ?? '') != (nomeParlamentar ?? '') ||
        extraParlamentar != null;
  }

  /// Corpo do PUT /casa.
  Map<String, dynamic> toCorpo() {
    String? ou(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
    final manual = fonte == 'manual';
    return {
      'esfera': esfera,
      'fonte': fonte,
      'receitaHtml': fonte == 'portal_html' ? receitaHtml : null,
      'urlBase': precisaUrl ? ou(urlBase) : null,
      'idParlamentarExterno': manual ? null : ou(idParlamentar),
      'nomeParlamentarExterno': manual ? null : ou(nomeParlamentar),
      if (extraParlamentar != null && !manual)
        'config': {'extraParlamentar': extraParlamentar},
    };
  }
}

/// Erro de validacao do rascunho antes de salvar, ou nulo.
String? validarRascunhoCasa(RascunhoCasa r) {
  final url = r.urlBase?.trim() ?? '';
  if (r.precisaUrl && url.isNotEmpty) {
    final u = Uri.tryParse(url);
    if (u == null || !(u.scheme == 'http' || u.scheme == 'https')) {
      return 'A URL base precisa começar com http:// ou https://';
    }
  }
  if (r.fonte == 'sapl' && url.isEmpty) return 'Informe a URL base do SAPL';
  return null;
}

/// Corpo do PUT /config (bandeiras sem tema valido sao descartadas).
Map<String, dynamic> corpoConfig(ConfigLegislativo c) {
  String? ou(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
  return {
    'bandeiras': [
      for (final b in c.bandeiras)
        if (b.tema.trim().length >= 2)
          {
            'tema': b.tema.trim(),
            'posicao': b.posicao,
            'descricao': ou(b.descricao),
          },
    ],
    'alertas': {
      'push': c.alertaPush,
      'whatsappParlamentar': c.alertaWhatsapp,
      'telefoneParlamentar': ou(c.telefone),
      'tipos': c.tiposAlerta,
    },
    'briefing': {
      'automatico': c.briefingAutomatico,
      'antecedenciaHoras': c.antecedenciaHoras,
      'enviarWhatsapp': c.briefingWhatsapp,
    },
    'sync': {'anos': c.anos},
  };
}

/// "Votações ✓ · Voto nominal ✗ · ..." das capacidades da fonte salva.
String resumoCapacidades(Capacidades c) {
  String m(String n, bool ok) => '$n ${ok ? '✓' : '✗'}';
  return [
    m('Votações', c.votacoes),
    m('Voto nominal', c.nominal),
    m('Sessões e pauta', c.sessoes),
    m('Busca por tema', c.tema),
  ].join(' · ');
}
