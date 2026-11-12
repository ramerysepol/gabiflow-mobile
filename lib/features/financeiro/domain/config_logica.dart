// Logica pura da tela Configuracoes (espelha components/financeiro/configuracoes).
import '../data/models/cadastro_models.dart';
import '../data/models/config_models.dart';
import 'orcamento_logica.dart';

const esferas = {
  'municipal': 'Municipal',
  'estadual': 'Estadual',
  'federal': 'Federal',
};
const periodicidades = {'mensal': 'Mensal', 'anual': 'Anual'};
const tiposRubrica = {'despesa': 'Despesa', 'receita': 'Receita'};
const tiposConta = {
  'corrente': 'Conta corrente',
  'cartao': 'Cartão',
  'caixa': 'Caixa',
  'outra': 'Outra',
};

/// O card de CEAP do painel so aparece para mandato federal.
bool mostrarCardCeap(FinanceiroConfig? c) => c?.federal ?? false;

int limitarDia(int v) => v.clamp(1, 28);
int limitarAlerta(int v) => v.clamp(1, 100);

/// Corpo do PUT config (so campos editaveis; textos vazios viram null).
Map<String, dynamic> payloadConfig(FinanceiroConfig c) => {
  'esfera': c.esfera,
  'ceapIdDeputado': c.ceapIdDeputado,
  'ceapSyncAutomatico': c.ceapSyncAutomatico,
  'diaFechamento': limitarDia(c.diaFechamento),
  'alertaPercentual': limitarAlerta(c.alertaPercentual),
  'exigirComprovantePadrao': c.exigirComprovantePadrao,
  'cabecalhoPrestacao': _ouNulo(c.cabecalhoPrestacao),
  'rodapePrestacao': _ouNulo(c.rodapePrestacao),
};

String? _ouNulo(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

/// Rascunho de uma rubrica (campos como texto, como digitados).
class RascunhoRubrica {
  const RascunhoRubrica({
    this.nome = '',
    this.tipo = 'despesa',
    this.codigo = '',
    this.tetoValor = '',
    this.tetoPercentual = '',
    this.ordem = '0',
    this.exigeComprovante = false,
    this.exigeFornecedor = false,
    this.ativo = true,
  });

  factory RascunhoRubrica.de(RubricaCadastro r) => RascunhoRubrica(
    nome: r.nome,
    tipo: r.tipo,
    codigo: r.codigo ?? '',
    tetoValor: r.tetoValor == null ? '' : _num(r.tetoValor!),
    tetoPercentual: r.tetoPercentual == null ? '' : _num(r.tetoPercentual!),
    ordem: '${r.ordem}',
    exigeComprovante: r.exigeComprovante,
    exigeFornecedor: r.exigeFornecedor,
    ativo: r.ativo,
  );

  /// Nova rubrica herda "exige comprovante" da config.
  factory RascunhoRubrica.nova(FinanceiroConfig? c) =>
      RascunhoRubrica(exigeComprovante: c?.exigirComprovantePadrao ?? false);

  final String nome;
  final String tipo;
  final String codigo;
  final String tetoValor;
  final String tetoPercentual;
  final String ordem;
  final bool exigeComprovante;
  final bool exigeFornecedor;
  final bool ativo;

  RascunhoRubrica copiar({
    String? nome,
    String? tipo,
    String? codigo,
    String? tetoValor,
    String? tetoPercentual,
    String? ordem,
    bool? exigeComprovante,
    bool? exigeFornecedor,
    bool? ativo,
  }) => RascunhoRubrica(
    nome: nome ?? this.nome,
    tipo: tipo ?? this.tipo,
    codigo: codigo ?? this.codigo,
    tetoValor: tetoValor ?? this.tetoValor,
    tetoPercentual: tetoPercentual ?? this.tetoPercentual,
    ordem: ordem ?? this.ordem,
    exigeComprovante: exigeComprovante ?? this.exigeComprovante,
    exigeFornecedor: exigeFornecedor ?? this.exigeFornecedor,
    ativo: ativo ?? this.ativo,
  );
}

String _num(double v) => v == v.roundToDouble()
    ? v.toStringAsFixed(0)
    : v.toStringAsFixed(2).replaceAll('.', ',');

double? _tetoOuNulo(String t) => t.trim().isEmpty ? null : lerValorDigitado(t);

/// Percentual digitado ("12,5") -> numero; vazio -> null; invalido -> NaN.
double? lerPercentual(String t) {
  if (t.trim().isEmpty) return null;
  return double.tryParse(t.trim().replaceAll(',', '.')) ?? double.nan;
}

String? validarRubrica(RascunhoRubrica r) {
  if (r.nome.trim().length < 2)
    return 'Informe o nome da rubrica (mínimo 2 letras).';
  final p = lerPercentual(r.tetoPercentual);
  if (p != null && (p.isNaN || p < 0 || p > 100)) {
    return 'O teto em % deve estar entre 0 e 100.';
  }
  return null;
}

/// Corpo do POST/PATCH de rubrica.
Map<String, dynamic> payloadRubrica(RascunhoRubrica r) => {
  'nome': r.nome.trim(),
  'tipo': r.tipo,
  'codigo': _ouNulo(r.codigo),
  'tetoValor': _tetoOuNulo(r.tetoValor),
  'tetoPercentual': lerPercentual(r.tetoPercentual),
  'exigeComprovante': r.exigeComprovante,
  'exigeFornecedor': r.exigeFornecedor,
  'ativo': r.ativo,
  'ordem': int.tryParse(r.ordem.trim()) ?? 0,
};

/// Texto resumo do teto da rubrica para a lista ("R$ 500,00 · 10% da verba").
String? resumoTeto(RubricaCadastro r, String Function(double) moeda) {
  final partes = [
    if (r.tetoValor != null) moeda(r.tetoValor!),
    if (r.tetoPercentual != null) '${_num(r.tetoPercentual!)}% da verba',
  ];
  return partes.isEmpty ? null : partes.join(' · ');
}

/// Avisos de configuracao incompleta de uma verba.
bool verbaSemValor(VerbaCadastro v) => v.valor <= 0;

/// Rubricas ordenadas por ordem e nome (como a web).
List<RubricaCadastro> rubricasOrdenadas(VerbaCadastro v) {
  final r = [...v.rubricas];
  r.sort((a, b) {
    final c = a.ordem.compareTo(b.ordem);
    return c != 0 ? c : a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
  });
  return r;
}

/// Resumo da importacao CEAP para mensagem/SnackBar.
String resumoImportacao(ResultadoImportacaoCeap r) {
  final i = r.importacao;
  final base =
      '${i.registrosLidos} lidos · ${i.criados} novos · ${i.conciliados} conciliados';
  return r.semRubrica > 0 ? '$base · ${r.semRubrica} sem rubrica' : base;
}
