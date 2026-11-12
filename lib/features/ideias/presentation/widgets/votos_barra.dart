import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/ideia.dart';
import '../providers/ideias_providers.dart';
import 'ideias_comuns.dart';

/// Apoiar / não apoiar. Tocar de novo no mesmo voto remove (voto 0), como na web.
class VotosBarra extends ConsumerStatefulWidget {
  const VotosBarra(this.ideia, {super.key});
  final Ideia ideia;

  @override
  ConsumerState<VotosBarra> createState() => _State();
}

class _State extends ConsumerState<VotosBarra> {
  late int _pos = widget.ideia.votosPositivos;
  late int _neg = widget.ideia.votosNegativos;
  late int? _meu = widget.ideia.meuVoto;
  bool _ocupado = false;

  @override
  void didUpdateWidget(VotosBarra old) {
    super.didUpdateWidget(old);
    final a = old.ideia, n = widget.ideia;
    // Também reinicia quando um refresh traz contadores ou voto novos.
    if (a.id != n.id ||
        a.votosPositivos != n.votosPositivos ||
        a.votosNegativos != n.votosNegativos ||
        a.meuVoto != n.meuVoto) {
      _pos = widget.ideia.votosPositivos;
      _neg = widget.ideia.votosNegativos;
      _meu = widget.ideia.meuVoto;
    }
  }

  Future<void> _votar(int valor) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      final r = await ref
          .read(ideiasDataSourceProvider)
          .votar(widget.ideia.id, _meu == valor ? 0 : valor);
      if (!mounted) return;
      setState(() {
        _pos = r.pos;
        _neg = r.neg;
        _meu = r.meu;
      });
    } catch (e) {
      if (mounted) avisar(context, textoDoErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Widget _botao(int valor, IconData icone, int n, Color cor) {
    final ativo = _meu == valor;
    return InkWell(
      onTap: _ocupado ? null : () => _votar(valor),
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: ativo ? cor.withValues(alpha: 0.14) : null,
          border: Border.all(
            color: ativo ? cor : Theme.of(context).dividerColor,
          ),
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 16, color: ativo ? cor : null),
            const SizedBox(width: 6),
            Text(
              '$n',
              style: TextStyle(
                color: ativo ? cor : null,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _botao(1, Icons.thumb_up_alt_outlined, _pos, AppColors.successLight),
      const SizedBox(width: 8),
      _botao(-1, Icons.thumb_down_alt_outlined, _neg, AppColors.dangerLight),
    ],
  );
}
