// Filtros da lista geral. A web filtra no servidor só por busca e tipo; o
// período é aplicado aqui, sobre o que já foi carregado.

enum PeriodoDocumento {
  todos('Todo o período'),
  hoje('Hoje'),
  semana('Últimos 7 dias'),
  mes('Últimos 30 dias'),
  ano('Este ano');

  const PeriodoDocumento(this.rotulo);
  final String rotulo;

  /// Data mínima (inclusive) para [agora]; nulo = sem limite.
  DateTime? inicio(DateTime agora) {
    final hoje = DateTime(agora.year, agora.month, agora.day);
    switch (this) {
      case PeriodoDocumento.todos:
        return null;
      case PeriodoDocumento.hoje:
        return hoje;
      case PeriodoDocumento.semana:
        return hoje.subtract(const Duration(days: 6));
      case PeriodoDocumento.mes:
        return hoje.subtract(const Duration(days: 29));
      case PeriodoDocumento.ano:
        return DateTime(agora.year);
    }
  }
}

class FiltroDocumentos {
  const FiltroDocumentos({
    this.busca = '',
    this.tipo,
    this.periodo = PeriodoDocumento.todos,
    this.demandaId,
    this.eleitorId,
  });

  final String busca;
  final String? tipo;
  final PeriodoDocumento periodo;
  final int? demandaId;
  final int? eleitorId;

  bool get temFiltro =>
      busca.trim().isNotEmpty ||
      tipo != null ||
      periodo != PeriodoDocumento.todos;

  FiltroDocumentos copyWith({
    String? busca,
    Object? tipo = _n,
    PeriodoDocumento? periodo,
  }) => FiltroDocumentos(
    busca: busca ?? this.busca,
    tipo: identical(tipo, _n) ? this.tipo : tipo as String?,
    periodo: periodo ?? this.periodo,
    demandaId: demandaId,
    eleitorId: eleitorId,
  );

  @override
  bool operator ==(Object other) =>
      other is FiltroDocumentos &&
      other.busca == busca &&
      other.tipo == tipo &&
      other.periodo == periodo &&
      other.demandaId == demandaId &&
      other.eleitorId == eleitorId;

  @override
  int get hashCode => Object.hash(busca, tipo, periodo, demandaId, eleitorId);
}

const Object _n = Object();

/// Itens cuja data cai dentro do [periodo]. Sem data, o item é mantido.
List<T> filtrarPorPeriodo<T>(
  List<T> itens,
  PeriodoDocumento periodo,
  DateTime? Function(T) data, {
  DateTime? agora,
}) {
  final ini = periodo.inicio(agora ?? DateTime.now());
  if (ini == null) return itens;
  return [
    for (final i in itens)
      if (data(i) == null || !data(i)!.toLocal().isBefore(ini)) i,
  ];
}
