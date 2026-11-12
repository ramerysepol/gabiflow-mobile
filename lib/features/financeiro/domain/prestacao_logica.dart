// Logica pura da tela Prestacao de contas (espelha PrestacoesContas.tsx e
// ModalFecharMes.tsx da web).
import '../data/models/lancamento_models.dart';
import '../data/models/prestacao_models.dart';

/// "2026-01" ... "2026-12".
List<String> mesesDoAno(int ano) => [
  for (var m = 1; m <= 12; m++) '$ano-${m.toString().padLeft(2, '0')}',
];

/// Anos oferecidos no seletor: o atual, o anterior e os que ja tem prestacao
/// (mais o pedido pela rota), do mais novo para o mais antigo.
List<int> anosDisponiveis({
  required int anoAtual,
  Iterable<int> extras = const [],
}) =>
    {anoAtual, anoAtual - 1, ...extras}.toList()
      ..sort((a, b) => b.compareTo(a));

/// Ano de uma competencia "YYYY-MM[-DD]"; invalida -> null.
int? anoDe(String? competencia) =>
    competencia != null && competencia.length >= 4
    ? int.tryParse(competencia.substring(0, 4))
    : null;

/// Prestacao do mes (competencia "YYYY-MM") dentro da lista, se existir.
Prestacao? prestacaoDoMes(List<Prestacao> lista, int verbaId, String mes) {
  for (final p in lista) {
    if (p.verbaId == verbaId && p.competenciaMes == mes) return p;
  }
  return null;
}

/// Mes ainda nao chegou (nao da para fechar).
bool mesFuturo(String mes, String mesAtual) => mes.compareTo(mesAtual) > 0;

/// Quantos meses do ano ja estao fechados/enviados.
int mesesFechados(List<Prestacao> lista) =>
    lista.where((p) => p.fechada).length;

/// Despesas ativas que exigem comprovante e nao tem: entram na prestacao como
/// pendentes (a web pede confirmacao antes de fechar).
List<LancamentoResumo> pendenciasDoFechamento(List<LancamentoResumo> itens) => [
  for (final l in itens)
    if (l.tipo == 'despesa' &&
        l.status != 'cancelado' &&
        l.rubricaExigeComprovante &&
        !l.temComprovante)
      l,
];

/// Quantidade de lancamentos ainda "previstos" (nao pagos).
int qtdPrevistos(List<LancamentoResumo> itens) =>
    itens.where((l) => l.status == 'previsto').length;

/// Motivo da reabertura: a web exige no minimo 5 caracteres.
const minimoMotivoReabertura = 5;

String? validarMotivoReabertura(String motivo) =>
    motivo.trim().length < minimoMotivoReabertura
    ? 'Descreva o motivo da reabertura (mínimo $minimoMotivoReabertura caracteres).'
    : null;
