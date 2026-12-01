// Lógica pura do documento gerado por IA a partir da demanda: pré-preenchimento
// do formulário (espelha lib/demandas-ui/documento.ts da web) e corpo das
// chamadas de geração e de gravação.

import '../data/models/demanda_model.dart';

/// Tipos aceitos pelo gerador (rótulo em pt-BR).
const tiposDocumento = {
  'oficio': 'Ofício',
  'requerimento': 'Requerimento',
  'carta': 'Carta',
  'memorando': 'Memorando',
};

const tonsDocumento = {
  'formal': 'Formal',
  'cordial': 'Cordial',
  'firme': 'Firme',
  'urgente': 'Urgente',
};

String rotuloTipoDocumento(String t) => tiposDocumento[t] ?? t;

/// Aviso do passo 1: o que a demanda tem mas NÃO vai para o ofício (o servidor
/// descarta; o app também não envia).
const avisoNaoVaiParaOficio =
    'Não vão para o ofício: protocolo, prioridade, prazo interno e telefone '
    'do munícipe.';

/// Valores iniciais do formulário de geração.
class DocumentoForm {
  final String tipo;
  final String assunto;
  final String destinatarioNome;
  final String destinatarioCargo;
  final String destinatarioInstituicao;
  final String tratamento;

  /// O que o documento deve solicitar (campo `pedido` do servidor).
  final String pedido;

  /// Orientações livres de quem redige (campo `instrucoes`).
  final String instrucoes;
  final String tom;
  final String? prazo; // dd/MM/aaaa
  const DocumentoForm({
    this.tipo = 'oficio',
    required this.assunto,
    this.destinatarioNome = '',
    this.destinatarioCargo = '',
    this.destinatarioInstituicao = '',
    this.tratamento = '',
    this.pedido = '',
    this.instrucoes = '',
    this.tom = 'formal',
    this.prazo,
  });
}

/// Pré-preenche o formulário a partir da demanda: assunto = título (sem
/// protocolo), instituição = órgão, pedido = pedido limpo do servidor.
DocumentoForm preencherDocumento(DemandaDetalhe d) => DocumentoForm(
  assunto: d.titulo,
  destinatarioInstituicao: d.orgao?.nome ?? '',
  pedido: d.pedidoParaDocumento,
);

/// Erro por campo do formulário de geração (vazio = ok).
Map<String, String> validarGeracao({
  required String tipo,
  required String assunto,
}) {
  final e = <String, String>{};
  if (!tiposDocumento.containsKey(tipo)) e['tipo'] = 'Escolha o tipo';
  if (assunto.trim().length < 3) e['assunto'] = 'Informe o assunto';
  return e;
}

/// Corpo de POST /api/mobile/documents/gerar. O servidor monta o contexto da
/// demanda sozinho a partir do `demandId`; o app manda só o que o usuário vê:
/// `pedido` e `instrucoes` (nada de bloco de rótulos em `aiContext`).
Map<String, dynamic> montarCorpoGeracao(
  DocumentoForm f, {
  required int demandaId,
  int? eleitorId,
}) {
  final m = <String, dynamic>{
    'type': f.tipo,
    'subject': f.assunto.trim(),
    'tone': f.tom,
    'demandId': demandaId,
  };
  void put(String k, String v) {
    if (v.trim().isNotEmpty) m[k] = v.trim();
  }

  put('recipientName', f.destinatarioNome);
  put('recipientPosition', f.destinatarioCargo);
  put('recipientInstitution', f.destinatarioInstituicao);
  put('recipientAddressing', f.tratamento);
  put('pedido', f.pedido);
  put('instrucoes', f.instrucoes);
  put('deadline', f.prazo ?? '');
  if (eleitorId != null) m['constituentId'] = eleitorId;
  return m;
}

/// Corpo de POST /api/mobile/documents com o texto revisado. `conteudo` vai em
/// texto puro; `html` devolve o HTML recebido de /gerar e o servidor
/// troca o corpo dele pelo texto revisado (sem HTML, ele deriva do texto).
Map<String, dynamic> montarCorpoSalvar({
  required String tipo,
  required String titulo,
  required String conteudo,
  required String html,
  required String numero,
  required int demandaId,
  required String assunto,
  String? destinatario,
  String? instituicao,
  int? eleitorId,
}) => {
  'tipo': tipo,
  'titulo': titulo.trim().isEmpty ? assunto : titulo.trim(),
  'conteudo': conteudo,
  if (html.isNotEmpty) 'html': html,
  'numero_documento': numero,
  'demandId': demandaId,
  'fromDemand': true,
  'subject': assunto,
  if ((destinatario ?? '').isNotEmpty) 'recipientName': destinatario,
  if ((instituicao ?? '').isNotEmpty) 'recipientOrganization': instituicao,
  if (eleitorId != null) 'eleitor_id': eleitorId,
};

/// Mensagem amigável para falhas da geração, por código/status.
String mensagemErroGeracao(int? status, String? codigo, String? padrao) {
  if (status == 429 || codigo == 'RATE_LIMITED') {
    return 'Muitas gerações seguidas. Aguarde um instante e tente de novo.';
  }
  if (status == 503 || codigo == 'IA_CONFIG') {
    return 'A inteligência artificial não está configurada ou está indisponível. '
        'Verifique em Configurações > Inteligência Artificial.';
  }
  return padrao ?? 'Não foi possível gerar o documento.';
}
