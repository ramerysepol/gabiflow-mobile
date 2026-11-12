import 'package:flutter/material.dart';

import '../../domain/departamento_logica.dart';
import '../../domain/formatacao_gestao.dart';

Color corHex(String hex, Color padrao) {
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? padrao : Color(v);
}

enum AcaoDepartamento { editar, membros, desativar, reativar }

class DepartamentoCard extends StatelessWidget {
  const DepartamentoCard({super.key, required this.dep, required this.onAcao});
  final Departamento dep;
  final ValueChanged<AcaoDepartamento> onAcao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cor = corHex(dep.cor, cs.primary);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: dep.ativo ? 1 : 0.6,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 6, backgroundColor: cor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      dep.nome,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<AcaoDepartamento>(
                    onSelected: onAcao,
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: AcaoDepartamento.editar,
                        child: Text('Editar'),
                      ),
                      if (dep.ativo)
                        const PopupMenuItem(
                          value: AcaoDepartamento.membros,
                          child: Text('Gerenciar agentes'),
                        ),
                      if (dep.ativo)
                        const PopupMenuItem(
                          value: AcaoDepartamento.desativar,
                          child: Text('Desativar'),
                        )
                      else
                        const PopupMenuItem(
                          value: AcaoDepartamento.reativar,
                          child: Text('Reativar'),
                        ),
                    ],
                  ),
                ],
              ),
              if (dep.descricao.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    dep.descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (!dep.ativo) const _Selo('Desativado'),
                  if (dep.padrao) const _Selo('Padrão'),
                  if (dep.ia) const _Selo('IA'),
                  if (dep.autoAtribuir) const _Selo('Auto-atribuição'),
                  if (!dep.noMenuBot) const _Selo('Fora do menu do bot'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${inteiroPtBr(dep.totalAgentes)} agentes · '
                '${inteiroPtBr(dep.conversasAtivas)} ativas · '
                '${inteiroPtBr(dep.conversasAguardando)} aguardando',
                style: tt.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                '${dep.resumoHorario} · SLA ${minutosLegivel(dep.slaPrimeiraResposta)}'
                ' / ${minutosLegivel(dep.slaResolucao)}',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  const _Selo(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Chip(
    label: Text(texto, style: const TextStyle(fontSize: 11)),
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}
