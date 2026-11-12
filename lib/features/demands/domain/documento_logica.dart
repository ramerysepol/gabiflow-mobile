// Lógica pura do documento gerado por IA a partir da demanda: pré-preenchimento
// do formulário (espelha lib/demandas-ui/documento.ts da web) e corpo das
// chamadas de geração e de gravação.

import '../data/models/demanda_model.dart';
import '../data/models/demanda_vocab.dart';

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

String _dataBr(String? iso) {
  final d = parseData(iso);
  if (d == null) return iso ?? '';
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)}/${d.year}';
}

/// Texto de contexto para a IA com tudo que a demanda sabe sobre o pedido.
String contextoDaDemanda(DemandaDetalhe d) {
  final l = <String>[
    'Demanda ${d.protocolo}: ${d.titulo}',
    'Descrição: ${d.descricao}',
  ];
  final m = d.municipe;
  if (m != null) {
    final bairro = (m.bairro ?? '').isNotEmpty ? ', bairro ${m.bairro}' : '';
    final tel = (m.telefone ?? '').isNotEmpty ? ', telefone ${m.telefone}' : '';
    l.add('Solicitante: ${m.nome}$bairro$tel');
  }
  if (d.orgao != null) l.add('Órgão de destino: ${d.orgao!.nome}');
  l.add('Prioridade: ${DemandaVocab.prioridade(d.prioridade)}');
  if (d.prazo != null) l.add('Prazo da demanda: ${_dataBr(d.prazo)}');
  final s = d.saude;
  if (s != null) {
    final partes = <String>[
      'Pedido de saúde: ${DemandaVocab.tipoPedido(s.tipoPedido)}',
      if ((s.especialidade ?? '').isNotEmpty)
        'especialidade ${s.especialidade}',
      if ((s.unidadeSaude ?? '').isNotEmpty) 'unidade ${s.unidadeSaude}',
      'urgência ${DemandaVocab.urgencia(s.urgenciaClinica)}',
    ];
    l.add(partes.join(', '));
    if ((s.pacienteNome ?? '').isNotEmpty) {
      final p = (s.pacienteParentesco ?? '').isNotEmpty
          ? ' (${s.pacienteParentesco} do solicitante)'
          : '';
      l.add('Paciente: ${s.pacienteNome}$p');
    }
    if ((s.cartaoSus ?? '').isNotEmpty) l.add('Cartão SUS: ${s.cartaoSus}');
    if ((s.observacoesClinicas ?? '').isNotEmpty) {
      l.add('Observações clínicas: ${s.observacoesClinicas}');
    }
  }
  if ((d.observacoes ?? '').isNotEmpty) l.add('Observações: ${d.observacoes}');
  return l.join('\n');
}

/// Valores iniciais do formulário de geração.
class DocumentoForm {
  final String tipo;
  final String assunto;
  final String destinatarioNome;
  final String destinatarioCargo;
  final String destinatarioInstituicao;
  final String tratamento;
  final String contexto;
  final String tom;
  final String? prazo; // dd/MM/aaaa
  const DocumentoForm({
    this.tipo = 'oficio',
    required this.assunto,
    this.destinatarioNome = '',
    this.destinatarioCargo = '',
    this.destinatarioInstituicao = '',
    this.tratamento = '',
    this.contexto = '',
    this.tom = 'formal',
    this.prazo,
  });
}

/// Pré-preenche o formulário a partir da demanda: assunto = título (+ protocolo),
/// instituição = órgão, contexto = [contextoDaDemanda].
DocumentoForm preencherDocumento(DemandaDetalhe d) => DocumentoForm(
  assunto: '${d.titulo} (Demanda ${d.protocolo})',
  destinatarioInstituicao: d.orgao?.nome ?? '',
  contexto: contextoDaDemanda(d),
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
  put('aiContext', f.contexto);
  put('deadline', f.prazo ?? '');
  if (eleitorId != null) m['constituentId'] = eleitorId;
  return m;
}

/// Corpo de POST /api/mobile/documents com o texto revisado.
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
  'htmlContent': html,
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
