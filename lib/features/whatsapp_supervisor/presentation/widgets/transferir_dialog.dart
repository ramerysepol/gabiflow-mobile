import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/conversa_models.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/supervisor_providers.dart';
import 'confirmacao.dart';

/// Transferencia em massa. Devolve true quando algo foi transferido.
Future<bool> mostrarTransferir(
  BuildContext context,
  WidgetRef ref,
  List<int> ids,
) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _TransferirSheet(ids: ids),
  );
  return r ?? false;
}

class _TransferirSheet extends ConsumerStatefulWidget {
  const _TransferirSheet({required this.ids});
  final List<int> ids;
  @override
  ConsumerState<_TransferirSheet> createState() => _State();
}

class _State extends ConsumerState<_TransferirSheet> {
  AtendenteOpcao? _destino;
  final _motivo = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final d = _destino;
    if (d == null) return;
    final ok = await confirmarAcao(
      context,
      titulo: 'Transferir conversas?',
      texto: textoConfirmacaoEmMassa(
        verbo: 'transferir',
        quantidade: widget.ids.length,
        destino: d.nome,
      ),
      rotuloConfirmar: 'Transferir ${widget.ids.length}',
    );
    if (!ok || !mounted) return;
    setState(() => _enviando = true);
    try {
      final r = await ref
          .read(supervisorDataSourceProvider)
          .transferirEmMassa(
            ids: widget.ids,
            paraUsuario: d.id,
            motivo: _motivo.text.trim(),
          );
      if (!mounted) return;
      avisar(
        context,
        '${plural(r.afetadas, 'conversa transferida', 'conversas transferidas')} para ${d.nome}'
        '${r.falhas > 0 ? ' (${r.falhas} com erro)' : ''}',
      );
      Navigator.pop(context, r.afetadas > 0);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      avisarErro(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final atendentes = ref.watch(atendentesDisponiveisProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transferir ${plural(widget.ids.length, 'conversa', 'conversas')}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          atendentes.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                Text('Erro ao carregar atendentes: ${e.toString()}'),
            data: (l) => DropdownButtonFormField<AtendenteOpcao>(
              initialValue: _destino,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Transferir para',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final a in l)
                  DropdownMenuItem(value: a, child: Text(a.nome)),
              ],
              onChanged: (v) => setState(() => _destino = v),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _motivo,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Motivo (opcional)',
              hintText: 'Ex.: redistribuição por ausência do atendente',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _destino == null || _enviando ? null : _enviar,
              child: _enviando
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Continuar'),
            ),
          ),
        ],
      ),
    );
  }
}
