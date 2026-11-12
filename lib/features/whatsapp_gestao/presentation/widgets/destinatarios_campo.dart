import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gestao_http.dart';
import '../../domain/campanha_logica.dart';
import '../providers/gestao_providers.dart';

/// Lista de destinatarios (um por linha), importacao de CSV e resumo.
/// Mesmo formato da web: "telefone,variavel1,variavel2" (aceita ';').
class DestinatariosCampo extends ConsumerStatefulWidget {
  const DestinatariosCampo({
    super.key,
    required this.controlador,
    required this.variaveis,
    required this.onMudou,
  });
  final TextEditingController controlador;
  final int variaveis;
  final VoidCallback onMudou;

  @override
  ConsumerState<DestinatariosCampo> createState() => _DestinatariosCampoState();
}

class _DestinatariosCampoState extends ConsumerState<DestinatariosCampo> {
  bool _validando = false;

  String get _exemplo => switch (widget.variaveis) {
    0 => '5571999998888\n5571999997777',
    1 => '5571999998888,João\n5571999997777,Maria',
    _ =>
      '5571999998888,${List.generate(widget.variaveis, (i) => 'valor${i + 1}').join(',')}',
  };

  Future<void> _importar() async {
    final msg = ScaffoldMessenger.of(context);
    try {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'txt'],
      );
      final caminho = f?.path;
      if (caminho == null) return;
      final texto = await File(caminho).readAsString();
      widget.controlador.text = texto;
      widget.onMudou();
    } catch (_) {
      msg.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível ler o arquivo. Use CSV ou TXT em UTF-8.',
          ),
        ),
      );
    }
  }

  Future<void> _validar() async {
    final msg = ScaffoldMessenger.of(context);
    final lista = lerDestinatarios(widget.controlador.text);
    setState(() => _validando = true);
    try {
      final semZap =
          (await ref.read(gestaoDataSourceProvider).numerosSemWhatsapp([
            for (final d in lista) telefoneParaMeta(d.telefone),
          ])).toSet();
      if (!mounted) return;
      if (semZap.isEmpty) {
        msg.showSnackBar(
          const SnackBar(content: Text('Todos os números têm WhatsApp.')),
        );
        return;
      }
      final remover = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Números sem WhatsApp'),
          content: Text(
            '${semZap.length} número(s) não têm WhatsApp. Remover da lista?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Manter'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remover'),
            ),
          ],
        ),
      );
      if (remover == true) {
        final mantidas = widget.controlador.text.split(RegExp(r'\r?\n')).where((
          l,
        ) {
          final p = lerDestinatarios(l);
          return p.isEmpty ||
              !semZap.contains(telefoneParaMeta(p.first.telefone));
        });
        widget.controlador.text = mantidas.join('\n');
        widget.onMudou();
      }
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text(textoErro(e))));
    } finally {
      if (mounted) setState(() => _validando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lista = lerDestinatarios(widget.controlador.text);
    final r = resumirDestinatarios(lista, variaveisExigidas: widget.variaveis);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controlador,
          minLines: 5,
          maxLines: 10,
          keyboardType: TextInputType.multiline,
          onChanged: (_) => widget.onMudou(),
          decoration: InputDecoration(
            labelText: 'Destinatários *',
            alignLabelWithHint: true,
            hintText: _exemplo,
            helperText:
                'Um por linha: telefone com DDD${widget.variaveis > 0 ? ' e as variáveis separadas por vírgula' : ''}.',
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              onPressed: _importar,
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Importar CSV'),
            ),
            OutlinedButton.icon(
              onPressed: _validando || lista.isEmpty ? null : _validar,
              icon: _validando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.verified_outlined),
              label: const Text('Validar WhatsApp'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (r.total > 0)
          Text(
            '${r.total} destinatário(s) · ${r.validos} válido(s)'
            '${r.invalidos > 0 ? ' · ${r.invalidos} com telefone inválido (serão ignorados)' : ''}'
            '${r.duplicados > 0 ? ' · ${r.duplicados} repetido(s)' : ''}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (r.semVariaveis > 0)
          Text(
            '${r.semVariaveis} linha(s) sem todas as ${widget.variaveis} variável(is).',
            style: TextStyle(color: cs.error, fontSize: 12),
          ),
        if (r.excedeLimite)
          Text(
            'Limite máximo de $limiteDestinatariosCampanha destinatários por campanha.',
            style: TextStyle(color: cs.error, fontSize: 12),
          ),
      ],
    );
  }
}
