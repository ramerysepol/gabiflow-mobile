import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/template_logica.dart';
import '../providers/templates_providers.dart';

/// Risco de reclassificacao pela Meta (web: template-risk-analyzer.tsx).
/// Reanalisa 600 ms depois da ultima alteracao do texto/categoria.
class AnaliseRiscoPainel extends ConsumerStatefulWidget {
  const AnaliseRiscoPainel({
    super.key,
    required this.texto,
    required this.categoria,
  });
  final String texto;
  final String categoria;

  @override
  ConsumerState<AnaliseRiscoPainel> createState() => _State();
}

class _State extends ConsumerState<AnaliseRiscoPainel> {
  Timer? _timer;
  AnaliseRisco? _analise;
  bool _carregando = false;

  @override
  void initState() {
    super.initState();
    _agendar();
  }

  @override
  void didUpdateWidget(covariant AnaliseRiscoPainel old) {
    super.didUpdateWidget(old);
    if (old.texto != widget.texto || old.categoria != widget.categoria)
      _agendar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _agendar() {
    _timer?.cancel();
    if (widget.texto.trim().length < 5) {
      setState(() => _analise = null);
      return;
    }
    _timer = Timer(const Duration(milliseconds: 600), _analisar);
  }

  Future<void> _analisar() async {
    setState(() => _carregando = true);
    try {
      final texto = widget.texto;
      final a = await ref
          .read(templatesDataSourceProvider)
          .analisarRisco(texto, widget.categoria);
      if (mounted && texto == widget.texto) setState(() => _analise = a);
    } catch (_) {
      // a web tambem ignora falha da analise
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Color _cor(String nivel) => switch (nivel) {
    'low' => const Color(0xFF16A34A),
    'medium' => const Color(0xFFCA8A04),
    'high' => const Color(0xFFEA580C),
    _ => const Color(0xFFDC2626),
  };

  @override
  Widget build(BuildContext context) {
    final a = _analise;
    if (a == null) {
      return _carregando
          ? const LinearProgressIndicator()
          : const SizedBox.shrink();
    }
    final cor = _cor(a.nivel);
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .08),
        border: Border.all(color: cor.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, color: cor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Risco ${rotuloNivelRisco(a.nivel)} · ${a.pontuacao}/100',
                  style: tt.titleSmall?.copyWith(
                    color: cor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_carregando)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Chance de aprovação: ${a.probAprovacao}%', style: tt.bodySmall),
          if (a.serReclassificado)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'A Meta pode reclassificar de ${rotuloCategoriaTemplate(a.categoriaPedida)} '
                'para ${rotuloCategoriaTemplate(a.categoriaPrevista)}.',
                style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          if (a.resumo.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(a.resumo, style: tt.bodySmall),
          ],
          if (a.fatores.isNotEmpty ||
              a.positivos.isNotEmpty ||
              a.sugestoes.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Detalhes', style: TextStyle(fontSize: 13)),
              children: [
                for (final f in a.fatores)
                  _Linha(
                    Icons.warning_amber_rounded,
                    cor,
                    f.titulo,
                    f.descricao,
                    f.sugestao,
                  ),
                for (final f in a.positivos)
                  _Linha(
                    Icons.check_circle_outline,
                    const Color(0xFF16A34A),
                    f.titulo,
                    f.descricao,
                    null,
                  ),
                for (final s in a.sugestoes)
                  _Linha(
                    Icons.lightbulb_outline,
                    Colors.amber.shade700,
                    s,
                    '',
                    null,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(
    this.icone,
    this.cor,
    this.titulo,
    this.descricao,
    this.sugestao,
  );
  final IconData icone;
  final Color cor;
  final String titulo;
  final String descricao;
  final String? sugestao;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 16, color: cor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (descricao.isNotEmpty)
                Text(descricao, style: const TextStyle(fontSize: 12)),
              if (sugestao != null && sugestao!.isNotEmpty)
                Text(
                  'Sugestão: $sugestao',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
