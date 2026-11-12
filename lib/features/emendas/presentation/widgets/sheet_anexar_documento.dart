import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../demands/presentation/widgets/demanda_sheet_base.dart';
import '../../../financeiro/domain/reducao_foto.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/tipos_anexo.dart';
import '../providers/emendas_providers.dart';

/// Escolhe tipo e origem (câmera, galeria ou arquivo) e envia. Devolve true
/// se anexou.
Future<bool> mostrarSheetAnexarDocumento(
  BuildContext context, {
  required int destinacaoId,
}) async {
  final r = await abrirSheetDemanda<bool>(
    context,
    (_) => _SheetAnexar(destinacaoId: destinacaoId),
  );
  return r ?? false;
}

class _SheetAnexar extends ConsumerStatefulWidget {
  const _SheetAnexar({required this.destinacaoId});
  final int destinacaoId;

  @override
  ConsumerState<_SheetAnexar> createState() => _State();
}

class _State extends ConsumerState<_SheetAnexar> {
  String _tipo = 'outro';
  bool _publico = false;
  bool _enviando = false;
  String? _erro;

  Future<void> _escolher(String origem) async {
    String? caminho;
    try {
      if (origem == 'arquivo') {
        caminho = (await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: extensoesAnexo,
        ))?.path;
      } else {
        final x = await ImagePicker().pickImage(
          source: origem == 'camera' ? ImageSource.camera : ImageSource.gallery,
        );
        caminho = x?.path;
      }
    } catch (e) {
      if (mounted) setState(() => _erro = mensagemErroEmenda(e));
      return;
    }
    if (caminho == null || !mounted) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      // Foto de obra grande: reduz antes (o nginx pode recusar upload grande).
      caminho = await prepararFotoParaEnvio(caminho);
      final erroArquivo = validarAnexo(
        caminho.split(RegExp(r'[\\/]')).last,
        await File(caminho).length(),
      );
      if (erroArquivo != null) {
        if (mounted) {
          setState(() {
            _enviando = false;
            _erro = erroArquivo;
          });
        }
        return;
      }
      await ref
          .read(emendasDataSourceProvider)
          .anexarDocumento(
            widget.destinacaoId,
            caminho: caminho,
            tipo: _tipo,
            publico: _tipo == 'foto' && _publico,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = mensagemErroEmenda(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DemandaSheetCorpo(
      titulo: 'Anexar documento',
      subtitulo: 'PDF, imagens e documentos · até $textoLimiteAnexo',
      children: [
        DropdownButtonFormField<String>(
          initialValue: _tipo,
          decoration: const InputDecoration(
            labelText: 'Tipo do documento',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final t in rotuloTipoDocumentoEmenda.entries)
              DropdownMenuItem(value: t.key, child: Text(t.value)),
          ],
          onChanged: _enviando
              ? null
              : (v) => setState(() => _tipo = v ?? _tipo),
        ),
        if (_tipo == 'foto')
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Foto pública'),
            subtitle: const Text('Aparece na página da destinação e na placa.'),
            value: _publico,
            onChanged: _enviando ? null : (v) => setState(() => _publico = v),
          ),
        const SizedBox(height: 12),
        if (_enviando)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Row(
            children: [
              for (final (origem, icone, nome) in const [
                ('camera', Icons.photo_camera_outlined, 'Câmera'),
                ('galeria', Icons.photo_library_outlined, 'Galeria'),
                ('arquivo', Icons.folder_open_outlined, 'Arquivo'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: OutlinedButton.icon(
                      onPressed: () => _escolher(origem),
                      icon: Icon(icone, size: 18),
                      label: Text(nome),
                    ),
                  ),
                ),
            ],
          ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_erro!, style: TextStyle(color: cs.error)),
          ),
      ],
    );
  }
}
