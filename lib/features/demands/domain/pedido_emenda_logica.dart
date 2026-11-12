// Lógica pura do "Pedido de emenda" a partir de uma demanda: rótulos vindos do
// vocabulário da web (lib/emendas/tipos.ts), pré-preenchimento, máscara de
// moeda, validação (espelha schemaCriarDestinacao) e montagem do corpo.

const rotuloBeneficiario = {
  'municipio': 'Município (prefeitura)',
  'entidade': 'Entidade',
  'orgao': 'Órgão público',
};
const rotuloArea = {
  'saude': 'Saúde',
  'educacao': 'Educação',
  'infraestrutura': 'Infraestrutura',
  'assistencia_social': 'Assistência social',
  'cultura': 'Cultura',
  'esporte': 'Esporte',
  'seguranca': 'Segurança',
  'agricultura': 'Agricultura',
  'meio_ambiente': 'Meio ambiente',
  'outra': 'Outra',
};
const rotuloOrigem = {
  'demanda': 'Demanda',
  'lideranca': 'Liderança',
  'entidade': 'Entidade',
  'gabinete': 'Gabinete',
  'portal': 'Portal público',
};
const rotuloStatusDestinacao = {
  'solicitada': 'Solicitada',
  'indicada': 'Indicada',
  'empenhada': 'Empenhada',
  'liquidada': 'Liquidada',
  'paga': 'Paga',
  'executada': 'Executada',
  'prestacao_contas': 'Prestação de contas',
  'cancelada': 'Cancelada',
};

String rotulo(Map<String, String> mapa, String chave) => mapa[chave] ?? chave;

const objetoMinimo = 3;
const objetoMaximo = 5000;
const _resumoMaximo = 400;

/// Estado editável do formulário (valor em reais; nulo = não informado).
class PedidoEmendaForm {
  int? emendaId;
  String beneficiarioTipo;
  String beneficiarioNome;
  String cnpj;
  String? municipioIbge;
  String? municipioNome;
  String? uf;
  String bairro;
  String area;
  String objeto;
  double? valor;
  String origem;
  DateTime dataSolicitacao;
  int? beneficiariosEstimados;
  String observacoes;
  final int demandaId;
  final int? eleitorId;

  PedidoEmendaForm({
    this.emendaId,
    this.beneficiarioTipo = 'entidade',
    this.beneficiarioNome = '',
    this.cnpj = '',
    this.municipioIbge,
    this.municipioNome,
    this.uf,
    this.bairro = '',
    this.area = 'outra',
    this.objeto = '',
    this.valor,
    this.origem = 'demanda',
    DateTime? dataSolicitacao,
    this.beneficiariosEstimados,
    this.observacoes = '',
    required this.demandaId,
    this.eleitorId,
  }) : dataSolicitacao = dataSolicitacao ?? DateTime.now();
}

/// Título + descrição resumida (corta em palavra, máx. ~400 caracteres).
String montarObjeto(String titulo, String descricao) {
  final t = titulo.trim();
  final d = descricao.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (d.isEmpty) return t;
  var resumo = d;
  if (resumo.length > _resumoMaximo) {
    final corte = resumo.substring(0, _resumoMaximo);
    final espaco = corte.lastIndexOf(' ');
    resumo = '${espaco > 200 ? corte.substring(0, espaco) : corte}…';
  }
  return t.isEmpty ? resumo : '$t — $resumo';
}

/// Área da demanda (vocabulário da Mesa) → área da emenda, quando coincidem.
String areaDaDemanda(String? area) {
  final a = (area ?? '').toLowerCase();
  if (rotuloArea.containsKey(a)) return a;
  if (a.contains('saude') || a.contains('saúde')) return 'saude';
  if (a.contains('educa')) return 'educacao';
  if (a.contains('infra') || a.contains('obra')) return 'infraestrutura';
  if (a.contains('assist')) return 'assistencia_social';
  return 'outra';
}

PedidoEmendaForm preencherPedido({
  required int demandaId,
  required String titulo,
  required String descricao,
  String? area,
  int? eleitorId,
  String? municipeNome,
  String? bairro,
  DateTime? hoje,
}) {
  return PedidoEmendaForm(
    demandaId: demandaId,
    eleitorId: eleitorId,
    beneficiarioNome: (municipeNome ?? '').trim(),
    bairro: (bairro ?? '').trim(),
    area: areaDaDemanda(area),
    objeto: montarObjeto(titulo, descricao),
    dataSolicitacao: hoje,
  );
}

// ── Moeda ───────────────────────────────────────────────────────────────────

/// "R$ 1.234,56" a partir de centavos.
String formatarCentavos(int centavos) {
  final inteiro = (centavos ~/ 100).toString();
  final comPontos = inteiro.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final cents = (centavos % 100).toString().padLeft(2, '0');
  return 'R\$ $comPontos,$cents';
}

String formatarReais(double v) => formatarCentavos((v * 100).round());

/// Digita só números e a máscara vira centavos: "12345" → 123,45.
double? valorDeTexto(String texto) {
  final d = texto.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return null;
  return int.parse(d) / 100;
}

// ── Validação (espelha schemaCriarDestinacao) ───────────────────────────────

final _ibge7 = RegExp(r'^\d{7}$');

/// Mapa campo → mensagem; vazio = válido.
Map<String, String> validarPedido(PedidoEmendaForm f) {
  final e = <String, String>{};
  if (f.emendaId == null) e['emendaId'] = 'Escolha a emenda (envelope)';
  final nome = f.beneficiarioNome.trim();
  if (nome.length < 2) e['beneficiarioNome'] = 'Informe o beneficiário';
  if (nome.length > 255) e['beneficiarioNome'] = 'Máximo de 255 caracteres';
  if (f.cnpj.trim().length > 18) e['cnpj'] = 'CNPJ com no máximo 18 caracteres';
  if (f.beneficiarioTipo == 'municipio' &&
      !_ibge7.hasMatch(f.municipioIbge ?? '')) {
    e['municipio'] = 'Escolha o município (exige o código IBGE)';
  }
  final obj = f.objeto.trim();
  if (obj.length < objetoMinimo) e['objeto'] = 'Descreva o objeto';
  if (obj.length > objetoMaximo) e['objeto'] = 'Máximo de 5000 caracteres';
  if (f.valor == null || f.valor! <= 0) {
    e['valor'] = 'Valor deve ser maior que zero';
  }
  if (f.bairro.trim().length > 120) e['bairro'] = 'Máximo de 120 caracteres';
  if (f.beneficiariosEstimados != null && f.beneficiariosEstimados! < 0) {
    e['beneficiarios'] = 'Não pode ser negativo';
  }
  return e;
}

String _dataIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Corpo do POST (só chaves preenchidas). [forcar] aceita exceder o saldo.
Map<String, dynamic> montarCorpoPedido(
  PedidoEmendaForm f, {
  bool forcar = false,
}) {
  String? v(String s) => s.trim().isEmpty ? null : s.trim();
  final body = <String, dynamic>{
    'beneficiarioTipo': f.beneficiarioTipo,
    'beneficiarioNome': f.beneficiarioNome.trim(),
    'beneficiarioCnpj': f.beneficiarioTipo == 'municipio' ? null : v(f.cnpj),
    'municipioIbge': f.municipioIbge,
    'municipioNome': f.municipioNome,
    'uf': f.uf,
    'bairro': v(f.bairro),
    'area': f.area,
    'objeto': f.objeto.trim(),
    'valor': f.valor,
    'origem': f.origem,
    'demandaId': f.demandaId,
    'eleitorId': f.eleitorId,
    'dataSolicitacao': _dataIso(f.dataSolicitacao),
    'beneficiariosEstimados': f.beneficiariosEstimados,
    'observacoes': v(f.observacoes),
    if (forcar) 'forcar': true,
  };
  body.removeWhere((_, valor) => valor == null);
  return body;
}

/// Nome sugerido ao escolher o município para um beneficiário "município".
String nomePrefeitura(String municipio) => 'Prefeitura Municipal de $municipio';
