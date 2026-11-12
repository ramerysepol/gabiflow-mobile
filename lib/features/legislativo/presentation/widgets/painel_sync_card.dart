import '../../domain/recarregar_apos_espera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../domain/formatos.dart';
import '../../domain/sessoes_logica.dart';
import '../providers/legislativo_providers.dart';
import 'estados_legislativo.dart';

/// Status da sincronizacao + "Sincronizar agora" (so com legislativo:manage).
class PainelSyncCard extends ConsumerStatefulWidget {
  const PainelSyncCard({super.key, required this.sync});
  final StatusSync sync;

  @override
  ConsumerState<PainelSyncCard> createState() => _PainelSyncCardState();
}

class _PainelSyncCardState extends ConsumerState<PainelSyncCard> {
  bool _sincronizando = false;
  String? _aviso; // 429/409: mensagem do servidor

  Future<void> _sincronizar() async {
    setState(() {
      _sincronizando = true;
      _aviso = null;
    });
    final msg = ScaffoldMessenger.of(context);
    String texto;
    try {
      final r = await ref.read(legislativoDataSourceProvider).sincronizar();
      texto = r.erro != null
          ? 'Sincronização com erro: ${r.erro}'
          : !r.executado
          ? (r.motivo ?? 'Sincronização não executada')
          : 'Sincronização concluída: ${resumoSincronizacao(novas: r.novas, atualizadas: r.atualizadas, tramitacoes: r.tramitacoesNovas, votacoes: r.votacoesNovas, alertas: r.alertas)}';
      ref.invalidate(legislativoPainelProvider);
    } catch (e) {
      final continua = servidorContinuaTrabalhando(e);
      texto = continua
          ? 'A sincronização está demorando. Ela segue no servidor; o painel será atualizado sozinho.'
          : mensagemDeErro(e);
      if (continua) {
        recarregarComTentativas(
          () async => ref.invalidate(legislativoPainelProvider),
          ativo: () => mounted,
        );
      }
      if (e is ErroLegislativo &&
          (e.status == 429 ||
              e.status == 409 ||
              e.codigo == 'SYNC_RATE_LIMIT' ||
              e.codigo == 'SYNC_EM_ANDAMENTO')) {
        _aviso = e.mensagem;
      }
    }
    if (!mounted) {
      msg.showSnackBar(SnackBar(content: Text(texto)));
      return;
    }
    setState(() => _sincronizando = false);
    msg.showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sync;
    final cs = Theme.of(context).colorScheme;
    final pode = ref.watch(
      temPermissaoProvider(Permissoes.legislativoGerenciar),
    );
    final estilo = Theme.of(context).textTheme.bodySmall;
    return SecaoCartao(
      titulo: 'Sincronização',
      icone: Icons.sync_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Última sincronização: ${s.ultimaEm == null ? 'nunca' : tempoRelativo(s.ultimaEm)}',
            style: estilo,
          ),
          if (s.erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(s.erro!, style: estilo?.copyWith(color: cs.error)),
            )
          else if (s.ultimaEm != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Sem erros na última execução', style: estilo),
            ),
          const SizedBox(height: 4),
          Text(
            'Automática a cada 6 h. Sob demanda: 1 vez a cada 10 minutos.',
            style: estilo?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (_aviso != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_aviso!, style: estilo?.copyWith(color: cs.tertiary)),
            ),
          if (pode) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: (_sincronizando || !s.configurada)
                  ? null
                  : _sincronizar,
              icon: _sincronizando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              label: Text(
                _sincronizando
                    ? 'Sincronizando… pode levar minutos'
                    : 'Sincronizar agora',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
