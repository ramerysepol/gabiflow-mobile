import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../providers/demanda_providers.dart';
import 'demanda_sheet_base.dart';

export 'demanda_sheet_editar.dart';
export 'demanda_sheet_encaminhamento.dart';

void _erro(BuildContext c, Object e) => ScaffoldMessenger.of(
  c,
).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));

/// Anexar arquivo: câmera, galeria ou arquivos.
class DemandaSheetAnexar extends ConsumerStatefulWidget {
  const DemandaSheetAnexar({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  ConsumerState<DemandaSheetAnexar> createState() => _AnexarState();
}

class _AnexarState extends ConsumerState<DemandaSheetAnexar> {
  static const _tipos = ['anexo', 'laudo', 'comprovante', 'foto'];
  String _tipo = 'anexo';
  bool _enviando = false;

  Future<void> _escolher(String origem) async {
    String? caminho;
    try {
      if (origem == 'arquivo') {
        caminho = (await FilePicker.pickFile())?.path;
      } else {
        final x = await ImagePicker().pickImage(
          source: origem == 'camera' ? ImageSource.camera : ImageSource.gallery,
          imageQuality: 82,
          maxWidth: 1920,
        );
        caminho = x?.path;
      }
    } catch (e) {
      if (mounted) _erro(context, e);
      return;
    }
    if (caminho == null || !mounted) return;
    setState(() => _enviando = true);
    try {
      await ref
          .read(demandaDataSourceProvider)
          .enviarAnexo(widget.demanda.id, caminho, tipo: _tipo);
      if (!mounted) return;
      demandaAtualizada(ref, widget.demanda.id);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      _erro(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DemandaSheetCorpo(
      titulo: 'Anexar',
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final t in _tipos)
              ChoiceChip(
                label: Text(t[0].toUpperCase() + t.substring(1)),
                selected: _tipo == t,
                onSelected: (_) => setState(() => _tipo = t),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_enviando)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Câmera'),
            onTap: () => _escolher('camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Galeria'),
            onTap: () => _escolher('galeria'),
          ),
          ListTile(
            leading: const Icon(Icons.insert_drive_file_outlined),
            title: const Text('Arquivo (PDF, documento)'),
            onTap: () => _escolher('arquivo'),
          ),
        ],
      ],
    );
  }
}
