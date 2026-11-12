import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../demands/presentation/widgets/seletores/modal_cadastro_usuario.dart';
import '../../domain/permissoes_equipe.dart';
import '../../domain/usuario_modelo.dart';
import '../providers/equipe_providers.dart';
import '../widgets/equipe_comuns.dart';
import '../widgets/usuario_sheet.dart';

/// Usuarios do sistema: lista com busca e filtro por papel, criar, editar e
/// excluir (paridade com /dashboard/users).
class UsuariosPage extends ConsumerStatefulWidget {
  const UsuariosPage({super.key});

  @override
  ConsumerState<UsuariosPage> createState() => _State();
}

class _State extends ConsumerState<UsuariosPage> {
  final _busca = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  Future<void> _novo() async {
    final criado = await abrirCadastroUsuario(context);
    if (criado == null || !mounted) return;
    ref.invalidate(usuariosListaProvider);
    avisar(context, 'Usuário "${criado.nome}" criado');
  }

  Future<void> _abrir(UsuarioEquipe u) async {
    final mudou = await abrirUsuarioSheet(context, u);
    if (mudou == true) ref.invalidate(usuariosListaProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesEquipe.usuariosListar))) {
      return const SemPermissao(titulo: 'Usuários');
    }
    final lista = ref.watch(usuariosListaProvider);
    final papel = ref.watch(usuariosPapelProvider);
    final busca = ref.watch(usuariosBuscaProvider);
    final podeCriar = ref.watch(
      temPermissaoProvider(PermissoesEquipe.usuariosCriar),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Usuários')),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: _novo,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Novo usuário'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _busca,
              decoration: InputDecoration(
                hintText: 'Buscar por nome ou e-mail',
                prefixIcon: const Icon(Icons.search_rounded),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: busca.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _busca.clear();
                          ref.read(usuariosBuscaProvider.notifier).state = '';
                        },
                      ),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 250), () {
                  ref.read(usuariosBuscaProvider.notifier).state = v;
                });
              },
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final p in <String?>[null, ...papeisFiltro])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(p == null ? 'Todos' : rotuloPapel(p)),
                      selected: papel == p,
                      onSelected: (_) =>
                          ref.read(usuariosPapelProvider.notifier).state = p,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(usuariosListaProvider.future),
              child: lista.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EstadoErro(
                  erro: e,
                  onTentar: () => ref.invalidate(usuariosListaProvider),
                ),
                data: (todos) {
                  final itens = filtrarUsuarios(
                    todos,
                    papel: papel,
                    busca: busca,
                  );
                  if (itens.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        EstadoVazio(
                          icone: Icons.group_off_outlined,
                          texto: 'Nenhum usuário encontrado.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: itens.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) => _ItemUsuario(
                      usuario: itens[i],
                      eu: ref.watch(authProvider).user?.id,
                      onTap: () => _abrir(itens[i]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemUsuario extends StatelessWidget {
  const _ItemUsuario({required this.usuario, required this.onTap, this.eu});
  final UsuarioEquipe usuario;
  final int? eu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final inicial = usuario.nome.isEmpty ? '?' : usuario.nome[0].toUpperCase();
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(child: Text(inicial)),
      title: Text(
        usuario.id == eu ? '${usuario.nome} (você)' : usuario.nome,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        usuario.email,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Pilula(rotuloPapel(usuario.papel)),
          if (usuario.inativo) ...[
            const SizedBox(height: 4),
            Pilula(
              'Inativo',
              cor: cs.onErrorContainer,
              fundo: cs.errorContainer,
            ),
          ],
        ],
      ),
    );
  }
}
