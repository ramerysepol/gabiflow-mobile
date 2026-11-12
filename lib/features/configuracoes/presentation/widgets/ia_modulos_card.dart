import 'package:flutter/material.dart';

import '../../domain/ia_modelos.dart';

/// Um cartão por módulo de IA, com os modelos agrupados por provedor.
/// Provedores sem chave utilizável ficam desabilitados (política do
/// administrador), como na web. Módulos só-Claude mostram só a Anthropic.
class IaModulosLista extends StatelessWidget {
  const IaModulosLista({
    super.key,
    required this.config,
    required this.salvando,
    required this.podeEditar,
    required this.aoEscolher,
  });

  final ConfigIa config;
  final String? salvando;
  final bool podeEditar;
  final void Function(String modulo, String modelo) aoEscolher;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final m in config.modulos)
          Card(
            elevation: 0,
            color: cs.surfaceContainerLow,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.rotulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.provedores.length == 1
                        ? '${m.descricao} · usa recursos exclusivos do Claude (apenas Anthropic)'
                        : m.descricao,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  for (final p in m.provedores) ..._provedor(context, m, p),
                ],
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _provedor(BuildContext context, ModuloIa m, String provider) {
    final cs = Theme.of(context).colorScheme;
    final utilizavel = config.chaves.provedorUtilizavel(provider);
    final atual = config.escolhas[m.id];
    final padrao = config.padroes[m.id];
    return [
      const SizedBox(height: 10),
      Text(
        (config.nomesProvedor[provider] ?? provider).toUpperCase() +
            (utilizavel ? '' : '  ·  sem chave utilizável'),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: utilizavel ? cs.onSurfaceVariant : Colors.amber.shade800,
        ),
      ),
      RadioGroup<String>(
        groupValue: atual,
        onChanged: (v) {
          if (v != null) aoEscolher(m.id, v);
        },
        child: Column(
          children: [
            for (final mod in config.modelosDe(provider))
              RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: mod.id,
                enabled: podeEditar && utilizavel && salvando == null,
                title: Text(mod.rotulo),
                subtitle: Text(
                  mod.id == padrao
                      ? '${mod.descricao}\nPadrão do sistema'
                      : mod.descricao,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    ];
  }
}
