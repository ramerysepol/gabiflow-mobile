import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../constituents/data/models/constituent_model.dart';
import '../../../constituents/presentation/providers/constituent_provider.dart';

/// Busca de eleitores para adicionar como participante.
class ParticipanteAutocomplete extends ConsumerWidget {
  const ParticipanteAutocomplete({super.key, required this.onSelected});

  final ValueChanged<ConstituentModel> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Autocomplete<ConstituentModel>(
      displayStringForOption: (c) => c.nome,
      optionsBuilder: (textEditingValue) async {
        if (textEditingValue.text.length < 2) return const [];
        final ds = ref.read(constituentDataSourceProvider);
        try {
          final result = await ds.getConstituents(
            search: textEditingValue.text,
            limit: 10,
          );
          return result.items;
        } catch (_) {
          return const [];
        }
      },
      onSelected: onSelected,
      fieldViewBuilder: (ctx, ctrl, focusNode, onFieldSubmitted) {
        return TextFormField(
          controller: ctrl,
          focusNode: focusNode,
          decoration: const InputDecoration(
            hintText: 'Adicionar participante...',
            prefixIcon: Icon(Icons.person_add_rounded),
          ),
        );
      },
      optionsViewBuilder: (ctx, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: options.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final c = options.elementAt(i);
                return ListTile(
                  dense: true,
                  title: Text(c.nome),
                  subtitle: c.cidade != null ? Text(c.cidade!) : null,
                  onTap: () => onSelected(c),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
