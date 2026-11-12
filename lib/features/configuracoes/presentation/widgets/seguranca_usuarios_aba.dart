import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config_http.dart';
import '../providers/config_providers.dart';
import '../../domain/permissoes_tipos.dart';
import '../pages/usuario_permissoes_page.dart';
import 'comuns.dart';

/// Aba "Usuários": busca e abre o editor de permissões personalizadas.
class SegurancaUsuariosAba extends ConsumerStatefulWidget {
  const SegurancaUsuariosAba({super.key});

  @override
  ConsumerState<SegurancaUsuariosAba> createState() => _State();
}

class _State extends ConsumerState<SegurancaUsuariosAba> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(usuariosPermissoesProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EstadoErro(
        mensagem: e is ConfigErro ? e.mensagem : 'Erro ao carregar usuários.',
        aoTentar: () => ref.invalidate(usuariosPermissoesProvider),
      ),
      data: (todos) {
        final q = _busca.trim().toLowerCase();
        final lista = q.isEmpty
            ? todos
            : todos
                  .where(
                    (u) =>
                        u.nome.toLowerCase().contains(q) ||
                        u.email.toLowerCase().contains(q),
                  )
                  .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Buscar por nome ou e-mail',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _busca = v),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(usuariosPermissoesProvider);
                  await ref.read(usuariosPermissoesProvider.future);
                },
                child: lista.isEmpty
                    ? ListView(
                        children: const [
                          Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(
                              child: Text('Nenhum usuário encontrado.'),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final u = lista[i];
                          final n = u.personalizadas.length;
                          return ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                u.nome.isEmpty ? '?' : u.nome[0].toUpperCase(),
                              ),
                            ),
                            title: Text(u.nome),
                            subtitle: Text(
                              '${rotuloDoPapel(u.papel)} · '
                              '${n == 0 ? 'permissões do papel' : '$n personalizadas'}\n${u.email}',
                            ),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () async {
                              final salvou = await Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          UsuarioPermissoesPage(usuario: u),
                                    ),
                                  );
                              if (salvou == true) {
                                ref.invalidate(usuariosPermissoesProvider);
                              }
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}
