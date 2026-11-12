import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/acesso_rapido_layout.dart';
import '../../domain/acesso_rapido_selecao.dart';
import '../../../../core/widgets/gradient_action_card.dart';
import '../../domain/atalhos_modulos.dart';
import '../../domain/cores_atalhos.dart';
import '../../domain/arrasto_acesso_rapido.dart';
import '../providers/acesso_rapido_provider.dart';
import '../providers/arrasto_acesso_rapido_controller.dart';
import 'atalho_arrastavel.dart';
import 'icones_atalhos.dart';
import 'personalizar_acesso_rapido.dart';

/// Acesso rapido do Inicio: ate 6 atalhos escolhidos pelo usuario. A altura
/// e' sempre a do conteudo (sem altura fixa), entao nunca invade "Módulos".
/// Aceita arrastar modulos para ca e reordenar/remover arrastando.
class AcessoRapido extends ConsumerWidget {
  const AcessoRapido({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escolha = ref.watch(acessoRapidoProvider);
    final secoes = ref.watch(secoesAcessoRapidoProvider);
    final atalhos = atalhosEfetivos(escolha.ids, secoes);
    final ctrl = ref.watch(arrastoAcessoRapidoProvider);
    ctrl.sincronizarIds([for (final a in atalhos) a.id]);
    final indice = {
      for (final s in secoes)
        for (final a in s.itens) a.id: a,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'ACESSO RÁPIDO',
                style: AppTextStyles.eyebrow(context),
              ),
            ),
            if (secoes.isNotEmpty)
              IconButton(
                tooltip: 'Personalizar acesso rápido',
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => abrirPersonalizarAcessoRapido(context),
              ),
          ],
        ),
        if (escolha.carregado)
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) {
              final previa = ctrl.previa;
              final ids = previa?.ids ?? [for (final a in atalhos) a.id];
              return SizedBox(
                key: ctrl.gradeKey,
                width: double.infinity,
                child: ids.isEmpty
                    ? _Vazio(
                        onTap: () => abrirPersonalizarAcessoRapido(context),
                      )
                    : _Grade(
                        ids: ids,
                        indice: indice,
                        previa: previa,
                        ctrl: ctrl,
                      ),
              );
            },
          ),
      ],
    );
  }
}

class _Grade extends StatelessWidget {
  const _Grade({
    required this.ids,
    required this.indice,
    required this.previa,
    required this.ctrl,
  });
  final List<String> ids;
  final Map<String, AtalhoModulo> indice;
  final PreviaGrade? previa;
  final ArrastoAcessoRapido ctrl;

  Widget _slot(BuildContext context, int j) {
    final atalho = indice[ids[j]];
    if (atalho == null) return const SizedBox.shrink();
    Widget cartao(BuildContext _) => _Atalho(atalho: atalho);
    if (previa?.indiceVaga == j && !(ctrl.origem?.doAcesso ?? false)) {
      return CartaoFantasma(child: cartao(context));
    }
    Widget w = AtalhoArrastavel(
      key: ctrl.chavePara(atalho.id),
      id: atalho.id,
      doAcesso: true,
      construirFantasma: (c) => CartaoFantasma(child: cartao(c)),
      construir: cartao,
    );
    if (previa?.indiceSubstituir == j) w = CartaoSubstituir(child: w);
    return w;
  }

  @override
  Widget build(BuildContext context) {
    // Texto do atalho cresce com a fonte do sistema/app, mas com teto: a
    // altura da linha acompanha o conteudo (IntrinsicHeight).
    final escala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.25);
    return LayoutBuilder(
      builder: (context, c) {
        final g = calcularGrade(c.maxWidth, ids.length);
        final linhas = <Widget>[];
        for (var i = 0; i < ids.length; i += g.colunas) {
          final fim = (i + g.colunas).clamp(0, ids.length);
          linhas.add(
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : espacoAcessoRapido),
              child: IntrinsicHeight(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < fim; j++) ...[
                      if (j > i) const SizedBox(width: espacoAcessoRapido),
                      SizedBox(
                        width: g.larguraAtalho,
                        child: _slot(context, j),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: escala),
          child: Column(children: linhas),
        );
      },
    );
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho({required this.atalho});
  final AtalhoModulo atalho;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: atalho.titulo,
      child: GradientActionCard(
        compacto: true,
        titulo: atalho.titulo,
        subtitulo: '',
        icone: iconesAtalhos[atalho.id] ?? Icons.apps_rounded,
        cores: coresDoAtalho(atalho.id),
        onTap: () =>
            atalho.aba ? context.go(atalho.rota) : context.push(atalho.rota),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.tune_rounded, size: 18),
      label: const Text('Personalizar acesso rápido'),
    ),
  );
}
