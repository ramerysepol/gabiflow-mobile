import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/regimento_modelos.dart';
import '../widgets/comuns.dart';

/// Adicionar documento: nome, tipo, descrição e o TEXTO (colado ou lido de um
/// arquivo .txt). O servidor gera os trechos e os embeddings e responde
/// quando termina (pode levar alguns segundos).
class RegimentoNovoPage extends ConsumerStatefulWidget {
  const RegimentoNovoPage({super.key});

  @override
  ConsumerState<RegimentoNovoPage> createState() => _State();
}

class _State extends ConsumerState<RegimentoNovoPage> {
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _texto = TextEditingController();
  String _tipo = 'regimento_interno';
  bool _enviando = false;

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _texto.dispose();
    super.dispose();
  }

  Future<void> _escolherArquivo() async {
    try {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      final caminho = f?.path;
      if (caminho == null) return;
      final texto = utf8.decode(
        await File(caminho).readAsBytes(),
        allowMalformed: true,
      );
      setState(() {
        _texto.text = texto;
        if (_nome.text.trim().isEmpty) {
          final base = caminho.split(RegExp(r'[\\/]')).last;
          _nome.text = base.replaceAll(
            RegExp(r'\.txt$', caseSensitive: false),
            '',
          );
        }
      });
    } catch (_) {
      if (mounted)
        avisar(context, 'Não foi possível ler o arquivo .txt.', erro: true);
    }
  }

  Future<void> _enviar() async {
    final erro = validarEnvioRegimento(nome: _nome.text, texto: _texto.text);
    if (erro != null) {
      avisar(context, erro, erro: true);
      return;
    }
    setState(() => _enviando = true);
    try {
      final r = await ref
          .read(regimentosRepositorioProvider)
          .enviar(
            nome: _nome.text,
            tipo: _tipo,
            descricao: _descricao.text,
            texto: _texto.text,
          );
      if (!mounted) return;
      avisar(
        context,
        'Documento indexado: ${r.trechos} trechos em ${r.segundos.toStringAsFixed(1)}s',
      );
      Navigator.of(context).pop(true);
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adicionar documento')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nome,
            enabled: !_enviando,
            decoration: const InputDecoration(
              labelText: 'Nome',
              hintText: 'Ex: Regimento Interno ALBA',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _tipo,
            decoration: const InputDecoration(
              labelText: 'Tipo',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final t in tiposRegimento)
                DropdownMenuItem(value: t.id, child: Text(t.rotulo)),
            ],
            onChanged: _enviando
                ? null
                : (v) => setState(() => _tipo = v ?? _tipo),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descricao,
            enabled: !_enviando,
            decoration: const InputDecoration(
              labelText: 'Descrição (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _enviando ? null : _escolherArquivo,
            icon: const Icon(Icons.attach_file_rounded),
            label: const Text('Escolher arquivo .txt'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _texto,
            enabled: !_enviando,
            minLines: 8,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Conteúdo do documento',
              helperText:
                  '${_texto.text.length} caracteres '
                  '(máx. $maxCaracteresRegimento)',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _enviando ? null : _enviar,
            icon: _enviando
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_rounded),
            label: Text(
              _enviando
                  ? 'Indexando… pode levar alguns segundos'
                  : 'Indexar documento',
            ),
          ),
        ],
      ),
    );
  }
}
