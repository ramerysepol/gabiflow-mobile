import '../../../../core/formatacao/moeda.dart';
import 'json_util.dart';

class LancamentoResumo {
  const LancamentoResumo({
    required this.id,
    required this.tipo,
    required this.status,
    required this.descricao,
    required this.valor,
    required this.competencia,
    required this.rubricaId,
    required this.rubricaNome,
    required this.rubricaExigeComprovante,
    required this.verbaId,
    required this.verbaNome,
    required this.origem,
    required this.qtdDocumentos,
    required this.temComprovante,
    this.vencimento,
    this.pagamento,
    this.metodo,
    this.fornecedorId,
    this.fornecedorNome,
    this.fornecedorDocumento,
    this.contaId,
    this.contaNome,
    this.documentoFiscal,
    this.emendaId,
    this.emendaObjeto,
    this.demandaId,
    this.demandaProtocolo,
  });

  final int id;
  final String tipo; // despesa | receita | estorno
  final String status;
  final String descricao;
  final double valor;
  final String competencia; // YYYY-MM-DD
  final String? vencimento;
  final String? pagamento;
  final String? metodo;
  final int rubricaId;
  final String rubricaNome;
  final bool rubricaExigeComprovante;
  final int verbaId;
  final String verbaNome;
  final int? fornecedorId;
  final String? fornecedorNome;
  final String? fornecedorDocumento;
  final int? contaId;
  final String? contaNome;
  final String? documentoFiscal;
  final String origem;
  final int qtdDocumentos;
  final bool temComprovante;
  final int? emendaId;
  final String? emendaObjeto;
  final int? demandaId;
  final String? demandaProtocolo;

  String get competenciaMes =>
      competencia.length >= 7 ? competencia.substring(0, 7) : competencia;

  bool get ehReceita => tipo == 'receita';

  factory LancamentoResumo.fromJson(Map<String, dynamic> j) {
    final rub = mapa(j['rubrica']);
    final verba = mapa(j['verba']);
    final forn = j['fornecedor'] is Map ? mapa(j['fornecedor']) : null;
    final conta = j['conta'] is Map ? mapa(j['conta']) : null;
    final vinc = mapa(j['vinculos']);
    final emenda = vinc['emenda'] is Map ? mapa(vinc['emenda']) : null;
    final demanda = vinc['demanda'] is Map ? mapa(vinc['demanda']) : null;
    return LancamentoResumo(
      id: inteiroOuNulo(j['id']) ?? 0,
      tipo: textoOuNulo(j['tipo']) ?? 'despesa',
      status: textoOuNulo(j['status']) ?? 'previsto',
      descricao: textoOuNulo(j['descricao']) ?? '',
      valor: numeroDe(j['valor']),
      competencia: textoOuNulo(j['competencia']) ?? '',
      vencimento: textoOuNulo(j['vencimento']),
      pagamento: textoOuNulo(j['pagamento']),
      metodo: textoOuNulo(j['metodo']),
      rubricaId: inteiroOuNulo(rub['id']) ?? 0,
      rubricaNome: textoOuNulo(rub['nome']) ?? '',
      rubricaExigeComprovante: rub['exigeComprovante'] == true,
      verbaId: inteiroOuNulo(verba['id']) ?? 0,
      verbaNome: textoOuNulo(verba['nome']) ?? '',
      fornecedorId: inteiroOuNulo(forn?['id']),
      fornecedorNome: textoOuNulo(forn?['nome']),
      fornecedorDocumento: textoOuNulo(forn?['documento']),
      contaId: inteiroOuNulo(conta?['id']),
      contaNome: textoOuNulo(conta?['nome']),
      documentoFiscal: textoOuNulo(j['documentoFiscal']),
      origem: textoOuNulo(j['origem']) ?? 'manual',
      qtdDocumentos: inteiroOuNulo(j['qtdDocumentos']) ?? 0,
      temComprovante: j['temComprovante'] == true,
      emendaId: inteiroOuNulo(emenda?['id']),
      emendaObjeto: textoOuNulo(emenda?['objeto']),
      demandaId: inteiroOuNulo(demanda?['id']),
      demandaProtocolo: textoOuNulo(demanda?['protocolo']),
    );
  }
}

class DocumentoFinanceiro {
  const DocumentoFinanceiro({
    required this.id,
    required this.tipo,
    required this.nome,
    this.mime,
    this.tamanho,
    this.enviadoPor,
    this.criadoEm,
  });

  final int id;
  final String tipo;
  final String nome;
  final String? mime;
  final int? tamanho;
  final String? enviadoPor;
  final String? criadoEm;

  bool get ehImagem => (mime ?? '').startsWith('image/');

  factory DocumentoFinanceiro.fromJson(Map<String, dynamic> j) =>
      DocumentoFinanceiro(
        id: inteiroOuNulo(j['id']) ?? 0,
        tipo: textoOuNulo(j['tipo']) ?? 'outro',
        nome: textoOuNulo(j['nomeOriginal']) ?? 'documento',
        mime: textoOuNulo(j['mime']),
        tamanho: inteiroOuNulo(j['tamanho']),
        enviadoPor: textoOuNulo(mapa(j['uploadedBy'])['nome']),
        criadoEm: textoOuNulo(j['createdAt']),
      );
}

class EventoFinanceiro {
  const EventoFinanceiro({
    required this.id,
    required this.tipo,
    required this.descricao,
    required this.forcado,
    this.motivo,
    this.autor,
    this.criadoEm,
  });

  final int id;
  final String tipo;
  final String descricao;
  final bool forcado;
  final String? motivo;
  final String? autor;
  final String? criadoEm;

  factory EventoFinanceiro.fromJson(Map<String, dynamic> j) {
    final d = mapa(j['dados']);
    final descricao = textoOuNulo(j['descricao']) ?? '';
    final motivo = textoOuNulo(d['motivo']);
    return EventoFinanceiro(
      id: inteiroOuNulo(j['id']) ?? 0,
      tipo: textoOuNulo(j['tipo']) ?? 'editado',
      descricao: descricao,
      forcado: d['forcado'] == true,
      motivo: motivo != null && motivo != descricao ? motivo : null,
      autor: textoOuNulo(mapa(j['user'])['nome']),
      criadoEm: textoOuNulo(j['createdAt']),
    );
  }
}

class LancamentoDetalhe {
  const LancamentoDetalhe({
    required this.resumo,
    required this.documentos,
    required this.eventos,
    this.observacoes,
    this.recorrencia,
    this.recorrenciaFim,
    this.recorrenciaPaiId,
    this.estornadoId,
    this.ceapCodDocumento,
    this.criadoPor,
    this.criadoEm,
    this.valorEstornado,
    this.valorRestante,
  });

  final LancamentoResumo resumo;
  final List<DocumentoFinanceiro> documentos;
  final List<EventoFinanceiro> eventos;
  final String? observacoes;
  final String? recorrencia;
  final String? recorrenciaFim;
  final int? recorrenciaPaiId;
  final int? estornadoId;
  final String? ceapCodDocumento;
  final String? criadoPor;
  final String? criadoEm;

  /// Já estornado e ainda estornável (ausentes em servidor antigo).
  final double? valorEstornado;
  final double? valorRestante;

  int get id => resumo.id;

  factory LancamentoDetalhe.fromJson(Map<String, dynamic> j) =>
      LancamentoDetalhe(
        resumo: LancamentoResumo.fromJson(j),
        documentos: [
          for (final d in listaMapas(j['documentos']))
            DocumentoFinanceiro.fromJson(d),
        ],
        eventos: [
          for (final e in listaMapas(j['eventos']))
            EventoFinanceiro.fromJson(e),
        ],
        observacoes: textoOuNulo(j['observacoes']),
        recorrencia: textoOuNulo(j['recorrencia']),
        recorrenciaFim: textoOuNulo(j['recorrenciaFim']),
        recorrenciaPaiId: inteiroOuNulo(j['recorrenciaPaiId']),
        estornadoId: inteiroOuNulo(j['lancamentoEstornadoId']),
        ceapCodDocumento: textoOuNulo(j['ceapCodDocumento']),
        criadoPor: textoOuNulo(mapa(j['criadoPor'])['nome']),
        criadoEm: textoOuNulo(j['createdAt']),
        valorEstornado: numeroOuNulo(j['valorEstornado']),
        valorRestante: numeroOuNulo(j['valorRestante']),
      );
}

class TotaisLancamentos {
  const TotaisLancamentos({
    this.despesas = 0,
    this.receitas = 0,
    this.previsto = 0,
    this.pago = 0,
  });

  final double despesas;
  final double receitas;
  final double previsto;
  final double pago;

  factory TotaisLancamentos.fromJson(Map<String, dynamic> j) =>
      TotaisLancamentos(
        despesas: numeroDe(j['despesas']),
        receitas: numeroDe(j['receitas']),
        previsto: numeroDe(j['previsto']),
        pago: numeroDe(j['pago']),
      );
}

class ResultadoLancamentos {
  const ResultadoLancamentos({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totais,
  });

  final List<LancamentoResumo> items;
  final int total;
  final int page;
  final int limit;
  final TotaisLancamentos totais;

  int get totalPaginas =>
      limit <= 0 ? 1 : ((total + limit - 1) ~/ limit).clamp(1, 1 << 30);

  factory ResultadoLancamentos.fromJson(Map<String, dynamic> j) =>
      ResultadoLancamentos(
        items: [
          for (final l in listaMapas(j['items'])) LancamentoResumo.fromJson(l),
        ],
        total: inteiroOuNulo(j['total']) ?? 0,
        page: inteiroOuNulo(j['page']) ?? 1,
        limit: inteiroOuNulo(j['limit']) ?? 25,
        totais: TotaisLancamentos.fromJson(mapa(j['totais'])),
      );
}
