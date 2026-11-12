import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';

/// Texto da busca da aba Atendimentos, por evento.
final buscaAtendimentosProvider = StateProvider.autoDispose
    .family<String, String>((ref, eventoId) => '');

/// Campo "Buscar paciente por nome ou telefone" (como o AttendanceList).
class BuscaAtendimentosCampo extends ConsumerStatefulWidget {
  const BuscaAtendimentosCampo({super.key, required this.eventoId});

  final String eventoId;

  @override
  ConsumerState<BuscaAtendimentosCampo> createState() =>
      _BuscaAtendimentosCampoState();
}

class _BuscaAtendimentosCampoState
    extends ConsumerState<BuscaAtendimentosCampo> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _definir(String v) {
    ref.read(buscaAtendimentosProvider(widget.eventoId).notifier).state = v;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: TextField(
        controller: _controller,
        onChanged: _definir,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar paciente por nome ou telefone',
          prefixIcon: const Icon(Icons.search_rounded),
          isDense: true,
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _controller.clear();
                    _definir('');
                  },
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
    );
  }
}
