import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../configuracoes/domain/permissoes_config.dart';
import '../../../whatsapp_gestao/domain/permissoes_gestao.dart';
import '../../data/ia_saude_repositorio.dart';
import '../../domain/alerta_ia.dart';
import '../../domain/modo_alerta.dart';
import '../../domain/textos_saude.dart';
import '../providers/saude_ia_provider.dart';
import 'cores_alerta_ia.dart';

const rotaIaConfiguracoes = '/home/configuracoes/ia';
const rotaBotWhatsapp = '/home/whatsapp-gestao/bot';

/// Abre a folha com cada chave que está com problema.
Future<void> abrirDetalhesSaudeIa(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => const DetalhesSaudeIaSheet(),
  );
}

class DetalhesSaudeIaSheet extends ConsumerStatefulWidget {
  const DetalhesSaudeIaSheet({super.key});

  @override
  ConsumerState<DetalhesSaudeIaSheet> createState() => _Estado();
}

class _Estado extends ConsumerState<DetalhesSaudeIaSheet> {
  bool _testando = false;
  String? _aviso;

  Future<void> _testar() async {
    setState(() {
      _testando = true;
      _aviso = null;
    });
    String aviso;
    try {
      final r = await ref.read(iaSaudeRepositorioProvider).diagnosticar();
      aviso = r.problemas == 0
          ? 'Teste concluído: as chaves responderam normalmente.'
          : 'Teste concluído: ${r.problemas} de ${r.total} chave(s) com problema.';
    } on IaSaudeErro catch (e) {
      aviso = e.status == 429
          ? textoAguarde(e.retryAfter)
          : 'Não foi possível testar agora. Tente de novo em instantes.';
    } catch (_) {
      aviso = 'Não foi possível testar agora. Tente de novo em instantes.';
    }
    if (mounted) setState(() => _aviso = aviso);
    await ref.read(saudeIaProvider.notifier).atualizar();
    if (mounted) setState(() => _testando = false);
  }

  void _irPara(String rota) {
    final roteador = GoRouter.of(context);
    Navigator.of(context).pop();
    roteador.push(rota);
  }

  @override
  Widget build(BuildContext context) {
    final saude = ref.watch(saudeIaProvider).saude;
    final modo = modoDoAlerta(saude);
    final tema = Theme.of(context);
    final podeIa = ref.watch(
      temAlgumaPermissaoProvider([
        PermissoesConfig.identidade,
        PermissoesConfig.configEditar,
      ]),
    );
    final podeBot = ref.watch(temPermissaoProvider(PermissoesGestao.bot));
    final podeTestar = ref.watch(
      temAlgumaPermissaoProvider([
        PermissoesGestao.bot,
        PermissoesConfig.configEditar,
      ]),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenH,
          0,
          AppSpacing.screenH,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Problemas com a IA',
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (modo == ModoAlertaIa.nenhum)
              Text(
                _aviso ?? 'Tudo certo: nenhum problema com as IAs agora.',
                key: const ValueKey('sem_problemas'),
              )
            else if (modo == ModoAlertaIa.simples)
              const Text(textoUsuarioSemDetalhes)
            else ...[
              for (final a in saude.alertas)
                _ItemAlerta(
                  alerta: a,
                  podeConfigurar: a.origem == 'bot' ? podeBot : podeIa,
                  aoConfigurar: () => _irPara(
                    a.origem == 'bot' ? rotaBotWhatsapp : rotaIaConfiguracoes,
                  ),
                ),
              if (_aviso != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(_aviso!, key: const ValueKey('aviso_teste')),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  if (podeTestar)
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('botao_testar_ia'),
                        onPressed: _testando ? null : _testar,
                        icon: _testando
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded),
                        label: const Text('Testar agora'),
                      ),
                    ),
                  if (podeTestar) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton.tonal(
                      key: const ValueKey('botao_lembrar_depois'),
                      onPressed: () {
                        ref.read(saudeIaProvider.notifier).adiar();
                        Navigator.of(context).pop();
                      },
                      child: const Text('Lembrar depois'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ItemAlerta extends StatelessWidget {
  const _ItemAlerta({
    required this.alerta,
    required this.podeConfigurar,
    required this.aoConfigurar,
  });

  final AlertaIa alerta;
  final bool podeConfigurar;
  final VoidCallback aoConfigurar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cor = corAlertaIa(context, alerta.situacao);
    final desde = textoDesde(alerta.desde);
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: cor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(iconeAlertaIa(alerta.situacao), color: cor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rotuloChave(alerta),
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            desde == null
                ? tituloSituacao(alerta.situacao)
                : '${tituloSituacao(alerta.situacao)} · desde $desde',
            style: tema.textTheme.bodyMedium?.copyWith(
              color: cor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (alerta.mensagem.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(alerta.mensagem, style: tema.textTheme.bodyMedium),
          ],
          if (alerta.modulosAfetados.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Afeta: ${alerta.modulosAfetados.join(', ')}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (podeConfigurar)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: ValueKey('configurar_${alerta.chave}'),
                onPressed: aoConfigurar,
                child: const Text('Configurar'),
              ),
            ),
        ],
      ),
    );
  }
}
