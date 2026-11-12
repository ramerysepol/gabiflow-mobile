// "Preencher com a nota": aplica a sugestao da IA no formulario de lancamento
// (mesmas regras de ModalLancamento.tsx: nao sobrescreve o que ja foi digitado).
import '../data/datasources/erro_financeiro.dart';
import '../data/models/config_models.dart';
import 'form_lancamento.dart';
import 'operacao_longa.dart';

/// Texto para mostrar quando a leitura nao produz campos; nulo = ha sugestao.
String? avisoSemSugestao(ResultadoLeituraNota r) {
  if (!r.suportado) {
    return r.motivo ??
        'Este tipo de arquivo ainda não pode ser lido pela IA. Preencha manualmente.';
  }
  if (r.sugestao == null)
    return r.motivo ?? 'A IA não encontrou dados na nota.';
  return null;
}

/// Aplica [s] sobre [f]: descricao, valor e vencimento so se estiverem vazios;
/// competencia segue a data da nota; fornecedor novo so se nenhum foi escolhido.
FormLancamento aplicarSugestaoNota(FormLancamento f, SugestaoNota s) {
  final data = s.data;
  final doc = s.documento ?? '';
  final criarFornecedor =
      f.fornecedorId == null && (s.fornecedorNome ?? '').trim().isNotEmpty;
  return f.copiar(
    descricao: f.descricao.trim().isEmpty ? (s.descricao ?? '') : f.descricao,
    valor: (f.valor ?? 0) > 0 ? f.valor : s.valor,
    vencimento: (f.vencimento ?? '').isEmpty ? data : f.vencimento,
    competencia: data != null && data.length >= 7
        ? data.substring(0, 7)
        : f.competencia,
    documentoFiscal: f.documentoFiscal.trim().isEmpty
        ? (s.numeroDocumento ?? '')
        : f.documentoFiscal,
    fornecedorNovo: criarFornecedor
        ? FornecedorNovo(
            nome: s.fornecedorNome!.trim(),
            tipo: doc.length == 11 ? 'pf' : 'pj',
            documento: doc,
          )
        : f.fornecedorNovo,
  );
}

/// Texto de confirmacao apos preencher.
String mensagemPreenchido(SugestaoNota s) =>
    'Campos sugeridos pela IA (confiança ${s.confianca}). Confira antes de salvar.';

/// Extensões que a IA lê: foto (JPEG/PNG/WebP) e texto. PDF, HEIC e GIF
/// voltam como "não suportado" do servidor.
const extensoesLeituraNota = [
  'jpg',
  'jpeg',
  'png',
  'webp',
  'txt',
  'html',
  'htm',
];

/// Só texto (colar/enviar o conteúdo da nota).
const extensoesTextoNota = ['txt', 'html', 'htm'];

/// Nome do arquivo de um caminho.
String nomeDoCaminho(String caminho) => caminho.split(RegExp(r'[\\/]')).last;

/// O arquivo pode ser lido pela IA?
bool notaLegivelPelaIa(String nome) {
  final ext = nome.contains('.') ? nome.split('.').last.toLowerCase() : '';
  return extensoesLeituraNota.contains(ext);
}

/// Foto (e não texto): vale anexar como comprovante.
bool ehFotoDeNota(String nome) {
  final ext = nome.contains('.') ? nome.split('.').last.toLowerCase() : '';
  return const ['jpg', 'jpeg', 'png', 'webp'].contains(ext);
}

/// Mensagem clara para cada falha da leitura: 413 ARQUIVO_GRANDE, 503
/// IA_NAO_CONFIGURADA, 502 IA_FALHOU, demora do proxy e o resto.
String mensagemLeituraNota(Object e) {
  if (servidorContinuaTrabalhando(e)) {
    return 'A leitura demorou demais. Tente de novo ou preencha manualmente.';
  }
  final erro = ErroFinanceiro.de(e);
  return switch (erro.codigo) {
    'ARQUIVO_GRANDE' =>
      'A foto é grande demais (limite de 10 MB). Tire outra foto ou escolha uma menor.',
    'IA_NAO_CONFIGURADA' =>
      'A leitura por IA não está configurada neste gabinete. Preencha os dados manualmente.',
    'IA_FALHOU' =>
      'A IA não conseguiu ler a nota agora. Tente de novo ou preencha manualmente.',
    _ => erro.mensagem,
  };
}
