import 'package:flutter/material.dart';

import '../../domain/permissoes_logica.dart';
import '../../domain/permissoes_tipos.dart';

/// Lista de permissões agrupadas por módulo (mesmos grupos e rótulos da web),
/// com marcar/desmarcar o grupo todo. [bloqueado] desabilita tudo (somente leitura).
class GruposChecklist extends StatelessWidget {
  const GruposChecklist({
    super.key,
    required this.grupos,
    required this.ativas,
    required this.aoAlterar,
    required this.aoAlterarGrupo,
    this.bloqueado = false,
  });

  final List<GrupoPermissoes> grupos;
  final Set<String> ativas;
  final void Function(String id, bool ligar) aoAlterar;
  final void Function(GrupoPermissoes grupo, bool ligar) aoAlterarGrupo;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final resumos = resumirGrupos(grupos, ativas);
    return Column(
      children: [
        for (final r in resumos)
          Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            color: cs.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
            ),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: PageStorageKey('grupo-${r.grupo.nome}'),
                title: Text(
                  r.grupo.nome,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${r.ativas} de ${r.total} ativas'),
                leading: Checkbox(
                  tristate: true,
                  value: switch (r.estado) {
                    EstadoGrupo.todas => true,
                    EstadoGrupo.nenhuma => false,
                    EstadoGrupo.algumas => null,
                  },
                  onChanged: bloqueado
                      ? null
                      : (_) => aoAlterarGrupo(
                          r.grupo,
                          r.estado != EstadoGrupo.todas,
                        ),
                ),
                children: [
                  for (final i in r.grupo.itens)
                    CheckboxListTile(
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(i.rotulo),
                      value: ativas.contains(i.id),
                      onChanged: bloqueado
                          ? null
                          : (v) => aoAlterar(i.id, v ?? false),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
