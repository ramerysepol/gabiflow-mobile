import 'json_ler.dart';

/// Regras de edicao do projeto_json (mesmo formato do PATCH da web).

const List<String> _romanos = [
  'I',
  'II',
  'III',
  'IV',
  'V',
  'VI',
  'VII',
  'VIII',
  'IX',
  'X',
  'XI',
  'XII',
  'XIII',
  'XIV',
  'XV',
];

String numeroArtigo(int posicao) =>
    posicao <= 9 ? 'Art. $posicaoº' : 'Art. $posicao.';

String numeroParagrafo(int posicao) =>
    posicao <= 9 ? '§ $posicaoº' : '§ $posicao.';

/// [quantos] = incisos ja existentes; devolve o proximo numeral romano.
String proximoInciso(int quantos) =>
    quantos < _romanos.length ? _romanos[quantos] : '${quantos + 1}';

/// Erro de validacao antes de enviar (o servidor valida de novo com zod).
String? validarProjetoCompleto(Map<String, dynamic> p) {
  if ((texto(p['ementa']) ?? '').isEmpty) return 'Informe a ementa.';
  final artigos = listaMapas(p['artigos']);
  if (artigos.isEmpty) return 'O projeto precisa de ao menos um artigo.';
  for (final a in artigos) {
    if ((texto(a['caput']) ?? '').isEmpty) {
      return '${texto(a['numero']) ?? 'Artigo'} está sem texto.';
    }
  }
  return null;
}

String? validarProposicaoLeve(Map<String, dynamic> p) {
  if ((texto(p['ementa']) ?? '').length < 3) return 'Ementa muito curta.';
  if ((texto(p['corpo']) ?? '').length < 10)
    return 'Corpo do texto muito curto.';
  return null;
}

/// Corpo do PATCH com SÓ o que mudou. Mandar `projeto_json` sem mudança faz o
/// servidor gravar uma revisão e re-renderizar o HTML à toa; número vazio vira
/// null (limpa). Mapa vazio = nada a salvar.
Map<String, dynamic> corpoAtualizacao({
  required String tema,
  required String numero,
  required Map<String, dynamic> projetoJson,
  String? motivo,
  String? temaOriginal,
  String? numeroOriginal,
  bool projetoJsonAlterado = true,
}) {
  final novoNumero = numero.trim().isEmpty ? null : numero.trim();
  final numeroAntes = (numeroOriginal ?? '').trim().isEmpty
      ? null
      : numeroOriginal!.trim();
  return {
    if (temaOriginal == null || tema.trim() != temaOriginal.trim())
      'tema': tema.trim(),
    if (novoNumero != numeroAntes) 'numero': novoNumero,
    if (projetoJsonAlterado) 'projeto_json': projetoJson,
    if (projetoJsonAlterado && motivo != null && motivo.trim().isNotEmpty)
      'motivo': motivo.trim(),
  };
}
