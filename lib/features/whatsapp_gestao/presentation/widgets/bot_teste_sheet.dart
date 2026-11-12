// Chat de teste do bot (POST /api/whatsapp/ai/bot/chat), como a web.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gestao_http.dart';
import '../providers/bot_providers.dart';

Future<void> abrirTesteBot(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const _Teste(),
);

class _Teste extends ConsumerStatefulWidget {
  const _Teste();
  @override
  ConsumerState<_Teste> createState() => _State();
}

class _State extends ConsumerState<_Teste> {
  final _c = TextEditingController();
  final List<(bool, String)> _msgs = [];
  bool _enviando = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final t = _c.text.trim();
    if (t.isEmpty || _enviando) return;
    setState(() {
      _msgs.add((true, t));
      _enviando = true;
      _c.clear();
    });
    try {
      final r = await ref.read(botDataSourceProvider).testar(t);
      final fontes = r.fontes.isEmpty
          ? ''
          : '\n\nFontes: ${r.fontes.join('; ')}';
      setState(
        () => _msgs.add((
          false,
          '${r.resposta}\n\n(${r.tokens} tokens, ${r.ms} ms)$fontes',
        )),
      );
    } catch (e) {
      setState(() => _msgs.add((false, 'Erro: ${textoErro(e)}')));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Text(
              'Testar o bot',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Usa a IA configurada e gera consumo de tokens. Não envia nada a clientes.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final (eu, t) in _msgs)
                    Align(
                      alignment: eu
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(10),
                        constraints: const BoxConstraints(maxWidth: 300),
                        decoration: BoxDecoration(
                          color: eu
                              ? cs.primaryContainer
                              : cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: SelectableText(t),
                      ),
                    ),
                  if (_enviando)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    onSubmitted: (_) => _enviar(),
                    decoration: const InputDecoration(
                      hintText: 'Mensagem de teste',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _enviando ? null : _enviar,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
