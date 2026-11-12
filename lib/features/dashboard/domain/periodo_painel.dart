/// Periodos do painel (parametro `period` de GET /api/mobile/dashboard).
enum PeriodoPainel {
  semana('week', 'Esta semana'),
  mes('month', 'Este mês'),
  trimestre('quarter', 'Este trimestre'),
  ano('year', 'Este ano');

  const PeriodoPainel(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;
}
