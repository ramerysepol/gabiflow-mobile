import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/shimmer_skeleton.dart';
import '../../../domain/formatacao_municipe.dart';
import '../../providers/constituent_provider.dart';

// ─── Histórico de interações ─────────────────────────────────────────────────

const _tiposInteracao = [
  ('ligacao', 'Ligação', Icons.phone_rounded),
  ('whatsapp', 'WhatsApp', Icons.chat_rounded),
  ('email', 'E-mail', Icons.email_rounded),
  ('visita', 'Visita', Icons.home_rounded),
  ('reuniao', 'Reunião', Icons.groups_rounded),
  ('evento', 'Evento', Icons.event_rounded),
  ('outro', 'Outro', Icons.more_horiz_rounded),
];

IconData _iconeInteracao(String tipo) {
  return _tiposInteracao
      .firstWhere((t) => t.$1 == tipo, orElse: () => _tiposInteracao.last)
      .$3;
}

String _rotuloInteracao(String tipo) {
  return _tiposInteracao
      .firstWhere((t) => t.$1 == tipo, orElse: () => _tiposInteracao.last)
      .$2;
}

class InteracoesDoMunicipe extends ConsumerWidget {
  const InteracoesDoMunicipe({super.key, required this.constituentId});

  final String constituentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(constituentInteracoesProvider(constituentId));
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return async.when(
      loading: () => ShimmerSkeleton.card(height: 64),
      error: (_, __) => Card(
        child: ListTile(
          dense: true,
          leading: Icon(Icons.cloud_off_rounded, color: cs.error, size: 20),
          title: const Text('Não foi possível carregar o histórico'),
          trailing: TextButton(
            onPressed: () =>
                ref.invalidate(constituentInteracoesProvider(constituentId)),
            child: const Text('Tentar'),
          ),
        ),
      ),
      data: (interacoes) {
        if (interacoes.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Nenhum contato registrado ainda. Registre ligações, visitas e conversas para acompanhar o relacionamento.',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Card(
          child: Column(
            children: [
              for (final (i, it) in interacoes.take(8).indexed) ...[
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 15,
                    backgroundColor: cs.primaryContainer.withValues(alpha: 0.6),
                    child: Icon(
                      _iconeInteracao(it.tipo),
                      size: 15,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    it.descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall,
                  ),
                  subtitle: Text(
                    [
                      _rotuloInteracao(it.tipo),
                      if (it.dataInteracao != null)
                        dataDoTexto(it.dataInteracao!),
                      if (it.responsavelNome != null) it.responsavelNome,
                    ].join(' · '),
                    style: tt.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ),
                if (i < interacoes.take(8).length - 1)
                  const Divider(height: 1, indent: 56),
              ],
              if (interacoes.length > 8)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '+ ${interacoes.length - 8} registro(s)',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Registrar interação (bottom sheet) ──────────────────────────────────────

Future<void> registrarInteracao(
  BuildContext context,
  WidgetRef ref,
  String constituentId,
) async {
  final salvou = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => NovaInteracaoSheet(constituentId: constituentId),
  );
  if (salvou == true) {
    ref.invalidate(constituentInteracoesProvider(constituentId));
  }
}

class NovaInteracaoSheet extends ConsumerStatefulWidget {
  const NovaInteracaoSheet({super.key, required this.constituentId});

  final String constituentId;

  @override
  ConsumerState<NovaInteracaoSheet> createState() => NovaInteracaoSheetState();
}

class NovaInteracaoSheetState extends ConsumerState<NovaInteracaoSheet> {
  String _tipo = 'ligacao';
  final _descricaoCtrl = TextEditingController();
  bool _salvando = false;

  @override
  void dispose() {
    _descricaoCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final descricao = _descricaoCtrl.text.trim();
    if (descricao.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Descreva o contato antes de salvar')),
      );
      return;
    }
    setState(() => _salvando = true);
    try {
      await ref.read(constituentDataSourceProvider).createInteracao(
        widget.constituentId,
        {'tipo': _tipo, 'descricao': descricao},
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _salvando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível registrar. Tente novamente.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    // SingleChildScrollView: o campo tem autofocus (teclado abre junto com o
    // sheet) e o Column sem scroll estourava em "tela - teclado".
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registrar contato',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _tiposInteracao)
                ChoiceChip(
                  avatar: Icon(t.$3, size: 15),
                  label: Text(t.$2, style: const TextStyle(fontSize: 12)),
                  selected: _tipo == t.$1,
                  onSelected: (_) => setState(() => _tipo = t.$1),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _descricaoCtrl,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'O que foi conversado? *',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar registro'),
            ),
          ),
        ],
      ),
    );
  }
}
