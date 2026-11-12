import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/supervisor_logica.dart';
import '../providers/supervisor_providers.dart';
import 'confirmacao.dart';
import 'supervisor_cores.dart';

Future<void> mostrarAutoEncerrar(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _AutoEncerrarSheet(),
    );

const _statusOpcoes = [
  ('waiting', 'Aguardando'),
  ('active', 'Ativas'),
  ('all', 'Aguardando e ativas'),
];

/// Fluxo em duas etapas, como na web: primeiro SIMULA (dry_run, nada muda) e
/// mostra quantas conversas seriam encerradas; so' depois libera o encerramento.
class _AutoEncerrarSheet extends ConsumerStatefulWidget {
  const _AutoEncerrarSheet();
  @override
  ConsumerState<_AutoEncerrarSheet> createState() => _State();
}

class _State extends ConsumerState<_AutoEncerrarSheet> {
  String _status = 'waiting';
  int _dias = 7;
  int? _simulado; // quantidade da ultima simulacao (com os parametros atuais)
  bool _ocupado = false;
  String? _resultado;

  void _mudou(VoidCallback f) => setState(() {
    f();
    _simulado = null;
    _resultado = null;
  });

  Future<void> _simular() async {
    setState(() => _ocupado = true);
    try {
      final n = await ref
          .read(supervisorDataSourceProvider)
          .autoEncerrar(dias: _dias, status: _status, simular: true);
      if (mounted) setState(() => _simulado = n);
    } catch (e) {
      if (mounted) avisarErro(context, e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _executar() async {
    final n = _simulado ?? 0;
    final ok = await confirmarAcao(
      context,
      titulo: 'Encerrar conversas paradas?',
      texto:
          '${textoImpactoAutoEncerramento(quantidade: n, dias: _dias, status: _status)} '
          'Isso encerra conversas reais e não pode ser desfeito em lote. '
          'O número pode ter mudado desde a simulação.',
      rotuloConfirmar: 'Encerrar agora',
      destrutiva: true,
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      final feitas = await ref
          .read(supervisorDataSourceProvider)
          .autoEncerrar(dias: _dias, status: _status, simular: false);
      atualizarPainel(ref);
      if (mounted) {
        setState(() {
          _simulado = null;
          _resultado = plural(
            feitas,
            'conversa encerrada',
            'conversas encerradas',
          );
        });
      }
    } catch (e) {
      if (mounted) avisarErro(context, e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sim = _simulado;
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
            'Finalização automática',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Encerra conversas sem movimento. Primeiro simule para ver o impacto.',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(
              labelText: 'Quais conversas',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final (v, r) in _statusOpcoes)
                DropdownMenuItem(value: v, child: Text(r)),
            ],
            onChanged: _ocupado
                ? null
                : (v) => _mudou(() => _status = v ?? _status),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Text('Sem movimento há (dias)')),
              IconButton(
                onPressed: _ocupado || _dias <= 1
                    ? null
                    : () => _mudou(() => _dias--),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$_dias', style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                onPressed: _ocupado || _dias >= 365
                    ? null
                    : () => _mudou(() => _dias++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          if (sim != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    (sim == 0 ? cs.surfaceContainerHighest : corAviso(context))
                        .withValues(alpha: sim == 0 ? 1 : 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                textoImpactoAutoEncerramento(
                  quantidade: sim,
                  dias: _dias,
                  status: _status,
                ),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          if (_resultado != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Concluído: $_resultado.',
                style: TextStyle(
                  color: corSucesso(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _ocupado ? null : _simular,
                  child: const Text('Simular'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: cs.error),
                  onPressed: _ocupado || sim == null || sim == 0
                      ? null
                      : _executar,
                  child: Text(
                    sim == null || sim == 0 ? 'Encerrar' : 'Encerrar $sim',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
