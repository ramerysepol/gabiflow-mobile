import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/filtros_model.dart';
import '../../domain/filtros_extras.dart';
import '../providers/eleitoral_providers.dart';

/// Barra de filtros Município / Partido / Situação, ligada a um
/// [StateProvider] de [FiltrosExtras] (lista de candidatos ou indicadores).
class FiltrosExtrasBar extends ConsumerWidget {
  const FiltrosExtrasBar({
    super.key,
    required this.provider,
    this.mostrarMunicipio = true,
  });

  final StateProvider<FiltrosExtras> provider;
  final bool mostrarMunicipio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(provider);
    final opcoes = ref.watch(filtrosOpcoesProvider).valueOrNull;
    void set(FiltrosExtras n) => ref.read(provider.notifier).state = n;

    return Wrap(
      spacing: 8,
      runSpacing: 0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (mostrarMunicipio)
          _chip(
            Icons.location_city_rounded,
            'Município',
            f.municipio,
            () async {
              final v = await _perguntarMunicipio(context, f.municipio);
              if (v != null) set(f.copyWith(municipio: v));
            },
            () => set(f.copyWith(municipio: '')),
          ),
        _chip(Icons.flag_outlined, 'Partido', f.partido, () async {
          final v = await _escolher(context, 'Partido', [
            const SituacaoOpcao(valor: '', nome: 'Todos os partidos'),
            for (final p in opcoes?.partidos ?? <String>[])
              SituacaoOpcao(valor: p, nome: p),
          ], f.partido);
          if (v != null) set(f.copyWith(partido: v));
        }, () => set(f.copyWith(partido: ''))),
        _chip(
          Icons.emoji_events_outlined,
          'Situação',
          _nomeSituacao(opcoes, f.situacao),
          () async {
            final lista = (opcoes?.situacoes.isNotEmpty ?? false)
                ? opcoes!.situacoes
                : const [
                    SituacaoOpcao(valor: 'todos', nome: 'Todas as situações'),
                    SituacaoOpcao(valor: 'eleito', nome: 'Eleito'),
                    SituacaoOpcao(valor: 'nao_eleito', nome: 'Não eleito'),
                    SituacaoOpcao(valor: 'suplente', nome: 'Suplente'),
                  ];
            final v = await _escolher(context, 'Situação', lista, f.situacao);
            if (v != null) set(f.copyWith(situacao: v));
          },
          () => set(f.copyWith(situacao: '')),
        ),
        if (f.ativos > 0)
          TextButton.icon(
            onPressed: () => set(const FiltrosExtras()),
            icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
            label: Text(
              'Limpar (${f.ativos})',
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }

  String _nomeSituacao(FiltrosModel? o, String valor) {
    if (valor.isEmpty || valor == 'todos') return '';
    final m = o?.situacoes.where((s) => s.valor == valor);
    return (m != null && m.isNotEmpty) ? m.first.nome : valor;
  }

  Widget _chip(
    IconData icon,
    String rotulo,
    String valor,
    VoidCallback onTap,
    VoidCallback onClear,
  ) {
    final ativo = valor.isNotEmpty;
    return InputChip(
      avatar: Icon(icon, size: 16),
      label: Text(
        ativo ? valor : rotulo,
        style: TextStyle(
          fontSize: 12,
          fontWeight: ativo ? FontWeight.w700 : null,
        ),
      ),
      selected: ativo,
      showCheckmark: false,
      onPressed: onTap,
      onDeleted: ativo ? onClear : null,
    );
  }

  Future<String?> _escolher(
    BuildContext context,
    String titulo,
    List<SituacaoOpcao> itens,
    String atual,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                titulo,
                style: Theme.of(
                  ctx,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final i in itens)
                    ListTile(
                      dense: true,
                      title: Text(i.nome),
                      trailing: i.valor == atual
                          ? const Icon(Icons.check, size: 18)
                          : null,
                      onTap: () => Navigator.of(ctx).pop(i.valor),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _perguntarMunicipio(BuildContext context, String atual) {
    final ctrl = TextEditingController(text: atual);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filtrar por município'),
        content: SizedBox(
          width: 320,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'ex.: Salvador',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: const Text('Limpar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
  }
}
