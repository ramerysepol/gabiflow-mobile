import 'package:flutter/material.dart';

import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

const _icones = <String, (IconData, Color)>{
  'criada': (Icons.add_circle_outline, Color(0xFF0284C7)),
  'status': (Icons.swap_horiz, Color(0xFF2563EB)),
  'comentario': (Icons.chat_bubble_outline, Color(0xFF64748B)),
  'documento': (Icons.attach_file, Color(0xFF64748B)),
  'importacao': (Icons.cloud_download_outlined, Color(0xFF7C3AED)),
  'aviso_enviado': (Icons.send_outlined, Color(0xFF059669)),
  'edicao': (Icons.edit_outlined, Color(0xFF64748B)),
  'prazo': (Icons.schedule, Color(0xFFEA580C)),
  'vinculo': (Icons.link, Color(0xFFD97706)),
};

/// Linha do tempo com caixa de comentário (e opção "visível ao público").
class DetalheTimeline extends StatefulWidget {
  const DetalheTimeline({
    super.key,
    required this.eventos,
    required this.podeComentar,
    required this.aoComentar,
    this.titulo = 'Linha do tempo',
  });

  final String titulo;

  final List<EventoEmenda> eventos;
  final bool podeComentar;

  /// Devolve true se registrou (só então a caixa é limpa).
  final Future<bool> Function(String texto, bool visivelPublico) aoComentar;

  @override
  State<DetalheTimeline> createState() => _State();
}

class _State extends State<DetalheTimeline> {
  final _texto = TextEditingController();
  bool _publico = false;
  bool _enviando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final t = _texto.text.trim();
    if (t.isEmpty || _enviando) return;
    setState(() => _enviando = true);
    try {
      final ok = await widget.aoComentar(t, _publico);
      if (ok) {
        _texto.clear();
        _publico = false;
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: widget.titulo,
      icone: Icons.timeline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.podeComentar) ...[
            TextField(
              controller: _texto,
              minLines: 2,
              maxLines: 5,
              maxLength: 5000,
              decoration: const InputDecoration(
                hintText: 'Escreva um comentário interno ou uma atualização…',
                border: OutlineInputBorder(),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Visível na página pública'),
                    value: _publico,
                    onChanged: (v) => setState(() => _publico = v),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _enviando ? null : _enviar,
                  icon: _enviando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, size: 18),
                  label: const Text('Comentar'),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (widget.eventos.isEmpty)
            const VazioCartao('Nenhum evento registrado.')
          else
            for (final e in widget.eventos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Icone(tipo: e.tipo),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                if (e.usuario != null)
                                  TextSpan(
                                    text: '${e.usuario!.nome} ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                TextSpan(text: e.descricao),
                              ],
                            ),
                            style: tt.bodyMedium,
                          ),
                          if (e.textoExtra != null)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(e.textoExtra!, style: tt.bodySmall),
                            ),
                          Row(
                            children: [
                              Text(
                                tempoRelativo(e.criadoEm),
                                style: tt.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              if (e.visivelPublico) ...[
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.public,
                                  size: 12,
                                  color: Color(0xFF059669),
                                ),
                                const Text(
                                  ' público',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Icone extends StatelessWidget {
  const _Icone({required this.tipo});
  final String tipo;

  @override
  Widget build(BuildContext context) {
    final (icone, cor) = _icones[tipo] ?? _icones['comentario']!;
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(icone, size: 16, color: cor),
    );
  }
}
