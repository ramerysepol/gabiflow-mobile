import 'package:flutter/material.dart';

import '../../domain/aprendizado_logica.dart';

Color corQualidade(NivelQualidade n) => switch (n) {
  NivelQualidade.boa => const Color(0xFF22C55E),
  NivelQualidade.media => const Color(0xFFF59E0B),
  NivelQualidade.ruim => const Color(0xFFEF4444),
};

/// Rascunho de artigo: aprovar (com edicao do texto) ou rejeitar (com motivo).
class RascunhoCard extends StatefulWidget {
  const RascunhoCard({
    super.key,
    required this.r,
    required this.onAprovar,
    required this.onRejeitar,
  });
  final RascunhoConhecimento r;
  final Future<void> Function(int id, String conteudo) onAprovar;
  final Future<void> Function(int id, String motivo) onRejeitar;

  @override
  State<RascunhoCard> createState() => _State();
}

enum _Modo { parado, aprovando, rejeitando }

class _State extends State<RascunhoCard> {
  _Modo _modo = _Modo.parado;
  bool _ocupado = false;
  late final _conteudo = TextEditingController(text: widget.r.conteudo);
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _conteudo.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _rodar(Future<void> Function() f) async {
    setState(() => _ocupado = true);
    try {
      await f();
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final tt = Theme.of(context).textTheme;
    final cor = corQualidade(nivelQualidade(r.qualidade));
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.titulo,
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (r.categoria.isNotEmpty)
                  Chip(
                    label: Text(r.categoria),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (r.tags.isNotEmpty)
              Wrap(
                spacing: 6,
                children: [
                  for (final t in r.tags) Text('#$t', style: tt.bodySmall),
                ],
              ),
            const SizedBox(height: 8),
            if (_modo == _Modo.aprovando)
              TextField(
                controller: _conteudo,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Conteúdo do artigo',
                ),
              )
            else
              Text(r.conteudo, maxLines: 8, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Text(
              'Baseado em ${r.qaOrigem} conversa${r.qaOrigem == 1 ? '' : 's'} · qualidade ${fracaoPercentual(r.qualidade)}',
              style: tt.bodySmall,
            ),
            LinearProgressIndicator(
              value: r.qualidade.clamp(0, 1).toDouble(),
              color: cor,
              minHeight: 5,
            ),
            if (_modo == _Modo.rejeitando) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _motivo,
                decoration: const InputDecoration(
                  labelText: 'Motivo da rejeição (obrigatório)',
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (_modo == _Modo.parado) ...[
                  Expanded(
                    child: FilledButton(
                      onPressed: () => setState(() => _modo = _Modo.aprovando),
                      child: const Text('Aprovar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _modo = _Modo.rejeitando),
                      child: const Text('Rejeitar'),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: FilledButton(
                      onPressed: _ocupado
                          ? null
                          : () {
                              if (_modo == _Modo.aprovando) {
                                if (_conteudo.text.trim().isEmpty) return;
                                _rodar(
                                  () => widget.onAprovar(r.id, _conteudo.text),
                                );
                              } else {
                                if (_motivo.text.trim().isEmpty) return;
                                _rodar(
                                  () => widget.onRejeitar(
                                    r.id,
                                    _motivo.text.trim(),
                                  ),
                                );
                              }
                            },
                      child: Text(
                        _modo == _Modo.aprovando
                            ? 'Confirmar aprovação'
                            : 'Confirmar rejeição',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _ocupado
                        ? null
                        : () => setState(() => _modo = _Modo.parado),
                    child: const Text('Cancelar'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
