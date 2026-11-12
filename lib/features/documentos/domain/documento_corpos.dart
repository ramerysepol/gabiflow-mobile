// Corpos das chamadas de geração, gravação e edição do documento avulso.

import 'documento_vocab.dart';

/// Campos do formulário de novo documento (os mesmos da web).
class FormDocumento {
  const FormDocumento({
    this.tipo = 'oficio',
    this.assunto = '',
    this.destinatarioNome = '',
    this.destinatarioCargo = '',
    this.destinatarioInstituicao = '',
    this.tratamento = tratamentoPadrao,
    this.finalidade = '',
    this.prazo = '',
    this.tom = 'formal',
    this.detalhes = '',
    this.informacoesExtras = '',
  });

  final String tipo,
      assunto,
      destinatarioNome,
      destinatarioCargo,
      destinatarioInstituicao,
      tratamento,
      finalidade,
      prazo,
      tom,
      detalhes,
      informacoesExtras;
}

/// Erros por campo (vazio = ok). A web exige tipo e assunto.
Map<String, String> validarForm(FormDocumento f) {
  final e = <String, String>{};
  if (!tiposCriacao.containsKey(f.tipo)) e['tipo'] = 'Escolha o tipo';
  if (f.assunto.trim().length < 3) e['assunto'] = 'Informe o assunto';
  return e;
}

/// Corpo de POST /api/mobile/documents/gerar, sem exigir demanda.
Map<String, dynamic> corpoGerar(
  FormDocumento f, {
  int? eleitorId,
  int? demandaId,
}) {
  final m = <String, dynamic>{
    'type': f.tipo,
    'subject': f.assunto.trim(),
    'tone': f.tom,
  };
  void put(String k, String v) {
    if (v.trim().isNotEmpty) m[k] = v.trim();
  }

  put('recipientName', f.destinatarioNome);
  put('recipientPosition', f.destinatarioCargo);
  put('recipientInstitution', f.destinatarioInstituicao);
  put('recipientAddressing', f.tratamento);
  put('purpose', f.finalidade);
  put('deadline', f.prazo);
  put('aiContext', f.detalhes);
  put('additionalInfo', f.informacoesExtras);
  if (eleitorId != null) m['constituentId'] = eleitorId;
  if (demandaId != null) m['demandId'] = demandaId;
  return m;
}

/// Corpo de POST /api/mobile/documents (documento avulso: sem `fromDemand`).
Map<String, dynamic> corpoSalvarAvulso({
  required String tipo,
  required String titulo,
  required String assunto,
  required String conteudo,
  required String html,
  required String numero,
  String? destinatario,
  String? instituicao,
  int? eleitorId,
  int? demandaId,
}) => {
  'tipo': tipo,
  'titulo': titulo.trim().isEmpty ? assunto.trim() : titulo.trim(),
  'conteudo': conteudo,
  'htmlContent': html,
  if (numero.isNotEmpty) 'numero_documento': numero,
  'subject': assunto.trim(),
  if ((destinatario ?? '').trim().isNotEmpty)
    'recipientName': destinatario!.trim(),
  if ((instituicao ?? '').trim().isNotEmpty)
    'recipientOrganization': instituicao!.trim(),
  if (eleitorId != null) 'eleitor_id': eleitorId,
  if (demandaId != null) 'demandId': demandaId,
};

String _esc(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

/// HTML simples (um <p> por parágrafo) para manter `html_content` coerente
/// com o texto editado; sem isso a web continuaria exibindo o HTML antigo.
String htmlDeTexto(String texto) {
  final ps = texto
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty);
  return ps.map((p) => '<p>${_esc(p).replaceAll('\n', '<br>')}</p>').join('\n');
}

/// Corpo de PATCH /api/mobile/documents/:id só com o que mudou (mapa vazio =
/// nada a salvar). O HTML acompanha o texto, só quando o texto mudou.
Map<String, dynamic> corpoEditar({
  required String titulo,
  required String conteudo,
  String? tituloOriginal,
  String? conteudoOriginal,
}) => {
  if (tituloOriginal == null || titulo.trim() != tituloOriginal.trim())
    'titulo': titulo.trim(),
  if (conteudoOriginal == null || conteudo != conteudoOriginal) ...{
    'conteudo': conteudo,
    'html_content': htmlDeTexto(conteudo),
  },
};
