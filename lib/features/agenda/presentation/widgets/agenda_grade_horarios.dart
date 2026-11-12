import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/agenda_status.dart';
import '../../data/models/agenda_tipos.dart';
import '../../domain/ocorrencias.dart';
import '../../domain/visao_agenda.dart';

const double _alturaHora = 56;
const double _larguraHoras = 40;

/// Grade de horarios (visoes Dia e Semana): uma coluna por dia, eventos
/// posicionados pelo horario e coloridos pelo tipo, como timeGridDay e
/// timeGridWeek do painel. Eventos de dia inteiro ficam numa faixa no topo.
class AgendaGradeHorarios extends StatelessWidget {
  const AgendaGradeHorarios({
    super.key,
    required this.dias,
    required this.porDia,
    required this.aoAbrir,
    required this.aoSegurar,
    this.aoTocarDia,
    this.chaveManha,
  });

  final List<DateTime> dias;
  final Map<DateTime, List<Ocorrencia>> porDia;
  final void Function(Ocorrencia) aoAbrir;
  final void Function(Ocorrencia) aoSegurar;

  /// Toque no cabecalho do dia (na semana leva para a visao Dia).
  final void Function(DateTime)? aoTocarDia;

  /// Marca a linha das 07:00 para a pagina rolar ate' la' ao abrir.
  final GlobalKey? chaveManha;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hoje = apenasDia(DateTime.now());
    final diaTodo = [
      for (final d in dias)
        (porDia[apenasDia(d)] ?? const <Ocorrencia>[])
            .where((o) => o.diaTodo)
            .toList(),
    ];
    final temDiaTodo = diaTodo.any((l) => l.isNotEmpty);

    return Column(
      children: [
        _Cabecalho(dias: dias, hoje: hoje, aoTocarDia: aoTocarDia),
        if (temDiaTodo)
          _FaixaDiaTodo(
            listas: diaTodo,
            aoAbrir: aoAbrir,
            aoSegurar: aoSegurar,
          ),
        Divider(height: 1, color: cs.outlineVariant),
        SizedBox(
          height: _alturaHora * 24,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ColunaHoras(chaveManha: chaveManha),
              for (final d in dias)
                Expanded(
                  child: _ColunaDia(
                    dia: d,
                    ehHoje: apenasDia(d) == hoje,
                    posicoes: posicionarNaGrade(
                      porDia[apenasDia(d)] ?? const [],
                      d,
                    ),
                    detalhado: dias.length == 1,
                    aoAbrir: aoAbrir,
                    aoSegurar: aoSegurar,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({
    required this.dias,
    required this.hoje,
    required this.aoTocarDia,
  });

  final List<DateTime> dias;
  final DateTime hoje;
  final void Function(DateTime)? aoTocarDia;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (dias.length == 1) return const SizedBox.shrink();
    return Row(
      children: [
        const SizedBox(width: _larguraHoras),
        for (final d in dias)
          Expanded(
            child: InkWell(
              onTap: aoTocarDia == null ? null : () => aoTocarDia!(d),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Text(
                      DateFormat(
                        'EEE',
                        'pt_BR',
                      ).format(d).replaceAll('.', '').toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: apenasDia(d) == hoje
                          ? cs.primary
                          : Colors.transparent,
                      child: Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: apenasDia(d) == hoje
                              ? cs.onPrimary
                              : cs.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FaixaDiaTodo extends StatelessWidget {
  const _FaixaDiaTodo({
    required this.listas,
    required this.aoAbrir,
    required this.aoSegurar,
  });

  final List<List<Ocorrencia>> listas;
  final void Function(Ocorrencia) aoAbrir;
  final void Function(Ocorrencia) aoSegurar;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: _larguraHoras),
        for (final l in listas)
          Expanded(
            child: Column(
              children: [
                for (final o in l)
                  GestureDetector(
                    onTap: () => aoAbrir(o),
                    onLongPress: () => aoSegurar(o),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(1, 1, 1, 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: agendaTipoDe(o.evento.type).cor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        o.evento.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ColunaHoras extends StatelessWidget {
  const _ColunaHoras({this.chaveManha});

  final GlobalKey? chaveManha;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: _larguraHoras,
      child: Stack(
        children: [
          for (var h = 1; h < 24; h++)
            Positioned(
              top: h * _alturaHora - 7,
              right: 4,
              child: Text(
                '${h.toString().padLeft(2, '0')}:00',
                style: TextStyle(fontSize: 9.5, color: cs.onSurfaceVariant),
              ),
            ),
          if (chaveManha != null)
            Positioned(
              top: 7 * _alturaHora,
              left: 0,
              child: SizedBox(key: chaveManha, width: 1, height: 1),
            ),
        ],
      ),
    );
  }
}

class _ColunaDia extends StatelessWidget {
  const _ColunaDia({
    required this.dia,
    required this.ehHoje,
    required this.posicoes,
    required this.detalhado,
    required this.aoAbrir,
    required this.aoSegurar,
  });

  final DateTime dia;
  final bool ehHoje;
  final List<PosicaoNaGrade> posicoes;
  final bool detalhado;
  final void Function(Ocorrencia) aoAbrir;
  final void Function(Ocorrencia) aoSegurar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final largura = c.maxWidth;
        final agora = DateTime.now();
        return Container(
          decoration: BoxDecoration(
            color: ehHoje ? cs.primary.withValues(alpha: 0.05) : null,
            border: Border(left: BorderSide(color: cs.outlineVariant)),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (var h = 1; h < 24; h++)
                Positioned(
                  top: h * _alturaHora,
                  left: 0,
                  right: 0,
                  child: Divider(height: 1, color: cs.outlineVariant),
                ),
              for (final p in posicoes)
                Positioned(
                  top: p.topoMin * _alturaHora / 60,
                  left: largura * p.coluna / p.totalColunas,
                  width: largura / p.totalColunas - 1,
                  height: (p.alturaMin * _alturaHora / 60 - 1).clamp(16, 2000),
                  child: _Bloco(
                    posicao: p,
                    detalhado: detalhado,
                    aoAbrir: aoAbrir,
                    aoSegurar: aoSegurar,
                  ),
                ),
              if (ehHoje)
                Positioned(
                  top: (agora.hour * 60 + agora.minute) * _alturaHora / 60,
                  left: 0,
                  right: 0,
                  child: Container(height: 2, color: Colors.redAccent),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Bloco extends StatelessWidget {
  const _Bloco({
    required this.posicao,
    required this.detalhado,
    required this.aoAbrir,
    required this.aoSegurar,
  });

  final PosicaoNaGrade posicao;
  final bool detalhado;
  final void Function(Ocorrencia) aoAbrir;
  final void Function(Ocorrencia) aoSegurar;

  @override
  Widget build(BuildContext context) {
    final o = posicao.ocorrencia;
    final cor = agendaTipoDe(o.evento.type).cor;
    final cancelado = agendaStatusDe(o.evento.status)?.valor == 'canceled';
    final hora = DateFormat('HH:mm');
    return GestureDetector(
      onTap: () => aoAbrir(o),
      onLongPress: () => aoSegurar(o),
      child: Opacity(
        opacity: cancelado ? 0.55 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(4),
            border: Border(
              left: BorderSide(
                color: Color.lerp(cor, Colors.black, 0.25)!,
                width: 3,
              ),
            ),
          ),
          child: ClipRect(
            child: Text(
              detalhado
                  ? '${hora.format(o.inicio)} ${o.evento.titulo}'
                  : o.evento.titulo,
              style: TextStyle(
                color: Colors.white,
                fontSize: detalhado ? 11.5 : 10,
                fontWeight: FontWeight.w600,
                decoration: cancelado ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
