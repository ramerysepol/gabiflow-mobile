import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/integracoes_logica.dart';
import '../../domain/numeros_logica.dart';
import '../providers/integracoes_providers.dart';
import '../providers/numeros_providers.dart';
import 'dialogos_gestao.dart';
import 'gestao_comuns.dart';

/// Numeros do gabinete (credentials/list): status, principal e desconectar.
class NumerosListaCard extends ConsumerWidget {
  const NumerosListaCard({super.key});

  Future<void> _padrao(BuildContext c, WidgetRef ref, NumeroGabinete n) async {
    final ok = await confirmarAcao(
      c,
      titulo: 'Definir como principal?',
      texto:
          '${formatarTelefoneNumero(n.telefone)} passa a ser o número usado em templates '
          'e novas conversas.',
      rotulo: 'Definir',
    );
    if (!ok || !c.mounted) return;
    final feito = await executarComAviso(
      c,
      () => ref.read(numerosDataSourceProvider).definirPadrao(n.id),
      sucesso: 'Número principal atualizado',
    );
    if (feito) ref.invalidate(numerosGabineteProvider);
  }

  Future<void> _desconectar(
    BuildContext c,
    WidgetRef ref,
    NumeroGabinete n,
  ) async {
    final ok = await confirmarAcao(
      c,
      titulo: 'Desconectar número?',
      texto: n.padrao
          ? 'Este é o número PRINCIPAL. O sistema pode ficar sem WhatsApp até conectar outro. '
                'Desconectar ${formatarTelefoneNumero(n.telefone)}?'
          : 'Desconectar ${formatarTelefoneNumero(n.telefone)}? Ele deixa de enviar e receber mensagens.',
      rotulo: 'Desconectar',
      perigosa: true,
    );
    if (!ok || !c.mounted) return;
    final feito = await executarComAviso(
      c,
      () => ref.read(numerosDataSourceProvider).desconectarMeta(n.id),
      sucesso: 'Número desconectado',
    );
    if (feito) {
      ref.invalidate(numerosGabineteProvider);
      ref.invalidate(numerosMetaBrutosProvider);
      ref.invalidate(statusZapiProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(numerosGabineteProvider);
    return CartaoSecao(
      titulo: 'Números do gabinete',
      acao: IconButton(
        tooltip: 'Atualizar',
        icon: const Icon(Icons.refresh_rounded),
        onPressed: () => ref.invalidate(numerosGabineteProvider),
      ),
      child: async.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => ErroCarregar(
          erro: e,
          onTentar: () => ref.invalidate(numerosGabineteProvider),
        ),
        data: (l) => l.isEmpty
            ? const SemDados('Nenhum número ativo.')
            : Column(
                children: [
                  for (final n in l)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        n.zapi
                            ? Icons.qr_code_2_rounded
                            : Icons.verified_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        '${formatarTelefoneNumero(n.telefone)}${n.padrao ? '  · PRINCIPAL' : ''}',
                      ),
                      subtitle: Text(
                        '${n.provedor} · ${n.nome.isNotEmpty ? n.nome : n.rotulo} · ${rotuloConexao(n)}',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) => v == 'p'
                            ? _padrao(context, ref, n)
                            : _desconectar(context, ref, n),
                        itemBuilder: (_) => [
                          if (!n.padrao)
                            const PopupMenuItem(
                              value: 'p',
                              child: Text('Definir como principal'),
                            ),
                          if (!n.zapi)
                            const PopupMenuItem(
                              value: 'd',
                              child: Text('Desconectar'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
