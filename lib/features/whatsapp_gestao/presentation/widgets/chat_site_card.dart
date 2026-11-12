import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/canais_logica.dart';
import 'dialogos_gestao.dart';
import 'gestao_comuns.dart';

/// Chat do site: personaliza cor/titulo e copia o codigo de instalacao.
/// Como na web, nao ha gravacao no servidor: so gera o trecho para o site.
class ChatSiteCard extends StatefulWidget {
  const ChatSiteCard({super.key, required this.subdominio});
  final String subdominio;
  @override
  State<ChatSiteCard> createState() => _State();
}

class _State extends State<ChatSiteCard> {
  final _cor = TextEditingController(text: '#16A34A');
  final _titulo = TextEditingController(text: 'Atendimento');

  @override
  void dispose() {
    _cor.dispose();
    _titulo.dispose();
    super.dispose();
  }

  Color? get _corAtual {
    if (!corValida(_cor.text)) return null;
    return Color(int.parse('FF${_cor.text.trim().substring(1)}', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final codigo = codigoWidgetSite(
      subdominio: widget.subdominio,
      cor: _cor.text,
      titulo: _titulo.text,
    );
    return CartaoSecao(
      titulo: 'Chat do site',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cor,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Cor (#RRGGBB)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    errorText: corValida(_cor.text) ? null : 'Cor inválida',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              CircleAvatar(
                backgroundColor: _corAtual ?? Colors.grey,
                radius: 18,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _titulo,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Título do chat',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          const Text('Cole este código no site, antes do </body>:'),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              codigo,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: !corValida(_cor.text)
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: codigo));
                    if (context.mounted) avisar(context, 'Código copiado');
                  },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copiar código'),
          ),
        ],
      ),
    );
  }
}
