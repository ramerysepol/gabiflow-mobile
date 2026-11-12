// Protocolo, sentimento e SLA do atendimento — paridade com
// chat/ProtocolBadge.tsx, SentimentIndicator.tsx e SLATimer.tsx da central web.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../domain/sentimento_visual.dart';
import '../../domain/sla_atendimento.dart';

String _semHash(String p) => p.replaceFirst(RegExp(r'^#'), '');

/// Texto discreto "#protocolo" para a lista de conversas.
class ProtocoloTexto extends StatelessWidget {
  const ProtocoloTexto(this.protocolo, {super.key});
  final String protocolo;

  @override
  Widget build(BuildContext context) => Text(
    '#${_semHash(protocolo)}',
    style: TextStyle(
      fontSize: 10,
      fontFamily: 'monospace',
      color: Theme.of(context).colorScheme.outline,
    ),
  );
}

/// Pilula "#protocolo" do cabecalho; toque copia (como o ProtocolBadge web).
class ProtocoloChip extends StatefulWidget {
  const ProtocoloChip(this.protocolo, {super.key});
  final String protocolo;

  @override
  State<ProtocoloChip> createState() => _ProtocoloChipState();
}

class _ProtocoloChipState extends State<ProtocoloChip> {
  bool _copiado = false;

  Future<void> _copiar() async {
    if (_copiado) return;
    await Clipboard.setData(ClipboardData(text: widget.protocolo));
    if (!mounted) return;
    setState(() => _copiado = true);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _copiado = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cor = _copiado ? cs.primary : cs.onSurfaceVariant;
    return Tooltip(
      message: 'Toque para copiar o protocolo',
      child: InkWell(
        onTap: _copiar,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: _copiado
                ? cs.primary.withValues(alpha: 0.12)
                : cs.surfaceContainerHighest.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _copiado ? cs.primary : cs.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_copiado) ...[
                Icon(Icons.check_rounded, size: 12, color: cor),
                const SizedBox(width: 3),
                Text(
                  'Copiado!',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                ),
              ] else
                Text(
                  '#${_semHash(widget.protocolo)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w500,
                    color: cor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ponto colorido + emoji do sentimento; toque mostra rotulo e score.
class SentimentoIndicador extends StatelessWidget {
  const SentimentoIndicador({
    super.key,
    required this.sentimento,
    this.score,
    this.trajetoria,
  });

  final String? sentimento;
  final double? score;
  final String? trajetoria;

  @override
  Widget build(BuildContext context) {
    final v = sentimentoVisual(sentimento);
    if (v == null)
      return const SizedBox.shrink(); // sem dados: nada (igual web)
    final cor = Color(v.corArgb);
    return Tooltip(
      triggerMode: TooltipTriggerMode.tap,
      message:
          '${v.label}\nScore: ${formatarScoreSentimento(score)} '
          '${setaTrajetoria(trajetoria)}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: cor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: cor.withValues(alpha: 0.4), blurRadius: 4),
                ],
              ),
            ),
            const SizedBox(width: 3),
            Text(v.emoji, style: const TextStyle(fontSize: 12, height: 1)),
          ],
        ),
      ),
    );
  }
}

/// Cronometro regressivo de SLA (1a resposta / resolucao), atualizado a cada
/// segundo. Metas todas cumpridas: so o check verde; sem metas: nada.
class SlaCronometro extends StatefulWidget {
  const SlaCronometro(this.metas, {super.key});
  final SlaMetas metas;

  @override
  State<SlaCronometro> createState() => _SlaCronometroState();
}

class _SlaCronometroState extends State<SlaCronometro> {
  Timer? _timer;
  bool _fase = false; // alterna a cada tick para o "pulso" quando critico

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _fase = !_fase);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(DateTime d) => DateFormat('dd/MM HH:mm').format(d.toLocal());

  String _detalhes(SlaMetas m) => [
    if (m.primeiraRespostaMeta != null)
      '1ª Resposta: ${_fmt(m.primeiraRespostaMeta!)}'
          '${m.primeiraRespostaCumprida == true ? ' ✓' : ''}',
    if (m.resolucaoMeta != null)
      'Resolução: ${_fmt(m.resolucaoMeta!)}'
          '${m.resolucaoCumprida == true ? ' ✓' : ''}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final m = widget.metas;
    if (!m.temMetas) return const SizedBox.shrink();
    const verde = Color(0xFF22C55E);
    if (m.todasCumpridas) {
      return const Tooltip(
        message: 'Todas as metas de SLA cumpridas',
        triggerMode: TooltipTriggerMode.tap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 14, color: verde),
            SizedBox(width: 2),
            Text(
              'SLA',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: verde,
              ),
            ),
          ],
        ),
      );
    }
    final ativo = calcularSlaAtivo(m, DateTime.now());
    if (ativo == null) return const SizedBox.shrink();
    final cor = switch (nivelCorSla(ativo)) {
      0 => verde,
      1 => const Color(0xFFEAB308),
      _ => const Color(0xFFEF4444),
    };
    return Tooltip(
      message: 'Metas de SLA\n${_detalhes(m)}',
      triggerMode: TooltipTriggerMode.tap,
      child: Opacity(
        opacity: ativo.pulsar && _fase ? 0.55 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cor.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule_rounded, size: 12, color: cor),
              const SizedBox(width: 4),
              Text(
                '${ativo.rotulo}: ${ativo.violado ? '-' : ''}'
                '${formatarRestanteSla(ativo.restante)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: cor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Faixa abaixo do titulo do chat: protocolo + SLA. Retorna `null`-equivalente
/// (use [FaixaAtendimento.temConteudo]) quando nao ha nada a mostrar.
class FaixaAtendimento extends StatelessWidget {
  const FaixaAtendimento({super.key, this.protocolo, required this.sla});
  final String? protocolo;
  final SlaMetas sla;

  static bool temConteudo(String? protocolo, SlaMetas sla) =>
      (protocolo != null && protocolo.isNotEmpty) || sla.temMetas;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
    child: Row(
      children: [
        if (protocolo != null && protocolo!.isNotEmpty)
          ProtocoloChip(protocolo!),
        const Spacer(),
        SlaCronometro(sla),
      ],
    ),
  );
}
