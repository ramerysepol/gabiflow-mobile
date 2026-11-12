// Blocos do painel do contato (paridade com ContactDetails.tsx):
// botoes "Abrir no WhatsApp"/"Ver munícipe", card do munícipe vinculado e
// bloqueio (opt-out) de WhatsApp.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../constituents/presentation/providers/constituent_provider.dart';
import '../../data/models/optout_whatsapp.dart';
import '../../domain/contato_textos.dart';
import '../providers/central_providers.dart';

/// "Abrir no WhatsApp" (wa.me) e "Ver munícipe" (/home/constituents/:id).
class AcoesContato extends StatelessWidget {
  const AcoesContato({super.key, required this.telefone, this.constituentId});

  final String? telefone; // null/vazio => sem wa.me (ex.: Instagram)
  final int? constituentId;

  Future<void> _abrirWhatsapp(BuildContext context) async {
    final digitos = telefoneParaWaMe(telefone ?? '');
    final ok = await launchUrl(
      Uri.parse('https://wa.me/$digitos'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final temTel = telefoneParaWaMe(telefone ?? '').isNotEmpty;
    if (!temTel && constituentId == null) return const SizedBox.shrink();
    return Row(
      children: [
        if (temTel)
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
              ),
              onPressed: () => _abrirWhatsapp(context),
              icon: const Icon(Icons.chat_rounded, size: 18),
              label: const Text('Abrir no WhatsApp'),
            ),
          ),
        if (temTel && constituentId != null) const SizedBox(width: 8),
        if (constituentId != null)
          Expanded(
            child: FilledButton.icon(
              onPressed: () =>
                  context.push('/home/constituents/$constituentId'),
              icon: const Icon(Icons.person_rounded, size: 18),
              label: const Text('Ver munícipe'),
            ),
          ),
      ],
    );
  }
}

/// Card do munícipe vinculado: nome, e-mail, bairro/cidade e nº de demandas.
/// Toque abre a ficha. Campos ausentes simplesmente nao aparecem.
class MunicipeVinculadoCard extends ConsumerWidget {
  const MunicipeVinculadoCard({
    super.key,
    required this.constituentId,
    this.nomeFallback,
  });

  final int constituentId;
  final String? nomeFallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final id = constituentId.toString();
    final async = ref.watch(constituentDetailProvider(id));
    final demandas = ref.watch(constituentDemandsProvider(id)).valueOrNull;

    Widget linha(IconData i, String t, {Color? cor}) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(i, size: 14, color: cor ?? cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              t,
              style: TextStyle(fontSize: 12, color: cor ?? cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/home/constituents/$constituentId'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: async.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(4),
              child: LinearProgressIndicator(),
            ),
            // Falha ao carregar a ficha: ainda mostra o nome ja conhecido.
            error: (_, __) => Text(
              nomeFallback ?? 'Munícipe #$constituentId',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            data: (m) {
              final local = bairroCidade(m.bairro, m.cidade);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          m.nome.isEmpty ? (nomeFallback ?? '') : m.nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: cs.outline),
                    ],
                  ),
                  if (m.email?.isNotEmpty ?? false)
                    linha(Icons.mail_outline_rounded, m.email!),
                  if (local.isNotEmpty) linha(Icons.place_outlined, local),
                  if (demandas != null)
                    linha(
                      Icons.description_outlined,
                      textoDemandasRegistradas(demandas.total),
                      cor: const Color(0xFF16A34A),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Estado de bloqueio (opt-out) de WhatsApp do telefone + acao com
/// confirmacao. Some se a consulta falhar (igual a web).
class OptOutWhatsappTile extends ConsumerStatefulWidget {
  const OptOutWhatsappTile({super.key, required this.telefone});
  final String telefone;

  @override
  ConsumerState<OptOutWhatsappTile> createState() => _OptOutWhatsappTileState();
}

class _OptOutWhatsappTileState extends ConsumerState<OptOutWhatsappTile> {
  OptOutWhatsapp? _estado;
  bool _alterando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final r = await ref
        .read(centralDataSourceProvider)
        .consultarOptOut(widget.telefone);
    if (mounted) setState(() => _estado = r);
  }

  Future<void> _alternar() async {
    final atual = _estado;
    if (atual == null || _alterando) return;
    final bloquear = !atual.bloqueado;
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(bloquear ? 'Bloquear WhatsApp' : 'Desbloquear WhatsApp'),
        content: Text(confirmacaoOptOut(bloqueadoAtualmente: atual.bloqueado)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(bloquear ? 'Bloquear' : 'Desbloquear'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    setState(() => _alterando = true);
    try {
      await ref
          .read(centralDataSourceProvider)
          .alterarOptOut(widget.telefone, bloquear: bloquear);
      await _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível alterar o bloqueio. ${mensagemAmigavel(e)}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _alterando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = _estado;
    if (e == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final desde = e.desde == null
        ? null
        : DateFormat('dd/MM/yyyy').format(e.desde!.toLocal());
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(
          e.bloqueado
              ? Icons.block_rounded
              : Icons.check_circle_outline_rounded,
          color: e.bloqueado ? cs.error : const Color(0xFF16A34A),
        ),
        title: Text(
          e.bloqueado ? 'WhatsApp bloqueado' : 'WhatsApp liberado',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: e.bloqueado ? cs.error : null,
          ),
        ),
        subtitle: Text(
          descricaoOptOut(
            bloqueado: e.bloqueado,
            desde: desde,
            template: e.template,
          ),
        ),
        trailing: TextButton(
          onPressed: _alterando ? null : _alternar,
          child: _alterando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(e.bloqueado ? 'Desbloquear' : 'Bloquear'),
        ),
      ),
    );
  }
}
