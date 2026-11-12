import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/painel_modelos.dart';
import '../providers/emendas_providers.dart';

const _rotuloTipoDestinatario = {
  'municipe': 'munícipe da demanda',
  'eleitor': 'solicitante',
  'lideranca': 'liderança',
};

/// Prévia editável do aviso por WhatsApp e lista de destinatários.
class AvisoStatusSecao extends ConsumerStatefulWidget {
  const AvisoStatusSecao({
    super.key,
    required this.destinacaoId,
    required this.status,
    required this.controlador,
    required this.aoCarregarDestinatarios,
  });

  final int destinacaoId;
  final String status;
  final TextEditingController controlador;
  final ValueChanged<int> aoCarregarDestinatarios;

  @override
  ConsumerState<AvisoStatusSecao> createState() => _State();
}

class _State extends ConsumerState<AvisoStatusSecao> {
  bool _carregando = true;
  String? _erro;
  List<DestinatarioAviso> _destinatarios = const [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void didUpdateWidget(covariant AvisoStatusSecao antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.status != widget.status) _carregar();
  }

  Future<void> _carregar() async {
    final status = widget.status;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(emendasDataSourceProvider)
          .previaAviso(widget.destinacaoId, status);
      if (!mounted || status != widget.status) return;
      widget.controlador.text = r.mensagem;
      setState(() {
        _destinatarios = r.destinatarios;
        _carregando = false;
      });
      widget.aoCarregarDestinatarios(r.destinatarios.length);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e is ErroApi ? e.mensagem : mensagemAmigavel(e);
        _carregando = false;
      });
      widget.aoCarregarDestinatarios(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prévia da mensagem (pode editar antes de enviar)',
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controlador,
          minLines: 4,
          maxLines: 8,
          maxLength: 4000,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Mensagem ao solicitante',
          ),
        ),
        if (_erro != null)
          Text(_erro!, style: tt.bodySmall?.copyWith(color: cs.error)),
        if (_destinatarios.isEmpty && _erro == null)
          Text(
            'Nenhum solicitante com telefone — o aviso não poderá ser enviado.',
            style: tt.bodySmall?.copyWith(color: const Color(0xFFB45309)),
          ),
        for (final d in _destinatarios)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(Icons.person_outline, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${d.nome} · ${d.telefone} · ${_rotuloTipoDestinatario[d.tipo] ?? d.tipo}',
                    style: tt.bodySmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
