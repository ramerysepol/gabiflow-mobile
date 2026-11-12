/// Visoes da agenda e aritmetica de datas (sem dependencia de Flutter).
/// Espelha dayGridMonth, timeGridWeek, timeGridDay e listWeek do painel;
/// a semana comeca no domingo, como no calendario em pt-BR do painel.
library;

import 'ocorrencias.dart';

enum VisaoAgenda {
  mes('Mês'),
  semana('Semana'),
  dia('Dia'),
  lista('Lista');

  const VisaoAgenda(this.rotulo);
  final String rotulo;
}

class IntervaloAgenda {
  const IntervaloAgenda(this.inicio, this.fim);

  /// Inclusivo.
  final DateTime inicio;

  /// Exclusivo.
  final DateTime fim;

  bool contem(DateTime d) => !d.isBefore(inicio) && d.isBefore(fim);
  bool cobre(IntervaloAgenda o) =>
      !o.inicio.isBefore(inicio) && !o.fim.isAfter(fim);
}

DateTime apenasDia(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime somarDias(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Domingo da semana de [d].
DateTime inicioDaSemana(DateTime d) =>
    somarDias(apenasDia(d), -(d.weekday % 7));

/// Intervalo exibido pela visao [v] em torno de [foco].
IntervaloAgenda intervaloDaVisao(VisaoAgenda v, DateTime foco) {
  switch (v) {
    case VisaoAgenda.dia:
      final d = apenasDia(foco);
      return IntervaloAgenda(d, somarDias(d, 1));
    case VisaoAgenda.semana:
    case VisaoAgenda.lista:
      final s = inicioDaSemana(foco);
      return IntervaloAgenda(s, somarDias(s, 7));
    case VisaoAgenda.mes:
      final p = DateTime(foco.year, foco.month, 1);
      return IntervaloAgenda(p, DateTime(foco.year, foco.month + 1, 1));
  }
}

/// Janela que o app mantem carregada para o mes de [foco]: o mes inteiro mais
/// uma semana de folga em cada ponta, para cobrir semanas que cruzam meses.
IntervaloAgenda janelaDoMes(DateTime foco) {
  final m = intervaloDaVisao(VisaoAgenda.mes, foco);
  return IntervaloAgenda(somarDias(m.inicio, -7), somarDias(m.fim, 7));
}

/// Move o foco um passo para tras (-1) ou para frente (+1).
DateTime deslocarFoco(VisaoAgenda v, DateTime foco, int passo) {
  switch (v) {
    case VisaoAgenda.mes:
      return DateTime(foco.year, foco.month + passo, 1);
    case VisaoAgenda.semana:
    case VisaoAgenda.lista:
      return somarDias(foco, 7 * passo);
    case VisaoAgenda.dia:
      return somarDias(foco, passo);
  }
}

/// Ocorrencia posicionada na grade de horarios de um dia.
class PosicaoNaGrade {
  const PosicaoNaGrade({
    required this.ocorrencia,
    required this.coluna,
    required this.totalColunas,
    required this.topoMin,
    required this.alturaMin,
  });

  final Ocorrencia ocorrencia;
  final int coluna;
  final int totalColunas;

  /// Minutos desde 00:00.
  final int topoMin;
  final int alturaMin;
}

const int alturaMinimaMin = 30;

/// Calcula topo, altura e coluna de cada ocorrencia de [dia], dividindo a
/// largura entre eventos que se sobrepoem. Eventos de dia inteiro ficam de
/// fora (a grade os mostra numa faixa a parte).
List<PosicaoNaGrade> posicionarNaGrade(
  Iterable<Ocorrencia> ocorrencias,
  DateTime dia,
) {
  final d0 = apenasDia(dia);
  final d1 = somarDias(d0, 1);

  final itens = <({Ocorrencia o, int ini, int fim})>[];
  for (final o in ocorrencias) {
    if (o.diaTodo) continue;
    final ini = o.inicio.isBefore(d0) ? d0 : o.inicio;
    var fim = o.fim.isAfter(d1) ? d1 : o.fim;
    var iniMin = ini.difference(d0).inMinutes;
    var fimMin = fim.difference(d0).inMinutes;
    if (fimMin - iniMin < alturaMinimaMin) {
      fimMin = iniMin + alturaMinimaMin;
      if (fimMin > 1440) {
        fimMin = 1440;
        iniMin = 1440 - alturaMinimaMin;
      }
    }
    itens.add((o: o, ini: iniMin, fim: fimMin));
  }
  itens.sort(
    (a, b) => a.ini != b.ini ? a.ini.compareTo(b.ini) : b.fim.compareTo(a.fim),
  );

  final saida = <PosicaoNaGrade>[];
  var grupo = <({Ocorrencia o, int ini, int fim, int col})>[];
  var fimGrupo = -1;

  void fechar() {
    if (grupo.isEmpty) return;
    final total = grupo.map((e) => e.col).reduce((a, b) => a > b ? a : b) + 1;
    for (final e in grupo) {
      saida.add(
        PosicaoNaGrade(
          ocorrencia: e.o,
          coluna: e.col,
          totalColunas: total,
          topoMin: e.ini,
          alturaMin: e.fim - e.ini,
        ),
      );
    }
    grupo = [];
  }

  final fimPorColuna = <int>[];
  for (final it in itens) {
    if (grupo.isNotEmpty && it.ini >= fimGrupo) {
      fechar();
      fimPorColuna.clear();
      fimGrupo = -1;
    }
    var col = fimPorColuna.indexWhere((f) => f <= it.ini);
    if (col < 0) {
      col = fimPorColuna.length;
      fimPorColuna.add(it.fim);
    } else {
      fimPorColuna[col] = it.fim;
    }
    grupo.add((o: it.o, ini: it.ini, fim: it.fim, col: col));
    if (it.fim > fimGrupo) fimGrupo = it.fim;
  }
  fechar();
  return saida;
}
