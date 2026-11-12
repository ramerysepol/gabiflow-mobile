import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../whatsapp/presentation/providers/whatsapp_providers.dart';
import '../../data/gestao_http.dart';
import '../../data/models/campanha_models.dart';
import '../../domain/campanha_logica.dart';

String _rotuloCategoria(String c) => switch (c.toUpperCase()) {
  'MARKETING' => 'Marketing',
  'AUTHENTICATION' => 'Autenticação',
  _ => 'Utilidade',
};

/// Escolha do template aprovado + previa + midia do cabecalho (so imagem no app).
class TemplateCampo extends ConsumerStatefulWidget {
  const TemplateCampo({
    super.key,
    required this.templates,
    required this.escolhido,
    required this.midiaUrl,
    required this.onTemplate,
    required this.onMidia,
  });
  final List<TemplateCampanha> templates;
  final TemplateCampanha? escolhido;
  final String? midiaUrl;
  final ValueChanged<TemplateCampanha?> onTemplate;
  final ValueChanged<String?> onMidia;

  @override
  ConsumerState<TemplateCampo> createState() => _TemplateCampoState();
}

class _TemplateCampoState extends ConsumerState<TemplateCampo> {
  bool _enviando = false;

  Future<void> _escolherImagem() async {
    final msg = ScaffoldMessenger.of(context);
    try {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (f == null) return;
      setState(() => _enviando = true);
      final url = await ref
          .read(whatsappDataSourceProvider)
          .uploadMedia(f.path);
      widget.onMidia(url);
    } catch (e) {
      msg.showSnackBar(
        SnackBar(content: Text('Falha ao enviar imagem. ${textoErro(e)}')),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.escolhido;
    final cs = Theme.of(context).colorScheme;
    final midia = t == null ? null : midiaDoCabecalho(t.componentes);
    final vars = t == null ? 0 : contarVariaveisTemplate(t.componentes);

    if (widget.templates.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.tertiaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Nenhum template aprovado disponível. Crie e aguarde a aprovação em WhatsApp > Templates Meta (painel web).',
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: t?.chave,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Template aprovado pela Meta *',
          ),
          items: [
            for (final x in widget.templates)
              DropdownMenuItem(
                value: x.chave,
                child: Text(
                  '${_rotuloCategoria(x.categoria)} · ${x.nome} (${contarVariaveisTemplate(x.componentes)} var)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (k) {
            widget.onTemplate(
              widget.templates.where((x) => x.chave == k).firstOrNull,
            );
            widget.onMidia(null);
          },
        ),
        if (t != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(corpoDoTemplate(t.componentes, reserva: t.texto)),
          ),
          if (vars > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Este template tem $vars variável(is): cada linha de destinatário precisa de $vars valor(es) depois do telefone.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (midia != null) ...[
            const SizedBox(height: AppSpacing.sm),
            if (midia != 'IMAGE')
              Text(
                'Este template exige ${midia == 'VIDEO' ? 'um vídeo' : 'um documento'} no cabeçalho, o que só dá para anexar pelo painel web.',
                style: TextStyle(color: cs.error),
              )
            else if (widget.midiaUrl != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: widget.midiaUrl!.startsWith('http')
                      ? Image.network(
                          widget.midiaUrl!,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image_outlined),
                        )
                      : Image.file(
                          File(widget.midiaUrl!),
                          width: 48,
                          height: 48,
                        ),
                ),
                title: const Text('Imagem do cabeçalho anexada'),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => widget.onMidia(null),
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _enviando ? null : _escolherImagem,
                icon: _enviando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.image_outlined),
                label: const Text('Anexar imagem do cabeçalho *'),
              ),
          ],
        ],
      ],
    );
  }
}
