import 'json_util.dart';

/// Configuracao do modulo (`GET/PUT config`).
class FinanceiroConfig {
  const FinanceiroConfig({
    this.esfera,
    this.ceapIdDeputado,
    this.ceapSyncAutomatico = false,
    this.diaFechamento = 5,
    this.alertaPercentual = 80,
    this.exigirComprovantePadrao = true,
    this.cabecalhoPrestacao,
    this.rodapePrestacao,
  });

  final String? esfera; // municipal | estadual | federal | null
  final int? ceapIdDeputado;
  final bool ceapSyncAutomatico;
  final int diaFechamento;
  final int alertaPercentual;
  final bool exigirComprovantePadrao;
  final String? cabecalhoPrestacao;
  final String? rodapePrestacao;

  bool get federal => esfera == 'federal';

  factory FinanceiroConfig.fromJson(Map<String, dynamic> j) => FinanceiroConfig(
    esfera: textoOuNulo(j['esfera']),
    ceapIdDeputado: inteiroOuNulo(j['ceapIdDeputado']),
    ceapSyncAutomatico: j['ceapSyncAutomatico'] == true,
    diaFechamento: inteiroOuNulo(j['diaFechamento']) ?? 5,
    alertaPercentual: inteiroOuNulo(j['alertaPercentual']) ?? 80,
    exigirComprovantePadrao: j['exigirComprovantePadrao'] != false,
    cabecalhoPrestacao: textoOuNulo(j['cabecalhoPrestacao']),
    rodapePrestacao: textoOuNulo(j['rodapePrestacao']),
  );

  FinanceiroConfig copiar({
    Object? esfera = _sem,
    Object? ceapIdDeputado = _sem,
    bool? ceapSyncAutomatico,
    int? diaFechamento,
    int? alertaPercentual,
    bool? exigirComprovantePadrao,
    Object? cabecalhoPrestacao = _sem,
    Object? rodapePrestacao = _sem,
  }) => FinanceiroConfig(
    esfera: identical(esfera, _sem) ? this.esfera : esfera as String?,
    ceapIdDeputado: identical(ceapIdDeputado, _sem)
        ? this.ceapIdDeputado
        : ceapIdDeputado as int?,
    ceapSyncAutomatico: ceapSyncAutomatico ?? this.ceapSyncAutomatico,
    diaFechamento: diaFechamento ?? this.diaFechamento,
    alertaPercentual: alertaPercentual ?? this.alertaPercentual,
    exigirComprovantePadrao:
        exigirComprovantePadrao ?? this.exigirComprovantePadrao,
    cabecalhoPrestacao: identical(cabecalhoPrestacao, _sem)
        ? this.cabecalhoPrestacao
        : cabecalhoPrestacao as String?,
    rodapePrestacao: identical(rodapePrestacao, _sem)
        ? this.rodapePrestacao
        : rodapePrestacao as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is FinanceiroConfig &&
      other.esfera == esfera &&
      other.ceapIdDeputado == ceapIdDeputado &&
      other.ceapSyncAutomatico == ceapSyncAutomatico &&
      other.diaFechamento == diaFechamento &&
      other.alertaPercentual == alertaPercentual &&
      other.exigirComprovantePadrao == exigirComprovantePadrao &&
      (other.cabecalhoPrestacao ?? '') == (cabecalhoPrestacao ?? '') &&
      (other.rodapePrestacao ?? '') == (rodapePrestacao ?? '');

  @override
  int get hashCode => Object.hash(
    esfera,
    ceapIdDeputado,
    ceapSyncAutomatico,
    diaFechamento,
    alertaPercentual,
    exigirComprovantePadrao,
    cabecalhoPrestacao ?? '',
    rodapePrestacao ?? '',
  );
}

const _sem = Object();

/// Linha do historico de importacoes CEAP (`GET ceap/importar`).
class ImportacaoCeap {
  const ImportacaoCeap({
    required this.id,
    required this.iniciadoEm,
    required this.registrosLidos,
    required this.criados,
    required this.conciliados,
    this.ano,
    this.mes,
    this.concluidoEm,
    this.erro,
  });

  final int id;
  final String iniciadoEm;
  final int registrosLidos;
  final int criados;
  final int conciliados;
  final int? ano;
  final int? mes;
  final String? concluidoEm;
  final String? erro;

  factory ImportacaoCeap.fromJson(Map<String, dynamic> j) => ImportacaoCeap(
    id: inteiroOuNulo(j['id']) ?? 0,
    iniciadoEm: textoOuNulo(j['iniciadoEm']) ?? '',
    registrosLidos: inteiroOuNulo(j['registrosLidos']) ?? 0,
    criados: inteiroOuNulo(j['criados']) ?? 0,
    conciliados: inteiroOuNulo(j['conciliados']) ?? 0,
    ano: inteiroOuNulo(j['ano']),
    mes: inteiroOuNulo(j['mes']),
    concluidoEm: textoOuNulo(j['concluidoEm']),
    erro: textoOuNulo(j['erro']),
  );
}

/// Resultado de `POST ceap/importar` (importacao + contadores extras).
class ResultadoImportacaoCeap {
  const ResultadoImportacaoCeap({
    required this.importacao,
    required this.existentes,
    required this.ignorados,
    required this.semRubrica,
  });

  final ImportacaoCeap importacao;
  final int existentes;
  final int ignorados;
  final int semRubrica;

  factory ResultadoImportacaoCeap.fromJson(Map<String, dynamic> j) =>
      ResultadoImportacaoCeap(
        importacao: ImportacaoCeap.fromJson(j),
        existentes: inteiroOuNulo(j['existentes']) ?? 0,
        ignorados: inteiroOuNulo(j['ignorados']) ?? 0,
        semRubrica: inteiroOuNulo(j['semRubrica']) ?? 0,
      );
}

/// Candidato da busca de deputado na API da Camara.
class DeputadoCamara {
  const DeputadoCamara({
    required this.id,
    required this.nome,
    this.partido,
    this.uf,
    this.urlFoto,
  });

  final int id;
  final String nome;
  final String? partido;
  final String? uf;
  final String? urlFoto;

  factory DeputadoCamara.fromJson(Map<String, dynamic> j) => DeputadoCamara(
    id: inteiroOuNulo(j['id']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    partido: textoOuNulo(j['siglaPartido']),
    uf: textoOuNulo(j['siglaUf']),
    urlFoto: textoOuNulo(j['urlFoto']),
  );
}

/// Sugestao da IA ao ler uma nota (`POST ia/ler-nota`).
class SugestaoNota {
  const SugestaoNota({
    this.descricao,
    this.valor,
    this.data,
    this.fornecedorNome,
    this.documento,
    this.numeroDocumento,
    this.confianca = 'media',
  });

  final String? descricao;
  final double? valor;
  final String? data; // yyyy-MM-dd
  final String? fornecedorNome;
  final String? documento; // so digitos
  final String? numeroDocumento;
  final String confianca; // alta | media | baixa

  factory SugestaoNota.fromJson(Map<String, dynamic> j) => SugestaoNota(
    descricao: textoOuNulo(j['descricao']),
    valor: numeroOuNulo(j['valor']),
    data: textoOuNulo(j['data']),
    fornecedorNome: textoOuNulo(j['fornecedorNome']),
    documento: textoOuNulo(j['documento']),
    numeroDocumento: textoOuNulo(j['numeroDocumento']),
    confianca: textoOuNulo(j['confianca']) ?? 'media',
  );
}

class ResultadoLeituraNota {
  const ResultadoLeituraNota({
    required this.suportado,
    this.motivo,
    this.sugestao,
  });
  final bool suportado;
  final String? motivo;
  final SugestaoNota? sugestao;

  factory ResultadoLeituraNota.fromJson(Map<String, dynamic> j) =>
      ResultadoLeituraNota(
        suportado: j['suportado'] != false,
        motivo: textoOuNulo(j['motivo']),
        sugestao: j['sugestao'] is Map
            ? SugestaoNota.fromJson(mapa(j['sugestao']))
            : null,
      );
}
