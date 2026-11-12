// Configurações de Emendas, importações e candidato do TSE.

import '../../../../core/formatacao/data_hora.dart';
import 'leitura.dart';

class PrazoPadrao {
  String tipo;
  String descricao;
  int mes;
  int dia;
  int alertarDias;
  PrazoPadrao({
    this.tipo = 'indicacao',
    this.descricao = '',
    this.mes = 12,
    this.dia = 31,
    this.alertarDias = 15,
  });

  factory PrazoPadrao.fromJson(Map<String, dynamic> j) => PrazoPadrao(
    tipo: txt(j['tipo']).isEmpty ? 'outro' : txt(j['tipo']),
    descricao: txt(j['descricao']),
    mes: inteiro(j['mes']),
    dia: inteiro(j['dia']),
    alertarDias: j['alertarDias'] == null ? 7 : inteiro(j['alertarDias']),
  );

  PrazoPadrao copia() => PrazoPadrao(
    tipo: tipo,
    descricao: descricao,
    mes: mes,
    dia: dia,
    alertarDias: alertarDias,
  );
}

class ConfigEmendas {
  final String? autorNomeFonte;
  final bool chaveConfigurada;
  final bool syncAutomatico;
  final bool avisarMunicipe;
  final Map<String, String> mensagensAviso;
  final List<PrazoPadrao> prazosPadrao;
  final String? textoPaginaPublica;

  const ConfigEmendas({
    this.autorNomeFonte,
    this.chaveConfigurada = false,
    this.syncAutomatico = true,
    this.avisarMunicipe = true,
    this.mensagensAviso = const {},
    this.prazosPadrao = const [],
    this.textoPaginaPublica,
  });

  factory ConfigEmendas.fromJson(Map<String, dynamic> j) {
    final m = mapaN(j['mensagensAviso']) ?? const {};
    return ConfigEmendas(
      autorNomeFonte: txtN(j['autorNomeFonte']),
      chaveConfigurada: booleano(j['chaveConfigurada']),
      syncAutomatico: j['syncAutomatico'] == null
          ? true
          : booleano(j['syncAutomatico']),
      avisarMunicipe: j['avisarMunicipe'] == null
          ? true
          : booleano(j['avisarMunicipe']),
      mensagensAviso: {
        for (final k in m.keys)
          if (m[k] != null) k: m[k].toString(),
      },
      prazosPadrao: listaMapas(
        j['prazosPadrao'],
      ).map(PrazoPadrao.fromJson).toList(),
      textoPaginaPublica: txtN(j['textoPaginaPublica']),
    );
  }
}

class ImportacaoEmendas {
  final int id;
  final int? ano;
  final DateTime? iniciadoEm;
  final DateTime? concluidoEm;
  final int registrosLidos;
  final int destinacoesNovas;
  final int destinacoesAtualizadas;
  final String? erro;
  final bool manual;

  const ImportacaoEmendas({
    required this.id,
    this.ano,
    this.iniciadoEm,
    this.concluidoEm,
    this.registrosLidos = 0,
    this.destinacoesNovas = 0,
    this.destinacoesAtualizadas = 0,
    this.erro,
    this.manual = false,
  });

  factory ImportacaoEmendas.fromJson(Map<String, dynamic> j) =>
      ImportacaoEmendas(
        id: inteiro(j['id']),
        ano: inteiroN(j['ano']),
        iniciadoEm: lerData(j['iniciadoEm']),
        concluidoEm: lerData(j['concluidoEm']),
        registrosLidos: inteiro(j['registrosLidos']),
        destinacoesNovas: inteiro(j['destinacoesNovas']),
        destinacoesAtualizadas: inteiro(j['destinacoesAtualizadas']),
        erro: txtN(j['erro']),
        manual: j['userId'] != null,
      );
}

class CandidatoTse {
  final String sequencial;
  final String nome;
  final String? nomeUrna;
  final String? numero;
  final String? partido;
  final String cargo;
  final int ano;
  final String uf;
  final int votos;

  const CandidatoTse({
    required this.sequencial,
    required this.nome,
    this.nomeUrna,
    this.numero,
    this.partido,
    required this.cargo,
    required this.ano,
    required this.uf,
    required this.votos,
  });

  factory CandidatoTse.fromJson(Map<String, dynamic> j) => CandidatoTse(
    sequencial: txt(j['sequencial']),
    nome: txt(j['nome']),
    nomeUrna: txtN(j['nome_urna']),
    numero: txtN(j['numero']),
    partido: txtN(j['sigla_partido']),
    cargo: txt(j['cargo']),
    ano: inteiro(j['ano']),
    uf: txt(j['uf']),
    votos: inteiro(j['votos']),
  );
}
