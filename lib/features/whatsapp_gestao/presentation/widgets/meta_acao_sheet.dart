// Acoes por numero Meta que nao dependem do popup do Facebook:
// registrar com PIN, verificar (SMS/voz + codigo) e trocar o nome de exibicao.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/numeros_logica.dart';
import '../providers/numeros_providers.dart';
import 'dialogos_gestao.dart';

enum AcaoMeta { registrar, verificar, nome }

/// true se algo foi alterado no servidor (para recarregar a lista).
Future<bool> abrirAcaoMeta(
  BuildContext context, {
  required AcaoMeta acao,
  required String phoneNumberId,
  required String titulo,
}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _Sheet(acao: acao, id: phoneNumberId, titulo: titulo),
  );
  return r == true;
}

class _Sheet extends ConsumerStatefulWidget {
  const _Sheet({required this.acao, required this.id, required this.titulo});
  final AcaoMeta acao;
  final String id;
  final String titulo;
  @override
  ConsumerState<_Sheet> createState() => _State();
}

class _State extends ConsumerState<_Sheet> {
  final _c = TextEditingController();
  String _metodo = 'SMS';
  bool _codigoPedido = false;
  bool _ocupado = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _rodar(
    Future<void> Function() f,
    String sucesso, {
    bool fecha = true,
  }) async {
    setState(() => _ocupado = true);
    final ok = await executarComAviso(context, f, sucesso: sucesso);
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (ok && fecha) Navigator.pop(context, true);
  }

  Future<void> _confirmar() async {
    final ds = ref.read(numerosDataSourceProvider);
    switch (widget.acao) {
      case AcaoMeta.registrar:
        final e = validarPin(_c.text);
        if (e != null) return avisar(context, e, erro: true);
        final ok = await confirmarAcao(
          context,
          titulo: 'Registrar número?',
          texto:
              'O número será registrado na Cloud API da Meta com o PIN informado.',
          rotulo: 'Registrar',
        );
        if (!ok || !mounted) return;
        return _rodar(
          () => ds.registrarMeta(widget.id, _c.text.trim()),
          'Número registrado',
        );
      case AcaoMeta.nome:
        final e = validarNomeExibicao(_c.text);
        if (e != null) return avisar(context, e, erro: true);
        final ok = await confirmarAcao(
          context,
          titulo: 'Enviar nome para análise?',
          texto:
              'O novo nome "${_c.text.trim()}" passa por análise da Meta antes de valer.',
          rotulo: 'Enviar',
        );
        if (!ok || !mounted) return;
        return _rodar(
          () => ds.trocarNomeMeta(widget.id, _c.text.trim()),
          'Nome enviado para análise',
        );
      case AcaoMeta.verificar:
        final e = validarCodigo(_c.text);
        if (e != null) return avisar(context, e, erro: true);
        return _rodar(
          () => ds.confirmarCodigoMeta(widget.id, _c.text.trim()),
          'Número verificado',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.acao;
    final pedindoCodigo = a == AcaoMeta.verificar && !_codigoPedido;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.titulo, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (pedindoCodigo) ...[
            const Text('A Meta envia um código de 6 dígitos para o número.'),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'SMS', label: Text('SMS')),
                ButtonSegment(value: 'VOICE', label: Text('Ligação')),
              ],
              selected: {_metodo},
              onSelectionChanged: (s) => setState(() => _metodo = s.first),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _ocupado
                  ? null
                  : () async {
                      await _rodar(
                        () => ref
                            .read(numerosDataSourceProvider)
                            .pedirCodigoMeta(widget.id, _metodo),
                        'Código enviado',
                        fecha: false,
                      );
                      if (mounted) setState(() => _codigoPedido = true);
                    },
              child: const Text('Enviar código'),
            ),
          ] else ...[
            TextField(
              controller: _c,
              keyboardType: a == AcaoMeta.nome
                  ? TextInputType.text
                  : TextInputType.number,
              obscureText: a == AcaoMeta.registrar,
              decoration: InputDecoration(
                labelText: switch (a) {
                  AcaoMeta.registrar =>
                    'PIN de verificação em duas etapas (6 dígitos)',
                  AcaoMeta.verificar => 'Código recebido',
                  AcaoMeta.nome => 'Novo nome de exibição',
                },
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _ocupado ? null : _confirmar,
              child: Text(
                a == AcaoMeta.verificar ? 'Confirmar código' : 'Continuar',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
