import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/acesso_rapido_layout.dart';
import '../../domain/arrasto_acesso_rapido.dart';
import '../../domain/arrasto_geometria.dart';

/// Atalho em arrasto e de onde ele saiu.
class OrigemArrasto {
  const OrigemArrasto(this.id, {required this.doAcesso});
  final String id;

  /// True = ja esta no Acesso rapido (reordenar/remover); false = veio do menu
  /// de Modulos.
  final bool doAcesso;
}

/// Estado do arrasto em andamento. Guarda so o que e' da tela (dedo, alvo,
/// rolagem); as regras de decisao vivem em `domain/arrasto_*.dart`.
class ArrastoAcessoRapido extends ChangeNotifier with WidgetsBindingObserver {
  /// Marca o corpo do Acesso rapido (grade ou estado vazio).
  final gradeKey = GlobalKey(debugLabel: 'gradeAcessoRapido');
  final removerKey = GlobalKey(debugLabel: 'zonaRemoverAcessoRapido');

  /// Marca a area visivel de rolagem do Inicio.
  final viewportKey = GlobalKey(debugLabel: 'viewportInicio');
  ScrollController? rolagem;

  /// Atalhos exibidos agora (sem previa); o Acesso rapido atualiza no build.
  List<String> idsAtuais = const [];

  final _chaves = <String, GlobalKey>{};

  /// Chave estavel por atalho: mantem o Draggable vivo ao mudar de linha.
  GlobalKey chavePara(String id) => _chaves.putIfAbsent(id, GlobalKey.new);

  OrigemArrasto? _origem;
  Offset? _posicao;
  AlvoArrasto? _alvo;
  Duration? _ultimoTick;
  bool _quadroAgendado = false;

  bool get ativo => _origem != null;
  OrigemArrasto? get origem => _origem;
  AlvoArrasto? get alvo => _alvo;
  bool get sobreRemover => _alvo is AlvoRemover;

  PreviaGrade? get previa {
    final o = _origem;
    return o == null ? null : previaDaGrade(idsAtuais, o.id, _alvo);
  }

  /// Chamado pelo Acesso rapido a cada build. Se a lista mudou no meio do
  /// arrasto (ex.: chegada de dados), cancela.
  void sincronizarIds(List<String> ids) {
    final mudou = !listEquals(ids, idsAtuais);
    idsAtuais = ids;
    if (mudou && ativo) {
      scheduleMicrotask(cancelar);
    }
  }

  void iniciar(OrigemArrasto o) {
    if (ativo) return;
    _origem = o;
    _alvo = null;
    _posicao = null;
    _ultimoTick = null;
    WidgetsBinding.instance.addObserver(this);
    _agendarQuadro();
    notifyListeners();
  }

  void mover(Offset global) {
    if (!ativo) return;
    _posicao = global;
    _recalcular();
  }

  /// Fim do arrasto: devolve o resultado a aplicar (nulo se ja cancelado).
  ResultadoArrasto? soltar() {
    final o = _origem;
    if (o == null) return null;
    final r = aplicarSoltar(idsAtuais, o.id, _alvo);
    _encerrar();
    return r;
  }

  /// Cancela sem alterar nada (segundo plano, lista reconstruida, dispose).
  void cancelar() {
    if (!ativo) return;
    _encerrar();
  }

  final _montados = <String, int>{};
  String _chaveMontagem(OrigemArrasto o) => '${o.doAcesso}:${o.id}';

  /// Um [AtalhoArrastavel] desta origem entrou na arvore.
  void montou(OrigemArrasto o) =>
      _montados.update(_chaveMontagem(o), (n) => n + 1, ifAbsent: () => 1);

  /// Saiu da arvore. So cancela o arrasto se NAO sobrou outro widget da mesma
  /// origem (ex.: remontado por uma reconstrucao no mesmo quadro).
  void desmontou(OrigemArrasto o) {
    final chave = _chaveMontagem(o);
    final n = (_montados[chave] ?? 1) - 1;
    if (n <= 0) {
      _montados.remove(chave);
    } else {
      _montados[chave] = n;
    }
    final atual = _origem;
    if (atual != null && _chaveMontagem(atual) == chave) {
      scheduleMicrotask(() {
        final ainda = _origem;
        if (ainda != null &&
            _chaveMontagem(ainda) == chave &&
            !_montados.containsKey(chave)) {
          cancelar();
        }
      });
    }
  }

  void _encerrar() {
    _origem = null;
    _alvo = null;
    _posicao = null;
    WidgetsBinding.instance.removeObserver(this);
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      scheduleMicrotask(notifyListeners);
    } else {
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `inactive` pode ocorrer de passagem no Android (gaveta de notificacoes,
    // dialogo do sistema) sem o app sair de cena: so cancela ao sair de fato.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      cancelar();
    }
  }

  @override
  void dispose() {
    _origem = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Rect? _retangulo(GlobalKey k) {
    final c = k.currentContext;
    final box = c?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _recalcular() {
    final o = _origem;
    final p = _posicao;
    if (o == null || p == null) return;
    final zona = o.doAcesso ? _retangulo(removerKey) : null;
    final sobreZona = zona != null && zona.inflate(4).contains(p);

    AcertoGrade? acerto;
    final grade = _retangulo(gradeKey);
    if (grade != null) {
      final slots = quantidadeSlotsExibidos(o.id);
      final linhas = slots <= 0 ? 1 : calcularGrade(grade.width, slots).linhas;
      final alturaLinha =
          (grade.height - (linhas - 1) * espacoAcessoRapido) / linhas;
      acerto = acertarSlot(
        x: p.dx - grade.left,
        y: p.dy - grade.top,
        largura: grade.width,
        slots: slots,
        alturaLinha: alturaLinha,
      );
    }
    final novo = decidirAlvo(
      ids: idsAtuais,
      id: o.id,
      podeRemover: o.doAcesso,
      sobreRemover: sobreZona,
      acerto: acerto,
    );
    if (novo != _alvo) {
      _alvo = novo;
      notifyListeners();
    }
  }

  /// Celulas que a grade tem DESENHADAS agora (reflete a previa atual).
  int quantidadeSlotsExibidos(String id) =>
      previaDaGrade(idsAtuais, id, _alvo).ids.length;

  /// A grade do Acesso rapido esta inteira dentro da area visivel do Inicio?
  bool get acessoVisivel {
    final vp = _retangulo(viewportKey);
    final grade = _retangulo(gradeKey);
    if (vp == null || grade == null) return true;
    return grade.top >= vp.top - 0.5 && grade.bottom <= vp.bottom + 0.5;
  }

  /// Rolagem automatica: UNICA regra = se o Acesso rapido esta (em parte)
  /// fora da tela, sobe ate ele aparecer por inteiro e para. Com ele visivel
  /// o dedo nunca rola o Inicio (nem nas bordas).
  /// Um passo por QUADRO (e nao por timer): a posicao da grade lida aqui ja
  /// reflete o ultimo passo, sem ultrapassar o ponto de parada.
  void _agendarQuadro() {
    if (_quadroAgendado) return;
    _quadroAgendado = true;
    SchedulerBinding.instance.scheduleFrameCallback((agora) {
      _quadroAgendado = false;
      if (!ativo) return;
      _tick(agora);
      _agendarQuadro();
    });
  }

  void _tick(Duration agora) {
    final c = rolagem;
    if (c == null || !c.hasClients) return;
    final dt = _ultimoTick == null
        ? 0.016
        : math.min(0.05, (agora - _ultimoTick!).inMicroseconds / 1e6);
    _ultimoTick = agora;
    final vp = _retangulo(viewportKey);
    final grade = _retangulo(gradeKey);
    if (vp == null || grade == null) return;
    final falta = vp.top - grade.top; // > 0: grade acima do topo visivel
    if (falta <= 0.5) return;
    final pos = c.position;
    final passo = math.min(falta, velocidadeRevelarAcesso * dt);
    final destino = (pos.pixels - passo).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    if (destino == pos.pixels) return;
    c.jumpTo(destino);
    // O conteudo andou sob o dedo parado: reavalia o alvo no proximo quadro.
    SchedulerBinding.instance.addPostFrameCallback((_) => _recalcular());
  }
}

/// Velocidade (px/s) com que o Inicio sobe para revelar o Acesso rapido.
const velocidadeRevelarAcesso = 900.0;

final arrastoAcessoRapidoProvider = Provider<ArrastoAcessoRapido>((ref) {
  final c = ArrastoAcessoRapido();
  ref.onDispose(c.dispose);
  return c;
});
