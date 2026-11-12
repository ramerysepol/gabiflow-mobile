// Validacao e montagem do corpo de POST /proposicoes (cadastro manual) e da
// confirmacao da importacao pelo link. Mesmas regras de lib/legislativo/validacao.ts.

import '../data/models/importacao_model.dart';

const tiposProposicaoMax = 10;

String normalizarTipo(String t) => t.trim().toUpperCase();

String? validarTipo(String t) =>
    RegExp(r'^[A-Z]{2,10}$').hasMatch(normalizarTipo(t))
    ? null
    : 'Use a sigla (PL, PEC, REQ, INC…), 2 a 10 letras';

String? validarNumero(String n) {
  final t = n.trim();
  if (t.isEmpty) return 'Informe o número';
  if (t.length > 20) return 'Número muito longo';
  return null;
}

String? validarAno(String a) {
  final n = int.tryParse(a.trim());
  if (n == null || n < 1900 || n > 2100) return 'Ano entre 1900 e 2100';
  return null;
}

String? validarEmenta(String e) {
  final t = e.trim();
  if (t.length < 3) return 'Informe a ementa';
  if (t.length > 5000) return 'Ementa muito longa (máx. 5000)';
  return null;
}

/// Vazio e' valido; senao precisa ser http(s) completo.
String? validarUrlOpcional(String u) {
  final t = u.trim();
  if (t.isEmpty) return null;
  if (t.length > 1000) return 'Endereço muito longo';
  final uri = Uri.tryParse(t);
  final ok =
      uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
  return ok ? null : 'Informe um endereço http(s) válido';
}

/// Para a importacao pelo link: obrigatorio e ate 2000 caracteres.
String? validarUrlImportacao(String u) {
  final t = u.trim();
  if (t.isEmpty) return 'Cole o endereço da proposição';
  if (t.length > 2000) return 'Endereço muito longo';
  return validarUrlOpcional(t);
}

/// "PL 123/2025" (tipo em maiusculas; vazio quando nao ha tipo nem numero).
String montarIdentificacao(String tipo, String numero, String ano) {
  final t = tipo.trim().toUpperCase();
  final n = numero.trim();
  final a = ano.trim();
  if (t.isEmpty && n.isEmpty) return '';
  return '$t $n${a.isEmpty ? '' : '/$a'}'.trim();
}

String? _ou(String v) => v.trim().isEmpty ? null : v.trim();

/// Primeiro erro de validacao do cadastro manual, ou nulo.
String? validarCadastroManual({
  required String tipo,
  required String numero,
  required String ano,
  required String ementa,
  String url = '',
}) =>
    validarTipo(tipo) ??
    validarNumero(numero) ??
    validarAno(ano) ??
    validarEmenta(ementa) ??
    validarUrlOpcional(url);

/// Corpo do POST /proposicoes. `dataApresentacao` em AAAA-MM-DD.
Map<String, dynamic> montarCorpoManual({
  required String tipo,
  required String numero,
  required String ano,
  required String ementa,
  required String relacao,
  String autoria = '',
  String? dataApresentacao,
  String situacao = '',
  String urlExterna = '',
}) => {
  'tipo': normalizarTipo(tipo),
  'numero': numero.trim(),
  'ano': int.parse(ano.trim()),
  'ementa': ementa.trim(),
  'autoria': _ou(autoria),
  'dataApresentacao': dataApresentacao,
  'situacao': _ou(situacao),
  'urlExterna': _ou(urlExterna),
  'relacao': relacao,
};

/// Erro da previa editada (mesmas regras da web: tipo >= 2, ementa >= 3...).
String? validarDadosImportacao(DadosImportacao d) =>
    validarTipo(d.tipo) ??
    validarNumero(d.numero) ??
    validarAno('${d.ano}') ??
    validarEmenta(d.ementa);

/// Quantas tramitacoes nao tem data (o servidor as ignora ao salvar).
int tramitacoesSemData(List<TramitacaoImportada> l) =>
    l.where((t) => t.data == null || t.data!.isEmpty).length;

/// Corpo do POST /proposicoes/importar-link/confirmar.
Map<String, dynamic> montarCorpoConfirmacao({
  required String url,
  required DadosImportacao dados,
  required String relacao,
}) => {
  'url': url,
  'relacao': relacao,
  'dados': {
    'tipo': normalizarTipo(dados.tipo),
    'numero': dados.numero.trim(),
    'ano': dados.ano,
    'ementa': dados.ementa.trim(),
    'autoria': _ou(dados.autoria ?? ''),
    'dataApresentacao': _ou(dados.dataApresentacao ?? ''),
    'situacao': _ou(dados.situacao ?? ''),
    'orgaoAtual': _ou(dados.orgaoAtual ?? ''),
    'tramitacoes': [
      for (final t in dados.tramitacoes)
        if (t.descricao.trim().isNotEmpty)
          {
            'data': (t.data == null || t.data!.isEmpty) ? null : t.data,
            'orgao': _ou(t.orgao ?? ''),
            'descricao': t.descricao.trim(),
          },
    ],
  },
};
