import 'package:flutter/material.dart';

import '../../domain/nota_logica.dart';
import '../../domain/vocabulario.dart';
import 'escolher_anexo.dart';

/// Origem do "Preencher com a nota": o anexo atual, uma foto nova (câmera ou
/// galeria) ou um arquivo de texto.
enum OrigemNota { anexo, camera, galeria, texto }

/// Comprovante a anexar: camera, galeria ou arquivo, com o tipo do documento,
/// e o "Preencher com a nota" (IA) por foto ou arquivo de texto.
class FormComprovante extends StatelessWidget {
  const FormComprovante({
    super.key,
    required this.caminho,
    required this.tipo,
    required this.exige,
    required this.onArquivo,
    required this.onTipo,
    required this.onRemover,
    this.onPreencherNota,
    this.lendoNota = false,
  });

  final String? caminho;
  final String tipo;
  final bool exige;
  final ValueChanged<String> onArquivo;
  final ValueChanged<String> onTipo;
  final VoidCallback onRemover;

  /// "Preencher com a nota" (IA); nulo sem permissão de criar.
  final ValueChanged<OrigemNota>? onPreencherNota;
  final bool lendoNota;

  Future<void> _escolher(BuildContext context, String origem) async {
    final c = await escolherAnexo(context, origem);
    if (c == null) return;
    onArquivo(c);
    // Foto recém-tirada do comprovante: oferece ler a nota automaticamente.
    if (origem == 'camera' &&
        onPreencherNota != null &&
        notaLegivelPelaIa(c.split(RegExp(r'[\\/]')).last) &&
        context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Preencher os campos lendo esta nota?'),
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Preencher',
              onPressed: () => onPreencherNota!(OrigemNota.anexo),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          exige
              ? 'Comprovante (exigido pela rubrica)'
              : 'Comprovante (opcional)',
          style: tt.labelLarge,
        ),
        const SizedBox(height: 8),
        if (caminho == null) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _escolher(context, 'camera'),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Câmera'),
              ),
              OutlinedButton.icon(
                onPressed: () => _escolher(context, 'galeria'),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeria'),
              ),
              OutlinedButton.icon(
                onPressed: () => _escolher(context, 'arquivo'),
                icon: const Icon(Icons.attach_file_rounded),
                label: const Text('Arquivo'),
              ),
            ],
          ),
          if (onPreencherNota != null) ...[
            const SizedBox(height: 12),
            Text(
              'Ou preencher o lançamento lendo a nota (IA)',
              style: tt.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: lendoNota
                      ? null
                      : () => onPreencherNota!(OrigemNota.camera),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Foto da nota'),
                ),
                OutlinedButton.icon(
                  onPressed: lendoNota
                      ? null
                      : () => onPreencherNota!(OrigemNota.galeria),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Foto da galeria'),
                ),
                OutlinedButton.icon(
                  onPressed: lendoNota
                      ? null
                      : () => onPreencherNota!(OrigemNota.texto),
                  icon: const Icon(Icons.text_snippet_outlined, size: 18),
                  label: const Text('Arquivo de texto'),
                ),
              ],
            ),
            if (lendoNota)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
          ],
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.description_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    caminho!.split(RegExp(r'[\\/]')).last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Remover anexo',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onRemover,
                ),
              ],
            ),
          ),
          if (onPreencherNota != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: _BotaoLerAnexo(
                nome: caminho!.split(RegExp(r'[\\/]')).last,
                lendo: lendoNota,
                onPressed: () => onPreencherNota!(OrigemNota.anexo),
              ),
            ),
          ],
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: tipo,
            decoration: const InputDecoration(labelText: 'Tipo do documento'),
            items: [
              for (final e in labelTipoDocumento.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) {
              if (v != null) onTipo(v);
            },
          ),
        ],
      ],
    );
  }
}

class _BotaoLerAnexo extends StatelessWidget {
  const _BotaoLerAnexo({
    required this.nome,
    required this.lendo,
    required this.onPressed,
  });

  final String nome;
  final bool lendo;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (!notaLegivelPelaIa(nome)) {
      // PDF/HEIC: o servidor não lê. Diz isso antes, em vez de depois do erro.
      return Text(
        'A IA lê foto (JPEG, PNG, WebP) e arquivo de texto. Este tipo de '
        'arquivo você preenche manualmente.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: lendo ? null : onPressed,
      icon: lendo
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.auto_awesome_rounded, size: 18),
      label: const Text('Preencher com a nota'),
    );
  }
}
