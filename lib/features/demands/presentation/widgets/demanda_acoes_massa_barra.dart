import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/acoes_massa.dart';
import '../providers/demanda_providers.dart';
import '../providers/selecao_demandas_provider.dart';
import 'demanda_sheet_base.dart';
import 'demanda_sheet_encaminhamento.dart';
import 'demanda_sheet_status.dart';

/// Barra inferior da Mesa com as ações em massa (Atribuir, Status, Encaminhar).
class DemandaAcoesMassaBarra extends ConsumerWidget {
  const DemandaAcoesMassaBarra({super.key});

  Future<void> _executar(
    BuildContext context,
    WidgetRef ref,
    Widget Function(List<int> ids) sheet,
  ) async {
    final ids = ref.read(selecaoDemandasProvider).ids.toList();
    if (ids.isEmpty) return;
    final protocolos = {
      for (final d in ref.read(demandaListaProvider).items) d.id: d.protocolo,
    };
    final messenger = ScaffoldMessenger.of(context);
    final r = await abrirSheetDemanda<Object?>(context, (_) => sheet(ids));
    if (r is! ResumoAcaoMassa) return; // sheet fechada sem executar
    ref.read(selecaoDemandasProvider.notifier).cancelar();
    ref.read(demandaListaProvider.notifier).recarregar(silencioso: true);
    messenger.showSnackBar(
      SnackBar(
        duration: Duration(seconds: r.temFalhas ? 8 : 4),
        content: Text(r.mensagem((id) => protocolos[id] ?? '#$id')),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(selecaoDemandasProvider.select((s) => s.total));
    final pode = ref.watch(temPermissaoProvider(Permissoes.demandasStatus));
    if (!pode) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final ativo = total > 0;
    return Material(
      color: cs.surfaceContainerHigh,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Botao(
                Icons.person_add_alt_1_outlined,
                'Atribuir',
                ativo
                    ? () => _executar(
                        context,
                        ref,
                        (ids) => DemandaSheetAtribuir(idsMassa: ids),
                      )
                    : null,
              ),
              _Botao(
                Icons.swap_horiz_rounded,
                'Mudar status',
                ativo
                    ? () => _executar(
                        context,
                        ref,
                        (ids) => DemandaSheetStatus(idsMassa: ids),
                      )
                    : null,
              ),
              _Botao(
                Icons.send_rounded,
                'Encaminhar',
                ativo
                    ? () => _executar(
                        context,
                        ref,
                        (ids) => DemandaSheetEncaminhar(idsMassa: ids),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao(this.icone, this.rotulo, this.onPressed);
  final IconData icone;
  final String rotulo;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: Icon(icone, size: 20),
    label: Text(rotulo),
  );
}
