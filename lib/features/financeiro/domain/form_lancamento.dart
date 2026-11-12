import '../../../core/formatacao/competencia.dart';
import '../data/models/lancamento_models.dart';
import '../data/models/saldo_models.dart';
import 'previa_teto.dart';
import 'vocabulario.dart';

const _sem = Object();

/// Fornecedor a cadastrar junto com o lancamento.
class FornecedorNovo {
  const FornecedorNovo({
    this.nome = '',
    this.tipo = 'pj',
    this.documento = '',
    this.cidade,
    this.uf,
  });

  final String nome;
  final String tipo;
  final String documento; // so digitos
  final String? cidade;
  final String? uf;

  FornecedorNovo copiar({
    String? nome,
    String? tipo,
    String? documento,
    String? cidade,
    String? uf,
  }) => FornecedorNovo(
    nome: nome ?? this.nome,
    tipo: tipo ?? this.tipo,
    documento: documento ?? this.documento,
    cidade: cidade ?? this.cidade,
    uf: uf ?? this.uf,
  );

  Map<String, dynamic> toJson() => {
    'nome': nome.trim(),
    'tipo': tipo,
    'documento': documento.isEmpty ? null : documento,
  };
}

/// Estado do formulario de lancamento (criar e editar).
class FormLancamento {
  const FormLancamento({
    this.tipo = 'despesa',
    this.rubricaId,
    this.descricao = '',
    this.valor,
    required this.competencia,
    this.vencimento,
    this.pagamento,
    this.status = 'previsto',
    this.fornecedorId,
    this.fornecedorNome = '',
    this.fornecedorNovo,
    this.contaId,
    this.metodo,
    this.documentoFiscal = '',
    this.observacoes = '',
    this.recorrencia = 'nenhuma',
    this.recorrenciaFim,
    this.emendaDestinacaoId,
    this.demandaId,
  });

  factory FormLancamento.vazio({
    String? tipo,
    String? competencia,
    int? emendaDestinacaoId,
    int? demandaId,
  }) => FormLancamento(
    tipo: tipo == 'receita' ? 'receita' : 'despesa',
    competencia: competencia ?? competenciaDe(),
    emendaDestinacaoId: emendaDestinacaoId,
    demandaId: demandaId,
  );

  factory FormLancamento.deLancamento(LancamentoDetalhe d) {
    final l = d.resumo;
    return FormLancamento(
      tipo: l.tipo == 'receita' ? 'receita' : 'despesa',
      rubricaId: l.rubricaId,
      descricao: l.descricao,
      valor: l.valor,
      competencia: l.competenciaMes,
      vencimento: _diaOuNulo(l.vencimento),
      pagamento: _diaOuNulo(l.pagamento),
      status: l.status,
      fornecedorId: l.fornecedorId,
      fornecedorNome: l.fornecedorNome ?? '',
      contaId: l.contaId,
      metodo: l.metodo,
      documentoFiscal: l.documentoFiscal ?? '',
      observacoes: d.observacoes ?? '',
      recorrencia: tipoDeRrule(d.recorrencia),
      recorrenciaFim: _diaOuNulo(d.recorrenciaFim),
      emendaDestinacaoId: l.emendaId,
      demandaId: l.demandaId,
    );
  }

  final String tipo;
  final int? rubricaId;
  final String descricao;
  final double? valor;
  final String competencia; // YYYY-MM
  final String? vencimento; // yyyy-MM-dd
  final String? pagamento;
  final String status;
  final int? fornecedorId;
  final String fornecedorNome;
  final FornecedorNovo? fornecedorNovo;
  final int? contaId;
  final String? metodo;
  final String documentoFiscal;
  final String observacoes;
  final String recorrencia;
  final String? recorrenciaFim;
  final int? emendaDestinacaoId;
  final int? demandaId;

  FormLancamento copiar({
    String? tipo,
    Object? rubricaId = _sem,
    String? descricao,
    Object? valor = _sem,
    String? competencia,
    Object? vencimento = _sem,
    Object? pagamento = _sem,
    String? status,
    Object? fornecedorId = _sem,
    String? fornecedorNome,
    Object? fornecedorNovo = _sem,
    Object? contaId = _sem,
    Object? metodo = _sem,
    String? documentoFiscal,
    String? observacoes,
    String? recorrencia,
    Object? recorrenciaFim = _sem,
  }) => FormLancamento(
    tipo: tipo ?? this.tipo,
    rubricaId: identical(rubricaId, _sem) ? this.rubricaId : rubricaId as int?,
    descricao: descricao ?? this.descricao,
    valor: identical(valor, _sem) ? this.valor : (valor as num?)?.toDouble(),
    competencia: competencia ?? this.competencia,
    vencimento: identical(vencimento, _sem)
        ? this.vencimento
        : vencimento as String?,
    pagamento: identical(pagamento, _sem)
        ? this.pagamento
        : pagamento as String?,
    status: status ?? this.status,
    fornecedorId: identical(fornecedorId, _sem)
        ? this.fornecedorId
        : fornecedorId as int?,
    fornecedorNome: fornecedorNome ?? this.fornecedorNome,
    fornecedorNovo: identical(fornecedorNovo, _sem)
        ? this.fornecedorNovo
        : fornecedorNovo as FornecedorNovo?,
    contaId: identical(contaId, _sem) ? this.contaId : contaId as int?,
    metodo: identical(metodo, _sem) ? this.metodo : metodo as String?,
    documentoFiscal: documentoFiscal ?? this.documentoFiscal,
    observacoes: observacoes ?? this.observacoes,
    recorrencia: recorrencia ?? this.recorrencia,
    recorrenciaFim: identical(recorrenciaFim, _sem)
        ? this.recorrenciaFim
        : recorrenciaFim as String?,
    emendaDestinacaoId: emendaDestinacaoId,
    demandaId: demandaId,
  );

  bool get temFornecedor =>
      fornecedorId != null || (fornecedorNovo?.nome.trim().isNotEmpty ?? false);
}

String? _diaOuNulo(String? s) =>
    (s != null && s.length >= 10) ? s.substring(0, 10) : null;

String? _ouNulo(String s) => s.trim().isEmpty ? null : s.trim();

/// Corpo do POST/PATCH. Na edicao nao vao tipo, status nem fornecedorNovo
/// (o fornecedor novo e' cadastrado antes pelo chamador).
Map<String, dynamic> montarPayload(
  FormLancamento f, {
  bool forcar = false,
  bool edicao = false,
}) {
  final nova = f.fornecedorNovo;
  final repete = f.recorrencia != 'nenhuma';
  return {
    if (!edicao) 'tipo': f.tipo,
    'rubricaId': f.rubricaId,
    'descricao': f.descricao.trim(),
    'valor': f.valor,
    'competencia': f.competencia,
    'vencimento': f.vencimento,
    'pagamento': f.pagamento,
    if (!edicao) 'status': f.status,
    'metodo': f.metodo,
    'fornecedorId': f.fornecedorId,
    if (!edicao && nova != null && nova.nome.trim().isNotEmpty)
      'fornecedorNovo': nova.toJson(),
    'contaId': f.contaId,
    'documentoFiscal': _ouNulo(f.documentoFiscal),
    'observacoes': _ouNulo(f.observacoes),
    'recorrencia': gerarRrule(f.recorrencia),
    'recorrenciaFim': repete ? f.recorrenciaFim : null,
    'emendaDestinacaoId': f.emendaDestinacaoId,
    'demandaId': f.demandaId,
    if (forcar) 'forcar': true,
  };
}

/// Valores derivados do formulario com os saldos da competencia escolhida.
class DerivadoLancamento {
  const DerivadoLancamento({
    this.saldoRubrica,
    this.saldoVerba,
    this.previaTeto,
    this.exigeComprovante = false,
    this.exigeFornecedor = false,
    this.comprovantePendente = false,
    this.valido = false,
  });

  final SaldoRubrica? saldoRubrica;
  final SaldoVerba? saldoVerba;
  final DadosTeto? previaTeto;
  final bool exigeComprovante;
  final bool exigeFornecedor;
  final bool comprovantePendente;
  final bool valido;
}

final _reCompetencia = RegExp(r'^\d{4}-\d{2}$');

DerivadoLancamento derivar({
  required FormLancamento form,
  LancamentoDetalhe? lancamento,
  required bool temArquivo,
  required List<SaldoVerba> verbas,
}) {
  SaldoRubrica? sr;
  SaldoVerba? sv;
  for (final v in verbas) {
    for (final r in v.rubricas) {
      if (r.rubrica.id == form.rubricaId) {
        sr = r;
        sv = v;
      }
    }
  }
  final mesmaCompetencia =
      lancamento != null &&
      lancamento.resumo.competenciaMes == form.competencia &&
      lancamento.resumo.status != 'cancelado';
  final previa = preverTeto(
    tipo: form.tipo,
    valor: form.valor,
    saldoRubrica: sr,
    saldoVerba: sv,
    valorAtual: mesmaCompetencia ? lancamento.resumo.valor : 0,
  );
  final exige = sr?.rubrica.exigeComprovante ?? false;
  final temDoc = (lancamento?.resumo.qtdDocumentos ?? 0) > 0 || temArquivo;
  return DerivadoLancamento(
    saldoRubrica: sr,
    saldoVerba: sv,
    previaTeto: previa,
    exigeComprovante: exige,
    exigeFornecedor: sr?.rubrica.exigeFornecedor ?? false,
    comprovantePendente:
        form.tipo == 'despesa' && form.status == 'pago' && exige && !temDoc,
    valido:
        form.rubricaId != null &&
        form.descricao.trim().length >= 2 &&
        (form.valor ?? 0) > 0 &&
        _reCompetencia.hasMatch(form.competencia),
  );
}
