import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/conversa_models.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/supervisor_providers.dart';
import 'confirmacao.dart';

Future<void> mostrarReatribuir(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ReatribuirSheet(),
    );

const _modos = [
  (
    'round_robin',
    'Distribuir entre todos',
    'Divide igualmente entre os atendentes ativos',
  ),
  ('to_user', 'Para outro atendente', 'Move todas para um único atendente'),
  (
    'to_unassigned',
    'Devolver para a fila',
    'Remove a atribuição; volta para aguardando',
  ),
];

class _ReatribuirSheet extends ConsumerStatefulWidget {
  const _ReatribuirSheet();
  @override
  ConsumerState<_ReatribuirSheet> createState() => _State();
}

class _State extends ConsumerState<_ReatribuirSheet> {
  AtendenteOpcao? _origem;
  AtendenteOpcao? _destino;
  String _modo = 'round_robin';
  final _motivo = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  bool get _valido =>
      _origem != null &&
      (_modo != 'to_user' || (_destino != null && _destino!.id != _origem!.id));

  int? _carga() {
    final l = ref.read(resumoSupervisorProvider).valueOrNull?.atendentes;
    if (l == null || _origem == null) return null;
    for (final a in l) {
      if (a.id == _origem!.id) return a.conversasAtivas;
    }
    return 0;
  }

  Future<void> _enviar() async {
    final o = _origem!;
    final carga = _carga();
    final destinoTxt = switch (_modo) {
      'to_user' => 'para ${_destino!.nome}',
      'to_unassigned' => 'de volta para a fila',
      _ => 'entre os atendentes ativos',
    };
    final quantas = carga == null
        ? 'todas as conversas aguardando/ativas de ${o.nome}'
        : '${plural(carga, 'conversa', 'conversas')} aguardando/ativas de ${o.nome}';
    final ok = await confirmarAcao(
      context,
      titulo: 'Reatribuir conversas?',
      texto:
          'Vamos mover $quantas $destinoTxt. '
          'A ação fica registrada na auditoria.',
      rotuloConfirmar: 'Reatribuir',
    );
    if (!ok || !mounted) return;
    setState(() => _enviando = true);
    try {
      final r = await ref
          .read(supervisorDataSourceProvider)
          .reatribuirEmMassa(
            deUsuario: o.id,
            modo: _modo,
            paraUsuario: _destino?.id,
            motivo: _motivo.text.trim(),
          );
      if (!mounted) return;
      avisar(
        context,
        plural(r.afetadas, 'conversa reatribuída', 'conversas reatribuídas'),
      );
      atualizarPainel(ref);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      avisarErro(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final atendentes = ref.watch(atendentesDisponiveisProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reatribuir fila de um atendente',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          atendentes.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                const Text('Não foi possível carregar os atendentes.'),
            data: (l) => Column(
              children: [
                DropdownButtonFormField<AtendenteOpcao>(
                  initialValue: _origem,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Atendente de origem',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final a in l)
                      DropdownMenuItem(value: a, child: Text(a.nome)),
                  ],
                  onChanged: (v) => setState(() => _origem = v),
                ),
                if (_modo == 'to_user') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<AtendenteOpcao>(
                    initialValue: _destino,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Atendente de destino',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final a in l)
                        if (a.id != _origem?.id)
                          DropdownMenuItem(value: a, child: Text(a.nome)),
                    ],
                    onChanged: (v) => setState(() => _destino = v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          RadioGroup<String>(
            groupValue: _modo,
            onChanged: (v) => setState(() => _modo = v ?? _modo),
            child: Column(
              children: [
                for (final (v, t, d) in _modos)
                  RadioListTile<String>(
                    value: v,
                    contentPadding: EdgeInsets.zero,
                    title: Text(t),
                    subtitle: Text(d),
                  ),
              ],
            ),
          ),
          TextField(
            controller: _motivo,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Motivo (opcional)',
              hintText: 'Ex.: atendente de férias',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _valido && !_enviando ? _enviar : null,
              child: const Text('Continuar'),
            ),
          ),
        ],
      ),
    );
  }
}
