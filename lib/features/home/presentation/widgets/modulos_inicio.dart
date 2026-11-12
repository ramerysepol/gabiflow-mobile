import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/acesso_rapido_provider.dart';
import '../../../../core/widgets/gradient_action_card.dart';
import '../../domain/atalhos_modulos.dart';
import '../../domain/cores_atalhos.dart';
import '../providers/legislativo_alertas_provider.dart';
import 'atalho_arrastavel.dart';
import 'icones_atalhos.dart';

/// Todos os modulos do app, em secoes recolhiveis com os nomes do menu web.
/// Cada item so aparece com a permissao (e a flag de modulo) do menu web.
class ModulosInicio extends ConsumerWidget {
  const ModulosInicio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secoes = ref.watch(secoesModulosProvider);
    if (secoes.isEmpty) return const SizedBox.shrink();
    final naoLidos = ref.watch(legislativoNaoLidosProvider).valueOrNull ?? 0;
    final cs = Theme.of(context).colorScheme;

    // Material (e nao DecoratedBox) para o ListTile pintar o toque por cima.
    return Material(
      color: cs.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Column(
          children: [
            for (var i = 0; i < secoes.length; i++)
              ExpansionTile(
                key: PageStorageKey('secao_${secoes[i].titulo}'),
                initiallyExpanded: i == 0,
                dense: true,
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                title: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 14,
                      decoration: BoxDecoration(
                        color: corDaSecao(secoes[i].titulo),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        secoes[i].titulo,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                children: [
                  LayoutBuilder(
                    builder: (context, c) {
                      const espaco = 8.0;
                      final largura = ((c.maxWidth - espaco * 2) / 3).clamp(
                        0.0,
                        double.infinity,
                      );
                      final itens = secoes[i].itens;
                      return Column(
                        children: [
                          for (var k = 0; k < itens.length; k += 3)
                            Padding(
                              padding: EdgeInsets.only(
                                top: k == 0 ? 0 : espaco,
                              ),
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var j = k; j < k + 3; j++) ...[
                                      if (j > k) const SizedBox(width: espaco),
                                      SizedBox(
                                        width: largura,
                                        child: j < itens.length
                                            ? _AtalhoTile(
                                                atalho: itens[j],
                                                icone:
                                                    iconesAtalhos[itens[j]
                                                        .id] ??
                                                    Icons.apps_rounded,
                                                badge:
                                                    itens[j].id == 'legislativo'
                                                    ? naoLidos
                                                    : 0,
                                              )
                                            : null,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AtalhoTile extends StatelessWidget {
  const _AtalhoTile({
    required this.atalho,
    required this.icone,
    required this.badge,
  });

  final AtalhoModulo atalho;
  final IconData icone;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: badge > 0
          ? '${atalho.titulo}, $badge alertas não lidos'
          : atalho.titulo,
      child: AtalhoArrastavel(
        id: atalho.id,
        doAcesso: false,
        construir: (c) => GradientActionCard(
          compacto: true,
          titulo: atalho.titulo,
          subtitulo: '',
          icone: icone,
          cores: coresDoAtalho(atalho.id),
          badge: badge > 0 ? (badge > 99 ? '99+' : '$badge') : null,
          onTap: () => atalho.aba ? c.go(atalho.rota) : c.push(atalho.rota),
        ),
      ),
    );
  }
}
