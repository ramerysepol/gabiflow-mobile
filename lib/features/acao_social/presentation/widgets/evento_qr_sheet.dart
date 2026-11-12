import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/acao_social_models.dart';
import '../providers/acao_social_providers.dart';
import '../providers/gestao_providers.dart';
import 'acao_social_widgets.dart';

/// QR Code do evento: link publico de cadastro (copiar/compartilhar) e PDF
/// do QR Code (POST /qrcode-pdf) para abrir/imprimir ou compartilhar —
/// equivale ao dialogo "QR Code do Evento" das configuracoes do painel.
class EventoQrSheet extends ConsumerStatefulWidget {
  const EventoQrSheet({super.key, required this.evento});

  final EventoAcaoSocial evento;

  static Future<void> mostrar(BuildContext context, EventoAcaoSocial evento) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => EventoQrSheet(evento: evento),
    );
  }

  @override
  ConsumerState<EventoQrSheet> createState() => _EventoQrSheetState();
}

class _EventoQrSheetState extends ConsumerState<EventoQrSheet> {
  bool _gerando = false;

  Future<void> _pdf({required bool compartilhar}) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origem = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _gerando = true);
    try {
      final arquivo = await ref
          .read(acaoSocialGestaoDataSourceProvider)
          .baixarQrCodePdf(widget.evento.id, widget.evento.tag);
      if (compartilhar) {
        await compartilharArquivo(
          arquivo,
          assunto: 'QR Code - ${widget.evento.nome}',
          origem: origem,
        );
      } else {
        await abrirPdf(arquivo);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(mensagemErroAcaoSocial(e))),
      );
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.evento;
    final qr = ref.watch(qrConfigEventoProvider(e.id));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final url = qr.valueOrNull?.registrationUrl;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('QR Code do evento', style: tt.titleMedium),
          Text(
            e.nome,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Link de cadastro', style: tt.labelLarge),
          const SizedBox(height: 6),
          qr.when(
            loading: () => const LinearProgressIndicator(),
            error: (err, _) => Text(
              mensagemErroAcaoSocial(err),
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
            data: (c) => url == null
                ? Text(
                    'Este evento não tem link de cadastro.',
                    style: tt.bodySmall,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(url, style: tt.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        _validade(c.expiraEm, c.expirado, c.maxUso, c.usos),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: url));
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Link de cadastro copiado.'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Copiar link'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Share.share(
                              url,
                              subject: 'Cadastro - ${e.nome}',
                            ),
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: const Text('Compartilhar'),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          const Divider(height: AppSpacing.lg),
          Text('PDF do QR Code', style: tt.labelLarge),
          const SizedBox(height: 4),
          Text(
            'Cartaz com o QR Code e as especialidades, pronto para imprimir.',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _gerando ? null : () => _pdf(compartilhar: false),
                  icon: _gerando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('Abrir PDF'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _gerando ? null : () => _pdf(compartilhar: true),
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Compartilhar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _validade(DateTime? exp, bool expirado, int? max, int? usos) {
    final partes = <String>[
      if (exp != null)
        'Validade: ${formatarData(exp)} (${expirado ? 'expirado' : 'vigente'})'
      else
        'Sem prazo de validade',
      if (max != null && max > 0) 'Cadastros: ${usos ?? 0}/$max',
    ];
    return partes.join(' · ');
  }
}
