import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gestao_http.dart';
import '../../domain/integracoes_logica.dart';
import '../../domain/numeros_logica.dart';
import '../../domain/painel_web.dart';
import '../providers/numeros_providers.dart';
import 'abrir_painel_web.dart';
import 'gestao_comuns.dart';
import 'meta_acao_sheet.dart';

/// Meta oficial: numeros da conta, status/qualidade e acoes por numero.
/// Conectar numero NOVO usa o popup do Facebook: abre o painel web.
class MetaNumerosCard extends ConsumerWidget {
  const MetaNumerosCard({super.key});

  Future<void> _acao(
    BuildContext c,
    WidgetRef ref,
    AcaoMeta a,
    Map<String, dynamic> n,
    String t,
  ) async {
    final mudou = await abrirAcaoMeta(
      c,
      acao: a,
      phoneNumberId: '${n['id']}',
      titulo: t,
    );
    if (mudou) ref.invalidate(numerosMetaBrutosProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(numerosMetaBrutosProvider);
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: 'Meta oficial (WhatsApp Business)',
      acao: IconButton(
        tooltip: 'Atualizar',
        icon: const Icon(Icons.refresh_rounded),
        onPressed: () => ref.invalidate(numerosMetaBrutosProvider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          async.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => SemDados(textoErro(e)),
            data: (l) => l.isEmpty
                ? const SemDados(
                    'Nenhum número Meta conectado a este gabinete.',
                  )
                : Column(
                    children: [
                      for (final n in l)
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.verified_outlined,
                            color: '${n['status']}'.toUpperCase() == 'CONNECTED'
                                ? Colors.green
                                : cs.error,
                          ),
                          title: Text(
                            formatarTelefoneNumero(
                              '${n['displayPhoneNumber'] ?? ''}',
                            ),
                          ),
                          subtitle: Text(
                            '${n['verifiedName'] ?? ''} · ${rotuloStatusNumero('${n['status'] ?? ''}')} · '
                            '${rotuloQualidadeNumero('${n['qualityRating'] ?? ''}')}',
                          ),
                          childrenPadding: const EdgeInsets.only(bottom: 8),
                          expandedAlignment: Alignment.centerLeft,
                          children: [
                            _linha('Conta (WABA)', '${n['wabaId'] ?? '—'}'),
                            _linha(
                              'Verificação',
                              rotuloVerificacao(
                                '${n['codeVerificationStatus'] ?? ''}',
                              ),
                            ),
                            _linha(
                              'Nome ativo',
                              rotuloStatusNome('${n['nameStatus'] ?? ''}'),
                            ),
                            if ('${n['newNameStatus'] ?? ''}'.isNotEmpty)
                              _linha(
                                'Novo nome',
                                rotuloStatusNome('${n['newNameStatus']}'),
                              ),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton(
                                  onPressed: () => _acao(
                                    context,
                                    ref,
                                    AcaoMeta.registrar,
                                    n,
                                    'Registrar com PIN',
                                  ),
                                  child: const Text('Registrar (PIN)'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _acao(
                                    context,
                                    ref,
                                    AcaoMeta.verificar,
                                    n,
                                    'Verificar número',
                                  ),
                                  child: const Text('Verificar'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _acao(
                                    context,
                                    ref,
                                    AcaoMeta.nome,
                                    n,
                                    'Nome de exibição',
                                  ),
                                  child: const Text('Trocar nome'),
                                ),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => abrirPainelWeb(context, caminhoMetaSignup),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Conectar pela Meta'),
          ),
          const SizedBox(height: 4),
          Text(
            'A autorização do Facebook acontece no navegador: o botão abre o painel '
            'web do gabinete (faça login lá se pedir).',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _linha(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text('$k: $v'),
  );
}
