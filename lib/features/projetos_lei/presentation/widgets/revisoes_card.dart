import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/projetos_lei_datasource.dart';
import '../providers/projetos_lei_providers.dart';
import 'comuns.dart';

/// Historico de versoes: lista e restaura (POST .../revisoes).
class RevisoesCard extends ConsumerStatefulWidget {
  const RevisoesCard({
    super.key,
    required this.projetoId,
    required this.podeRestaurar,
    required this.aoRestaurar,
  });
  final int projetoId;
  final bool podeRestaurar;
  final VoidCallback aoRestaurar;

  @override
  ConsumerState<RevisoesCard> createState() => _State();
}

class _State extends ConsumerState<RevisoesCard> {
  int? _restaurando;

  Future<void> _restaurar(int versao) async {
    final ok = await confirmar(
      context,
      titulo: 'Restaurar versão $versao?',
      mensagem: 'A versão atual será guardada no histórico.',
      confirmar: 'Restaurar',
    );
    if (!ok || !mounted) return;
    setState(() => _restaurando = versao);
    try {
      await ref
          .read(projetosLeiDataSourceProvider)
          .restaurarRevisao(widget.projetoId, versao);
      ref.invalidate(revisoesProjetoProvider(widget.projetoId));
      widget.aoRestaurar();
      if (mounted) avisar(context, 'Versão $versao restaurada');
    } on ErroProjetosLei catch (e) {
      if (mounted) avisar(context, e.mensagem);
    } finally {
      if (mounted) setState(() => _restaurando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rev = ref.watch(revisoesProjetoProvider(widget.projetoId));
    final lista = rev.valueOrNull ?? const [];
    if (lista.isEmpty) return const SizedBox.shrink();
    return CartaoSecao(
      titulo: 'Histórico de versões',
      icone: Icons.history_rounded,
      child: Column(
        children: [
          for (final r in lista)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text('Versão ${r.versao}'),
              subtitle: Text(
                [
                  formatarDataHora(r.criadoEm),
                  if (r.editadoPor != null) r.editadoPor!,
                  if (r.motivo != null) r.motivo!,
                ].join(' · '),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: widget.podeRestaurar
                  ? (_restaurando == r.versao
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : TextButton(
                            onPressed: _restaurando == null
                                ? () => _restaurar(r.versao)
                                : null,
                            child: const Text('Restaurar'),
                          ))
                  : null,
            ),
        ],
      ),
    );
  }
}
