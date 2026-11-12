import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/gestao_http.dart';
import '../../domain/integracoes_logica.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/integracoes_providers.dart';
import '../widgets/chave_form_sheet.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/gestao_comuns.dart';

const _base = '/home/whatsapp-gestao';

/// Integracoes (web: /dashboard/whatsapp/integrations): chaves da API externa
/// e status dos numeros. Conectar numero novo e so no painel web.
class IntegracoesPage extends ConsumerWidget {
  const IntegracoesPage({super.key});

  Future<void> _criar(BuildContext context, WidgetRef ref) async {
    final corpo = await pedirNovaChave(context);
    if (corpo == null || !context.mounted) return;
    try {
      final c = await ref.read(integracoesDataSourceProvider).criarChave(corpo);
      ref.invalidate(chavesApiProvider);
      if (context.mounted) await mostrarChaveCriada(context, c);
    } catch (e) {
      if (context.mounted) avisar(context, textoErro(e), erro: true);
    }
  }

  Future<void> _revogar(BuildContext context, WidgetRef ref, ChaveApi k) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Revogar chave?',
      texto:
          'A chave "${k.nome}" (${k.prefixo}...) deixará de funcionar imediatamente. '
          'Sistemas que a usam perderão o acesso. A ação não pode ser desfeita.',
      rotulo: 'Revogar',
      perigosa: true,
    );
    if (!ok || !context.mounted) return;
    final feito = await executarComAviso(
      context,
      () => ref.read(integracoesDataSourceProvider).revogarChave(k.id),
      sucesso: 'Chave revogada',
    );
    if (feito) ref.invalidate(chavesApiProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.integracoes))) {
      return const SemPermissao(titulo: 'Integrações');
    }
    final cs = Theme.of(context).colorScheme;
    // O servidor so' deixa o papel admin ver/gerenciar chaves: nao busca nem
    // mostra para os demais.
    final ehAdmin = podeGerenciarChaves(ref.watch(authProvider).user?.role);
    final chaves = ehAdmin ? ref.watch(chavesApiProvider) : null;
    final numeros = ref.watch(numerosMetaProvider);
    final zapi = ref.watch(statusZapiProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Integrações')),
      body: RefreshIndicator(
        onRefresh: () async {
          if (ehAdmin) ref.invalidate(chavesApiProvider);
          ref.invalidate(numerosMetaProvider);
          ref.invalidate(statusZapiProvider);
          if (ehAdmin) {
            await ref
                .read(chavesApiProvider.future)
                .then((_) {}, onError: (_) {});
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            CartaoSecao(
              titulo: 'Números conectados',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  zapi.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => SemDados('Z-API: ${textoErro(e)}'),
                    data: (z) => !z.configurada
                        ? const SemDados('Z-API não configurada.')
                        : ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.phone_android_rounded,
                              color: z.conectada ? Colors.green : cs.error,
                            ),
                            title: Text(
                              'Z-API · ${formatarTelefoneNumero(z.telefone ?? '')}',
                            ),
                            subtitle: Text(
                              z.conectada ? 'Conectado' : 'Desconectado',
                            ),
                          ),
                  ),
                  numeros.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => SemDados('Meta: ${textoErro(e)}'),
                    data: (l) => l.isEmpty
                        ? const SemDados('Nenhum número Meta encontrado.')
                        : Column(
                            children: [
                              for (final n in l)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    Icons.verified_outlined,
                                    color: n.status.toUpperCase() == 'CONNECTED'
                                        ? Colors.green
                                        : cs.error,
                                  ),
                                  title: Text(
                                    '${formatarTelefoneNumero(n.telefone)}  ${n.nome}',
                                  ),
                                  subtitle: Text(
                                    'Meta · ${rotuloStatusNumero(n.status)} · ${rotuloQualidadeNumero(n.qualidade)}',
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => context.push('$_base/numeros'),
                    icon: const Icon(Icons.phone_android_rounded),
                    label: const Text('Conectar e gerenciar números'),
                  ),
                ],
              ),
            ),
            if (ehAdmin) ...[
              const SizedBox(height: AppSpacing.md),
              CartaoSecao(
                titulo: 'Chaves da API externa',
                acao: TextButton.icon(
                  onPressed: () => _criar(context, ref),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nova'),
                ),
                child: chaves!.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => ErroCarregar(
                    erro: e,
                    onTentar: () => ref.invalidate(chavesApiProvider),
                  ),
                  data: (l) => l.isEmpty
                      ? const SemDados('Nenhuma chave criada.')
                      : Column(
                          children: [
                            for (final k in l)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(k.nome),
                                subtitle: Text(
                                  '${k.prefixo}... · ${k.ativa ? 'Ativa' : 'Revogada'} · '
                                  '${k.limitePorMin}/min\n${k.permissoes.map(rotuloPermissaoChave).join(', ')}',
                                ),
                                isThreeLine: true,
                                trailing: k.ativa
                                    ? IconButton(
                                        tooltip: 'Revogar',
                                        icon: const Icon(Icons.block_rounded),
                                        onPressed: () =>
                                            _revogar(context, ref, k),
                                      )
                                    : null,
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              CartaoSecao(
                titulo: 'Webhooks',
                child: chaves.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => SemDados(textoErro(e)),
                  data: (l) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final k in l)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.webhook_rounded),
                          title: Text(k.nome),
                          subtitle: Text(
                            k.webhooks == 0
                                ? 'Nenhum webhook registrado'
                                : '${k.webhooks} webhook(s) registrado(s)',
                          ),
                        ),
                      if (l.isEmpty) const SemDados('Nenhuma chave criada.'),
                      const SizedBox(height: 4),
                      Text(
                        'Webhooks são registrados, testados e removidos pela própria API externa, '
                        'com a chave (cabeçalho x-api-key, permissão "Gerenciar webhooks"): o servidor '
                        'não oferece essas ações para o login do app. A web também só os lista.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Chaves só podem ser gerenciadas por administradores.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
