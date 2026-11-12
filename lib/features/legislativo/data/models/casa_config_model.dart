// Casa legislativa (fonte de dados) e configuracao do modulo.

import 'json_util.dart';

class Capacidades {
  const Capacidades({
    this.sessoes = false,
    this.votacoes = false,
    this.tema = false,
    this.nominal = false,
  });
  final bool sessoes;
  final bool votacoes;
  final bool tema;
  final bool nominal;

  factory Capacidades.fromJson(Map<String, dynamic> j) => Capacidades(
    sessoes: booleano(j['sessoes']),
    votacoes: booleano(j['votacoes']),
    tema: booleano(j['tema']),
    nominal: booleano(j['nominal']),
  );
}

class Casa {
  const Casa({
    required this.esfera,
    required this.fonte,
    this.nome = '',
    this.uf,
    this.municipio,
    this.receitaHtml,
    this.urlBase,
    this.idParlamentarExterno,
    this.nomeParlamentarExterno,
    this.capacidades = const Capacidades(),
  });

  final String esfera;
  final String fonte;
  final String nome;
  final String? uf;
  final String? municipio;
  final String? receitaHtml;
  final String? urlBase;
  final String? idParlamentarExterno;
  final String? nomeParlamentarExterno;
  final Capacidades capacidades;

  factory Casa.fromJson(Map<String, dynamic> j) => Casa(
    esfera: textoOu(j['esfera'], 'municipal'),
    fonte: textoOu(j['fonte'], 'manual'),
    nome: textoOu(j['nome']),
    uf: texto(j['uf']),
    municipio: texto(j['municipio']),
    receitaHtml: texto(j['receitaHtml']),
    urlBase: texto(j['urlBase']),
    idParlamentarExterno: texto(j['idParlamentarExterno']),
    nomeParlamentarExterno: texto(j['nomeParlamentarExterno']),
    capacidades: Capacidades.fromJson(mapa(j['capacidades'])),
  );
}

class SugestaoFonte {
  const SugestaoFonte({
    required this.fonte,
    this.urlBase,
    this.receitaHtml,
    this.tentativas = const [],
    this.motivo = '',
  });
  final String fonte;
  final String? urlBase;
  final String? receitaHtml;
  final List<String> tentativas;
  final String motivo;

  factory SugestaoFonte.fromJson(Map<String, dynamic> j) => SugestaoFonte(
    fonte: textoOu(j['fonte'], 'manual'),
    urlBase: texto(j['urlBase']),
    receitaHtml: texto(j['receitaHtml']),
    tentativas: listaTexto(j['tentativas']),
    motivo: textoOu(j['motivo']),
  );
}

class ResultadoTesteFonte {
  const ResultadoTesteFonte({
    required this.ok,
    required this.mensagem,
    this.amostra = const [],
  });
  final bool ok;
  final String mensagem;

  /// Pares (identificacao, ementa).
  final List<({String identificacao, String ementa})> amostra;

  factory ResultadoTesteFonte.fromJson(Map<String, dynamic> j) =>
      ResultadoTesteFonte(
        ok: booleano(j['ok']),
        mensagem: textoOu(j['mensagem']),
        amostra: listaMapas(j['amostra'])
            .map(
              (a) => (
                identificacao: textoOu(a['identificacao']),
                ementa: textoOu(a['ementa'], '—'),
              ),
            )
            .toList(),
      );
}

class Bandeira {
  const Bandeira({this.tema = '', this.posicao = 'defende', this.descricao});
  final String tema;
  final String posicao;
  final String? descricao;

  Bandeira copyWith({String? tema, String? posicao, String? descricao}) =>
      Bandeira(
        tema: tema ?? this.tema,
        posicao: posicao ?? this.posicao,
        descricao: descricao ?? this.descricao,
      );

  factory Bandeira.fromJson(Map<String, dynamic> j) => Bandeira(
    tema: textoOu(j['tema']),
    posicao: textoOu(j['posicao'], 'defende'),
    descricao: texto(j['descricao']),
  );

  @override
  bool operator ==(Object other) =>
      other is Bandeira &&
      other.tema == tema &&
      other.posicao == posicao &&
      (other.descricao ?? '') == (descricao ?? '');

  @override
  int get hashCode => Object.hash(tema, posicao, descricao ?? '');
}

/// Config do modulo (GET/PUT /config). Imutavel; a tela edita copias.
class ConfigLegislativo {
  const ConfigLegislativo({
    this.bandeiras = const [],
    this.alertaPush = true,
    this.alertaWhatsapp = false,
    this.telefone,
    this.tiposAlerta = const [],
    this.briefingAutomatico = false,
    this.antecedenciaHoras = 24,
    this.briefingWhatsapp = false,
    this.anos = const [],
  });

  final List<Bandeira> bandeiras;
  final bool alertaPush;
  final bool alertaWhatsapp;
  final String? telefone;
  final List<String> tiposAlerta;
  final bool briefingAutomatico;
  final int antecedenciaHoras;
  final bool briefingWhatsapp;
  final List<int> anos;

  ConfigLegislativo copyWith({
    List<Bandeira>? bandeiras,
    bool? alertaPush,
    bool? alertaWhatsapp,
    String? Function()? telefone,
    List<String>? tiposAlerta,
    bool? briefingAutomatico,
    int? antecedenciaHoras,
    bool? briefingWhatsapp,
    List<int>? anos,
  }) => ConfigLegislativo(
    bandeiras: bandeiras ?? this.bandeiras,
    alertaPush: alertaPush ?? this.alertaPush,
    alertaWhatsapp: alertaWhatsapp ?? this.alertaWhatsapp,
    telefone: telefone != null ? telefone() : this.telefone,
    tiposAlerta: tiposAlerta ?? this.tiposAlerta,
    briefingAutomatico: briefingAutomatico ?? this.briefingAutomatico,
    antecedenciaHoras: antecedenciaHoras ?? this.antecedenciaHoras,
    briefingWhatsapp: briefingWhatsapp ?? this.briefingWhatsapp,
    anos: anos ?? this.anos,
  );

  factory ConfigLegislativo.fromJson(Map<String, dynamic> j) {
    final a = mapa(j['alertas']);
    final b = mapa(j['briefing']);
    return ConfigLegislativo(
      bandeiras: listaMapas(j['bandeiras']).map(Bandeira.fromJson).toList(),
      alertaPush: a['push'] == null ? true : booleano(a['push']),
      alertaWhatsapp: booleano(a['whatsappParlamentar']),
      telefone: texto(a['telefoneParlamentar']),
      tiposAlerta: listaTexto(a['tipos']),
      briefingAutomatico: booleano(b['automatico']),
      antecedenciaHoras: inteiro(b['antecedenciaHoras'], 24),
      briefingWhatsapp: booleano(b['enviarWhatsapp']),
      anos:
          (mapa(j['sync'])['anos'] is List
                  ? mapa(j['sync'])['anos'] as List<Object?>
                  : const <Object?>[])
              .map((e) => inteiro(e))
              .where((e) => e > 0)
              .toList(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ConfigLegislativo &&
      _listaIgual(other.bandeiras, bandeiras) &&
      other.alertaPush == alertaPush &&
      other.alertaWhatsapp == alertaWhatsapp &&
      (other.telefone ?? '') == (telefone ?? '') &&
      _listaIgual(other.tiposAlerta, tiposAlerta) &&
      other.briefingAutomatico == briefingAutomatico &&
      other.antecedenciaHoras == antecedenciaHoras &&
      other.briefingWhatsapp == briefingWhatsapp &&
      _listaIgual(other.anos, anos);

  @override
  int get hashCode => Object.hash(
    bandeiras.length,
    alertaPush,
    alertaWhatsapp,
    telefone ?? '',
    tiposAlerta.length,
    briefingAutomatico,
    antecedenciaHoras,
    briefingWhatsapp,
    anos.length,
  );
}

bool _listaIgual<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
