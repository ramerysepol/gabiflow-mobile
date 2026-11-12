import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/qrcode_modelos.dart';
import '../widgets/comuns.dart';

/// QR Code do link público de cadastro do evento: imagem, copiar/compartilhar
/// o link e abrir/compartilhar o PDF gerado pelo servidor.
class QrcodeDetalhePage extends ConsumerStatefulWidget {
  const QrcodeDetalhePage({super.key, required this.qrcode});
  final QrcodeEvento qrcode;

  @override
  ConsumerState<QrcodeDetalhePage> createState() => _State();
}

class _State extends ConsumerState<QrcodeDetalhePage> {
  bool _baixando = false;

  Future<void> _pdf({required bool compartilhar}) async {
    final origem = _origem();
    setState(() => _baixando = true);
    try {
      final f = await ref
          .read(qrcodeRepositorioProvider)
          .baixarPdf(widget.qrcode);
      if (!mounted) return;
      if (compartilhar) {
        await compartilharArquivo(
          f,
          assunto: widget.qrcode.evento,
          origem: origem,
        );
      } else {
        await abrirPdf(f);
      }
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } on ArquivoRemotoException catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _baixando = false);
    }
  }

  Rect? _origem() {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.qrcode;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(q.evento)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (q.urlCadastro.isEmpty)
            const CaixaAviso(
              'O servidor não devolveu o link deste QR Code.',
              alerta: true,
            )
          else
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: QrImageView(
                  data: q.urlCadastro,
                  version: QrVersions.auto,
                  size: 260,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                  backgroundColor: Colors.white,
                  semanticsLabel: 'QR Code do evento ${q.evento}',
                ),
              ),
            ),
          const SizedBox(height: 16),
          _Linha('Tag', '#${q.tag}'),
          _Linha('Situação', q.rotuloStatus),
          _Linha('Usos', q.usoTexto),
          if (q.expiraEm != null)
            _Linha(
              'Expira em',
              '${q.expiraEm!.day.toString().padLeft(2, '0')}/${q.expiraEm!.month.toString().padLeft(2, '0')}/${q.expiraEm!.year}',
            ),
          if (q.templateMeta != null) _Linha('Template Meta', q.templateMeta!),
          const SizedBox(height: 8),
          SelectableText(
            q.urlCadastro,
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: q.urlCadastro.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(text: q.urlCadastro),
                        );
                        if (context.mounted) avisar(context, 'Link copiado');
                      },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copiar link'),
              ),
              OutlinedButton.icon(
                onPressed: q.urlCadastro.isEmpty
                    ? null
                    : () => Share.share(q.urlCadastro, subject: q.evento),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Compartilhar link'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _baixando ? null : () => _pdf(compartilhar: false),
            icon: _baixando
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('Abrir PDF para imprimir'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _baixando ? null : () => _pdf(compartilhar: true),
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Compartilhar PDF'),
          ),
        ],
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            rotulo,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            valor,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
