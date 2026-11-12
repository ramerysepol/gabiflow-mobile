import 'package:flutter/material.dart';

import '../../domain/json_ler.dart';
import '../../domain/tipo_proposicao.dart';
import 'comuns.dart';

/// Resultado do Motor de Constitucionalidade (mesmos campos do AnalisePanel
/// da web): selo, mensagem do assessor, 4 verificacoes e referencias.
class AnaliseMotorCard extends StatelessWidget {
  const AnaliseMotorCard({super.key, required this.analise});
  final Map<String, dynamic> analise;

  static ({String rotulo, TomVisual tom}) _selo(String? s) {
    switch (s) {
      case 'verde':
        return (rotulo: 'Juridicamente compatível', tom: TomVisual.sucesso);
      case 'amarelo':
        return (rotulo: 'Ressalvas jurídicas', tom: TomVisual.aviso);
      default:
        return (rotulo: 'Vício jurídico', tom: TomVisual.perigo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selo = _selo(texto(analise['selo']));
    final convertido = booleano(analise['convertido']) ?? false;
    final despesa = mapa(analise['despesa']);
    final quorum = mapa(analise['quorum']);
    final refs = listaTextos(analise['referencias']);
    return CartaoSecao(
      titulo: 'Análise de constitucionalidade',
      icone: Icons.balance_outlined,
      tom: selo.tom,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PilulaTom(selo.rotulo, selo.tom),
          const SizedBox(height: 8),
          if (texto(analise['mensagem_assessor']) != null)
            Text(texto(analise['mensagem_assessor'])!),
          if (convertido) ...[
            const SizedBox(height: 8),
            _Item(
              ok: false,
              rotulo:
                  'Instrumento convertido → ${texto(analise['tipo_recomendado']) ?? ''}',
              texto: texto(analise['motivo_conversao']),
            ),
          ],
          const SizedBox(height: 8),
          _verificacao('Competência legislativa', mapa(analise['competencia'])),
          _verificacao('Iniciativa legislativa', mapa(analise['iniciativa'])),
          if (despesa != null)
            _verificacao(
              (booleano(despesa['requer_fonte']) ?? false)
                  ? 'Despesa (fonte pendente)'
                  : 'Impacto orçamentário',
              despesa,
            ),
          if (quorum != null)
            _Item(
              ok: booleano(quorum['ok']) ?? false,
              rotulo: 'Quórum: ${texto(quorum['descricao']) ?? ''}',
              texto: null,
              baseLegal: texto(quorum['base_legal']),
            ),
          if (texto(analise['justificativa_selo']) != null) ...[
            const SizedBox(height: 4),
            Text(
              texto(analise['justificativa_selo'])!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (refs.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Referências normativas',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [for (final r in refs) PilulaTom(r, TomVisual.neutro)],
            ),
          ],
        ],
      ),
    );
  }

  Widget _verificacao(String rotulo, Map<String, dynamic>? m) {
    if (m == null) return const SizedBox.shrink();
    return _Item(
      ok: booleano(m['ok']) ?? false,
      rotulo: rotulo,
      texto: texto(m['justificativa']),
      baseLegal: texto(m['base_legal']),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.ok,
    required this.rotulo,
    this.texto,
    this.baseLegal,
  });
  final bool ok;
  final String rotulo;
  final String? texto;
  final String? baseLegal;

  @override
  Widget build(BuildContext context) {
    final c = coresDoTom(context, ok ? TomVisual.sucesso : TomVisual.perigo);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle_outline : Icons.cancel_outlined,
            size: 18,
            color: c.fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (texto != null) Text(texto!),
                if (baseLegal != null)
                  Text(
                    baseLegal!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
