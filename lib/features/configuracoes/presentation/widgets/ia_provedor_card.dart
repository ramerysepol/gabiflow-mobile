import 'package:flutter/material.dart';

import '../../domain/ia_modelos.dart';

/// Um provedor de IA (Claude/OpenAI): situação, campo para colar/substituir a
/// chave e remover. A chave salva NUNCA é exibida (nem mascarada): só o
/// estado "configurada". O texto digitado é enviado apenas ao tocar em Salvar.
class IaProvedorCard extends StatefulWidget {
  const IaProvedorCard({
    super.key,
    required this.status,
    required this.podeEditar,
    required this.ocupado,
    required this.aoSalvar,
    required this.aoRemover,
  });

  final StatusProvedor status;
  final bool podeEditar;
  final bool ocupado;

  /// Devolve true se salvou (o campo é limpo).
  final Future<bool> Function(String chave) aoSalvar;
  final VoidCallback aoRemover;

  @override
  State<IaProvedorCard> createState() => _State();
}

class _State extends State<IaProvedorCard> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _data(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal();
    if (d == null) return '';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = widget.status;
    final sit = st.situacao;
    final cor = switch (sit.tom) {
      'ok' => Colors.green.shade700,
      'aviso' => Colors.amber.shade800,
      _ => cs.error,
    };
    return Card(
      elevation: 0,
      color: cs.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    st.rotulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (st.chaveCliente)
                  Chip(
                    avatar: Icon(
                      Icons.check_circle,
                      size: 16,
                      color: Colors.green.shade700,
                    ),
                    label: const Text('Chave configurada'),
                    visualDensity: VisualDensity.compact,
                  )
                else
                  const Chip(
                    label: Text('Chave não configurada'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(sit.texto, style: TextStyle(fontSize: 12.5, color: cor)),
            if (st.chaveCliente && _data(st.atualizadoEm).isNotEmpty)
              Text(
                'Atualizada em ${_data(st.atualizadoEm)}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            if (widget.podeEditar) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _ctrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enableInteractiveSelection: true,
                autofillHints: const [],
                keyboardType: TextInputType.visiblePassword,
                enabled: !widget.ocupado,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  labelText: st.chaveCliente
                      ? 'Colar nova chave para substituir'
                      : 'Colar a chave de API',
                  hintText: st.provider == 'anthropic'
                      ? 'sk-ant-...'
                      : 'sk-...',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          (widget.ocupado || !chaveIaPareceValida(_ctrl.text))
                          ? null
                          : () async {
                              final ok = await widget.aoSalvar(_ctrl.text);
                              if (ok) _ctrl.clear();
                              if (mounted) setState(() {});
                            },
                      icon: widget.ocupado
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.vpn_key_outlined),
                      label: Text(
                        st.chaveCliente ? 'Substituir' : 'Salvar e validar',
                      ),
                    ),
                  ),
                  if (st.chaveCliente) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Remover a chave do gabinete',
                      onPressed: widget.ocupado ? null : widget.aoRemover,
                      icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
