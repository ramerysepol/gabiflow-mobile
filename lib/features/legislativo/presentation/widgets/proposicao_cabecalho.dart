import 'package:flutter/material.dart';

import '../../data/models/proposicao_model.dart';
import '../../domain/formatos.dart';
import 'abrir_link.dart';
import 'chips_legislativo.dart';

/// Cabecalho do detalhe: identificacao, ementa, chips, dados e links.
class ProposicaoCabecalho extends StatelessWidget {
  const ProposicaoCabecalho({
    super.key,
    required this.proposicao,
    required this.podeSincronizar,
    required this.sincronizando,
    required this.reimportando,
    required this.onSincronizar,
    required this.onReimportar,
  });

  final Proposicao proposicao;
  final bool podeSincronizar;
  final bool sincronizando;
  final bool reimportando;
  final VoidCallback onSincronizar;
  final VoidCallback onReimportar;

  @override
  Widget build(BuildContext context) {
    final p = proposicao;
    final cs = Theme.of(context).colorScheme;
    final ocupado = sincronizando || reimportando;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.identificacao,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(p.ementa.isEmpty ? 'Sem ementa.' : p.ementa),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChipSituacao(p.situacaoGrupo),
                ChipRelacao(p.relacao),
                ChipOrigem(p.origem),
                if (p.pendenteVinculo) const ChipPendenteVinculo(),
                if (p.arquivadaLocalmente)
                  Text(
                    'arquivada localmente',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _Dado(
              'Situação na Casa',
              '${p.situacao ?? '—'}${p.situacaoEm != null ? ' · ${dataLegivel(p.situacaoEm)}' : ''}',
            ),
            _Dado('Órgão atual', p.orgaoAtual ?? '—'),
            _Dado('Autoria', p.autoria ?? '—'),
            _Dado('Apresentada em', dataLegivel(p.dataApresentacao)),
            if (p.regime != null) _Dado('Regime', p.regime!),
            _Dado(
              'Última tramitação',
              p.ultimaTramitacaoEm == null
                  ? '—'
                  : tempoRelativo(p.ultimaTramitacaoEm),
            ),
            _Dado(
              'Sincronizada',
              p.syncEm == null ? 'nunca' : tempoRelativo(p.syncEm),
            ),
            if (p.idExterno != null) _Dado('ID na fonte', p.idExterno!),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (p.urlExterna != null)
                  OutlinedButton.icon(
                    onPressed: () => abrirLink(context, p.urlExterna),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Portal da Casa'),
                  ),
                if (p.urlInteiroTeor != null)
                  OutlinedButton.icon(
                    onPressed: () => abrirLink(context, p.urlInteiroTeor),
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Inteiro teor'),
                  ),
                if (podeSincronizar && p.sincronizavel)
                  OutlinedButton.icon(
                    onPressed: ocupado ? null : onSincronizar,
                    icon: sincronizando
                        ? const _Roda()
                        : const Icon(Icons.sync_rounded, size: 16),
                    label: Text(
                      sincronizando ? 'Sincronizando…' : 'Sincronizar esta',
                    ),
                  ),
                if (podeSincronizar && p.origem == 'link')
                  OutlinedButton.icon(
                    onPressed: ocupado ? null : onReimportar,
                    icon: reimportando
                        ? const _Roda()
                        : const Icon(Icons.link_rounded, size: 16),
                    label: Text(
                      reimportando ? 'Reimportando…' : 'Reimportar pelo link',
                    ),
                  ),
              ],
            ),
            if (ocupado)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Isso pode levar até 2 minutos. Pode sair da tela: o servidor continua.',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Roda extends StatelessWidget {
  const _Roda();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 14,
    height: 14,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

class _Dado extends StatelessWidget {
  const _Dado(this.rotulo, this.valor);
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              rotulo,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(valor, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
