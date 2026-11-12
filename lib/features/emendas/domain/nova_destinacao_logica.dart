// Lógica do assistente "Nova destinação" (3 passos, igual à web): estado do
// formulário, validação por passo (espelha schemaCriarDestinacao) e corpo do
// POST /emendas/:id/destinacoes.

import '../../demands/domain/pedido_emenda_logica.dart'
    show nomePrefeitura, objetoMaximo, objetoMinimo;

class NovaDestinacaoForm {
  int? emendaId;
  String beneficiarioTipo = 'entidade';
  String beneficiarioNome = '';
  String cnpj = '';
  String? municipioIbge;
  String? municipioNome;
  String? uf;
  String bairro = '';
  String area = 'outra';
  String objeto = '';
  double? valor;
  String origem = 'gabinete';
  DateTime dataSolicitacao = DateTime.now();
  int? beneficiariosEstimados;
  int? responsavelUserId;
  String observacoes = '';
  int? demandaId;
  int? eleitorId;
  int? liderancaId;

  /// Rótulos de contexto (não vão para a API).
  String? demandaRotulo;
  String? municipeNome;
}

final _ibge7 = RegExp(r'^\d{7}$');

/// Mapa campo → mensagem para o [passo] (1 emenda, 2 beneficiário, 3 pedido).
Map<String, String> validarPasso(int passo, NovaDestinacaoForm f) {
  final e = <String, String>{};
  if (passo == 1 && f.emendaId == null) {
    e['emendaId'] = 'Escolha a emenda (envelope)';
  }
  if (passo == 2) {
    final nome = f.beneficiarioNome.trim();
    if (nome.length < 2) e['beneficiarioNome'] = 'Informe o beneficiário';
    if (nome.length > 255) e['beneficiarioNome'] = 'Máximo de 255 caracteres';
    if (f.cnpj.trim().length > 18) {
      e['cnpj'] = 'CNPJ com no máximo 18 caracteres';
    }
    if (f.beneficiarioTipo == 'municipio' &&
        !_ibge7.hasMatch(f.municipioIbge ?? '')) {
      e['municipio'] = 'Escolha o município (exige o código IBGE)';
    }
    if (f.bairro.trim().length > 120) e['bairro'] = 'Máximo de 120 caracteres';
  }
  if (passo == 3) {
    final obj = f.objeto.trim();
    if (obj.length < objetoMinimo) e['objeto'] = 'Descreva o objeto';
    if (obj.length > objetoMaximo) e['objeto'] = 'Máximo de 5000 caracteres';
    if (f.valor == null || f.valor! <= 0) {
      e['valor'] = 'Valor deve ser maior que zero';
    }
  }
  return e;
}

/// Primeiro passo com erro, ou null se tudo estiver válido.
int? primeiroPassoInvalido(NovaDestinacaoForm f) {
  for (final p in [1, 2, 3]) {
    if (validarPasso(p, f).isNotEmpty) return p;
  }
  return null;
}

/// Nome padrão ao escolher um município para beneficiário "município".
String nomeBeneficiarioMunicipio(String municipio) => nomePrefeitura(municipio);

/// True se o nome ainda é o automático (ou vazio) e pode ser trocado.
bool nomeEhAutomatico(String nome) =>
    nome.trim().isEmpty || nome.startsWith('Prefeitura');

/// True se [valor] passa do [saldo] da emenda (tolerância de meio centavo).
bool excedeSaldo(double? valor, double? saldo) =>
    valor != null && saldo != null && valor > saldo + 0.005;

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> montarCorpoNova(
  NovaDestinacaoForm f, {
  bool forcar = false,
}) {
  String? v(String s) => s.trim().isEmpty ? null : s.trim();
  final origem = f.demandaId != null && f.origem == 'gabinete'
      ? 'demanda'
      : f.origem;
  final corpo = <String, dynamic>{
    'beneficiarioTipo': f.beneficiarioTipo,
    'beneficiarioNome': f.beneficiarioNome.trim(),
    'beneficiarioCnpj': f.beneficiarioTipo == 'entidade' ? v(f.cnpj) : null,
    'municipioIbge': f.municipioIbge,
    'municipioNome': f.municipioNome,
    'uf': f.uf,
    'bairro': v(f.bairro),
    'area': f.area,
    'objeto': f.objeto.trim(),
    'valor': f.valor,
    'origem': origem,
    'demandaId': f.demandaId,
    'eleitorId': f.eleitorId,
    'liderancaId': f.liderancaId,
    'responsavelUserId': f.responsavelUserId,
    'dataSolicitacao': _iso(f.dataSolicitacao),
    'beneficiariosEstimados': f.beneficiariosEstimados,
    'observacoes': v(f.observacoes),
    if (forcar) 'forcar': true,
  };
  corpo.removeWhere((_, valor) => valor == null);
  return corpo;
}

/// Máscara de CNPJ: 00.000.000/0000-00 (até 14 dígitos).
String formatarCnpj(String texto) {
  final d = texto.replaceAll(RegExp(r'\D'), '');
  final s = d.length > 14 ? d.substring(0, 14) : d;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i == 2 || i == 5) b.write('.');
    if (i == 8) b.write('/');
    if (i == 12) b.write('-');
    b.write(s[i]);
  }
  return b.toString();
}
