import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/tipo_proposicao.dart';
import '../../domain/tramitacao_oficial.dart';
import '../providers/projetos_lei_providers.dart';
import 'comuns.dart';

/// "Tramitacao oficial": quando o projeto esta ligado a uma proposicao do
/// Legislativo, leva para a tela dela (que ja mostra situacao, orgao e
/// tramitacoes). Protocolado sem vinculo: "aguardando a fonte".
class AbaTramitacao extends ConsumerWidget {
  const AbaTramitacao({
    super.key,
    required this.proposicaoId,
    required this.status,
  });
  final int? proposicaoId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (proposicaoId == null) {
      return CartaoSecao(
        titulo: 'Tramitação oficial',
        icone: Icons.account_balance_outlined,
        child: Text(
          status == 'protocolado'
              ? 'Aguardando a fonte: o projeto foi protocolado e o sistema '
                    'ainda não o localizou na Casa Legislativa. A busca se '
                    'repete nas próximas sincronizações; se a fonte for '
                    'manual, cadastre a proposição em Legislativo → '
                    'Proposições.'
              : 'Este projeto ainda não está ligado a uma proposição do '
                    'Legislativo. Depois de protocolar, a tramitação oficial '
                    'aparece aqui.',
        ),
      );
    }
    final pode = ref.watch(temPermissaoProvider(Permissoes.legislativoVer));
    return CartaoSecao(
      titulo: 'Tramitação oficial',
      icone: Icons.account_balance_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pode) _Situacao(proposicaoId: proposicaoId!),
          const SizedBox(height: 10),
          if (pode)
            FilledButton.tonalIcon(
              onPressed: () =>
                  context.push('/home/legislativo/proposicoes/$proposicaoId'),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Ver proposição'),
            ),
        ],
      ),
    );
  }
}

class _Situacao extends ConsumerWidget {
  const _Situacao({required this.proposicaoId});
  final int proposicaoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ref
        .watch(tramitacaoOficialProvider(proposicaoId))
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text(
            'Não foi possível carregar a tramitação.',
            style: tt.bodySmall?.copyWith(color: cs.error),
          ),
          data: (t) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (t.identificacao != null)
                    PilulaTom(t.identificacao!, TomVisual.info),
                  if (t.situacao != null)
                    PilulaTom(t.situacao!, TomVisual.neutro),
                  if (t.pendenteVinculo)
                    Text('Aguardando a fonte', style: tt.bodySmall),
                ],
              ),
              const SizedBox(height: 8),
              _Linha(
                'Situação',
                '${t.situacao ?? '—'}'
                    '${t.situacaoEm != null ? ' (${dataCurta(t.situacaoEm)})' : ''}',
              ),
              _Linha('Órgão atual', t.orgaoAtual ?? '—'),
              const SizedBox(height: 6),
              if (t.ultimas.isEmpty)
                Text(
                  'Nenhuma tramitação registrada ainda.',
                  style: tt.bodySmall,
                )
              else
                for (final u in t.ultimas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(resumirTexto(u.descricao), style: tt.bodyMedium),
                        Text(
                          '${dataCurta(u.data)}'
                          '${u.orgao != null ? ' · ${u.orgao}' : ''}',
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$rotulo: ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: valor),
        ],
      ),
    ),
  );
}
