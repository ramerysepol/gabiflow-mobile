import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/arrasto_acesso_rapido_acoes.dart';
import '../providers/arrasto_acesso_rapido_controller.dart';

/// Atraso do toque longo: curto o bastante para a pessoa "pressionar e
/// arrastar", longo o bastante para deslizar o dedo e rolar a pagina.
const atrasoLevantarAtalho = Duration(milliseconds: 220);

/// Torna um cartao de atalho arrastavel com TOQUE LONGO (o toque curto e a
/// rolagem continuam normais). Com leitor de tela em exploracao por toque nao
/// arrasta: o lapis do Acesso rapido cobre tudo.
///
/// O cartao, o feedback e o "fantasma" sao construidos por FUNCAO: cada lugar
/// da arvore recebe uma instancia nova (nunca a mesma, que poderia levar uma
/// GlobalKey para dois lugares ao mesmo tempo).
class AtalhoArrastavel extends ConsumerStatefulWidget {
  const AtalhoArrastavel({
    super.key,
    required this.id,
    required this.doAcesso,
    required this.construir,
    this.construirFantasma,
  });

  final String id;
  final bool doAcesso;
  final WidgetBuilder construir;

  /// O que fica no lugar enquanto o cartao esta levantado (padrao: o proprio
  /// cartao esmaecido, assim o menu nao "pula").
  final WidgetBuilder? construirFantasma;

  @override
  ConsumerState<AtalhoArrastavel> createState() => _Estado();
}

class _Estado extends ConsumerState<AtalhoArrastavel> {
  double? _largura;
  late final ArrastoAcessoRapido _ctrl;
  late OrigemArrasto _origem = OrigemArrasto(
    widget.id,
    doAcesso: widget.doAcesso,
  );

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(arrastoAcessoRapidoProvider);
    _ctrl.montou(_origem);
  }

  @override
  void didUpdateWidget(AtalhoArrastavel antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.id != widget.id || antigo.doAcesso != widget.doAcesso) {
      _ctrl.desmontou(_origem);
      _origem = OrigemArrasto(widget.id, doAcesso: widget.doAcesso);
      _ctrl.montou(_origem);
    }
  }

  @override
  void dispose() {
    _ctrl.desmontou(_origem);
    super.dispose();
  }

  void _soltou() {
    final r = _ctrl.soltar();
    if (r != null) aplicarResultadoArrasto(ref, context, r);
  }

  @override
  Widget build(BuildContext context) {
    // NAO desligar o arrasto por `MediaQuery.accessibleNavigation`: em
    // aparelhos com qualquer servico de acessibilidade ligado (ex.: antivirus
    // Kaspersky no Samsung) esse valor vem `true` mesmo sem leitor de tela, e o
    // cartao nunca levantava. Quem usa leitor de tela continua tendo o lapis.
    final midia = MediaQuery.of(context);
    return LongPressDraggable<OrigemArrasto>(
      data: _origem,
      maxSimultaneousDrags: 1,
      delay: atrasoLevantarAtalho,
      // Builder: a largura so e' conhecida em onDragStarted (cartao dentro de
      // IntrinsicHeight nao pode usar LayoutBuilder).
      feedback: Builder(
        builder: (ctx) => MediaQuery(
          data: midia,
          child: Material(
            type: MaterialType.transparency,
            child: SizedBox(
              width: _largura,
              child: Transform.scale(
                scale: 1.08,
                child: Opacity(
                  opacity: 0.92,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(blurRadius: 16, color: Color(0x66000000)),
                      ],
                    ),
                    child: widget.construir(ctx),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      childWhenDragging: Builder(
        builder: (ctx) =>
            widget.construirFantasma?.call(ctx) ??
            Opacity(
              opacity: 0.35,
              child: IgnorePointer(child: widget.construir(ctx)),
            ),
      ),
      onDragStarted: () {
        HapticFeedback.mediumImpact();
        final caixa = context.findRenderObject();
        if (caixa is RenderBox && caixa.hasSize) _largura = caixa.size.width;
        _ctrl.iniciar(_origem);
      },
      onDragUpdate: (d) => _ctrl.mover(d.globalPosition),
      onDragEnd: (_) => _soltou(),
      child: widget.construir(context),
    );
  }
}

/// Vaga onde o atalho vai cair: o proprio cartao esmaecido com contorno.
class CartaoFantasma extends StatelessWidget {
  const CartaoFantasma({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        Opacity(opacity: 0.3, child: IgnorePointer(child: child)),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cor, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Destaque "Substituir" sobre o atalho que sera trocado.
class CartaoSubstituir extends StatelessWidget {
  const CartaoSubstituir({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cs.error.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.onError, width: 2),
              ),
              child: Center(
                child: Text(
                  'Substituir',
                  style: TextStyle(
                    color: cs.onError,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
