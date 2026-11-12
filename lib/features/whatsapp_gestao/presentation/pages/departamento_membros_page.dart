import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/departamento_logica.dart';
import '../providers/departamentos_providers.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/gestao_comuns.dart';

/// Agentes de um departamento: adicionar, remover, marcar supervisor e
/// alternar Disponível/Indisponível (a disponibilidade é reenviada ao salvar).
/// Salva com PATCH {members: [...]} como a web (substitui a lista inteira).
class DepartamentoMembrosPage extends ConsumerStatefulWidget {
  const DepartamentoMembrosPage({super.key, required this.dep});
  final Departamento dep;

  @override
  ConsumerState<DepartamentoMembrosPage> createState() => _State();
}

class _State extends ConsumerState<DepartamentoMembrosPage> {
  late List<MembroDepartamento> _membros = List.of(widget.dep.membros);
  String _busca = '';
  bool _salvando = false;

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    final ok = await executarComAviso(
      context,
      () => ref
          .read(departamentosDataSourceProvider)
          .salvarMembros(widget.dep.id, _membros),
      sucesso: 'Agentes atualizados',
    );
    if (!mounted) return;
    setState(() => _salvando = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final usuarios = ref.watch(usuariosDepartamentoProvider);
    final ids = _membros.map((m) => m.userId).toSet();
    return Scaffold(
      appBar: AppBar(title: Text('Agentes · ${widget.dep.nome}')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton(
            onPressed: _salvando ? null : _salvar,
            child: Text(_salvando ? 'Salvando...' : 'Salvar agentes'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          Text(
            'No departamento (${_membros.length})',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (_membros.isEmpty)
            const SemDados('Nenhum agente neste departamento.'),
          for (final m in _membros)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.nome),
              subtitle: Text(
                [
                  if (m.email != null && m.email!.isNotEmpty) m.email!,
                  if (!m.disponivel) 'Indisponível (não recebe conversas)',
                ].join(' · '),
              ),
              leading: IconButton(
                tooltip: m.supervisor
                    ? 'Remover supervisor'
                    : 'Tornar supervisor',
                icon: Icon(
                  m.supervisor ? Icons.star_rounded : Icons.star_border_rounded,
                  color: m.supervisor ? Colors.amber : null,
                ),
                onPressed: () => setState(
                  () => _membros = [
                    for (final x in _membros)
                      x.userId == m.userId ? x.comSupervisor(!x.supervisor) : x,
                  ],
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => setState(
                      () => _membros = [
                        for (final x in _membros)
                          x.userId == m.userId
                              ? x.comDisponivel(!x.disponivel)
                              : x,
                      ],
                    ),
                    child: Text(m.disponivel ? 'Disponível' : 'Indisponível'),
                  ),
                  IconButton(
                    tooltip: 'Remover',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => setState(
                      () => _membros = _membros
                          .where((x) => x.userId != m.userId)
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 32),
          Text(
            'Adicionar usuário',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar por nome ou e-mail',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _busca = v.toLowerCase()),
          ),
          usuarios.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => SizedBox(
              height: 160,
              child: ErroCarregar(
                erro: e,
                onTentar: () => ref.invalidate(usuariosDepartamentoProvider),
              ),
            ),
            data: (lista) {
              final disp = lista
                  .where(
                    (u) =>
                        !ids.contains(u.userId) &&
                        ('${u.nome} ${u.email}').toLowerCase().contains(_busca),
                  )
                  .toList();
              if (disp.isEmpty)
                return const SemDados('Nenhum usuário disponível.');
              return Column(
                children: [
                  for (final u in disp)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(u.nome),
                      subtitle: Text(u.email ?? ''),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () => setState(() => _membros = [..._membros, u]),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
