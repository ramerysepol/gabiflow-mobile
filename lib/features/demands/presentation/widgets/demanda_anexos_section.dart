import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/media/salvar_midia_service.dart';
import '../../../../core/media/visualizador_midia_tela.dart';
import '../../../../core/media/salvar_midia_ui.dart';
import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../providers/demanda_providers.dart';

/// Lista de anexos; tocar baixa (autenticado) e visualiza/compartilha.
class DemandaAnexosSection extends ConsumerWidget {
  const DemandaAnexosSection({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  String _tamanho(int? b) {
    if (b == null) return '';
    if (b < 1024) return '$b B';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
    return '${(b / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  Future<List<int>> _baixar(WidgetRef ref, DemandaAnexo a) =>
      ref.read(demandaDataSourceProvider).baixarAnexo(demanda.id, a.id);

  Future<void> _salvar(BuildContext context, WidgetRef ref, DemandaAnexo a) =>
      executarSalvar(context, () async {
        final bytes = await _baixar(ref, a);
        return SalvarMidiaService().salvarBytes(
          bytes,
          nome: a.nomeOriginal,
          mime: a.mime,
        );
      });

  Future<void> _compartilhar(
    BuildContext context,
    WidgetRef ref,
    DemandaAnexo a,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await _baixar(ref, a);
      await SalvarMidiaService().compartilharBytes(
        Uint8List.fromList(bytes),
        nome: a.nomeOriginal,
        mime: a.mime,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
    }
  }

  Future<void> _abrir(
    BuildContext context,
    WidgetRef ref,
    DemandaAnexo a,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Baixando arquivo...'),
        duration: Duration(seconds: 20),
      ),
    );
    try {
      final bytes = await ref
          .read(demandaDataSourceProvider)
          .baixarAnexo(demanda.id, a.id);
      messenger.hideCurrentSnackBar();
      if (!context.mounted) return;
      final dados = Uint8List.fromList(bytes);
      if (a.ehImagem) {
        final dir = await getTemporaryDirectory();
        final nome = a.nomeOriginal.replaceAll(RegExp(r'[^\w.\- ]'), '_');
        final f = await File('${dir.path}/$nome').writeAsBytes(dados);
        if (!context.mounted) return;
        await abrirVisualizadorMidia(
          context,
          titulo: a.nomeOriginal,
          local: f.path,
          nome: a.nomeOriginal,
          mime: a.mime ?? 'image/*',
          midia: InteractiveViewer(
            maxScale: 5,
            child: Center(child: Image.file(f)),
          ),
        );
      } else {
        final dir = await getTemporaryDirectory();
        final nome = a.nomeOriginal.replaceAll(RegExp(r'[^\w.\- ]'), '_');
        final f = await File('${dir.path}/$nome').writeAsBytes(dados);
        await Share.shareXFiles([XFile(f.path)], subject: a.nomeOriginal);
      }
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    if (demanda.anexos.isEmpty) {
      return Text(
        'Nenhum anexo.',
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      );
    }
    return Column(
      children: [
        for (final a in demanda.anexos)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              a.ehImagem
                  ? Icons.image_outlined
                  : Icons.insert_drive_file_outlined,
              color: cs.primary,
            ),
            title: Text(
              a.nomeOriginal,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              [
                a.tipo,
                _tamanho(a.tamanho),
              ].where((s) => s.isNotEmpty).join(' · '),
            ),
            trailing: PopupMenuButton<String>(
              tooltip: 'Ações do anexo',
              onSelected: (v) {
                if (v == 'abrir') _abrir(context, ref, a);
                if (v == 'salvar') _salvar(context, ref, a);
                if (v == 'compartilhar') _compartilhar(context, ref, a);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'abrir', child: Text('Abrir')),
                PopupMenuItem(value: 'salvar', child: Text('Salvar')),
                PopupMenuItem(
                  value: 'compartilhar',
                  child: Text('Compartilhar'),
                ),
              ],
            ),
            onTap: () => _abrir(context, ref, a),
          ),
      ],
    );
  }
}
