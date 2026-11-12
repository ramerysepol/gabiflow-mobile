import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../data/models/demanda_model.dart';
import '../../providers/demanda_providers.dart';
import 'campo_seletor.dart';
import 'modal_cadastro_usuario.dart';
import 'seletor_busca_sheet.dart';

OpcaoBusca<DemandaPessoa> _opcao(DemandaPessoa p) =>
    OpcaoBusca(valor: p, chave: '${p.id}', titulo: p.nome, secundario: p.email);

/// Seletor de responsável: busca por nome e e-mail, "Eu mesmo" no topo.
/// Com a permissão `users:create`, digitar um nome novo oferece o cadastro.
class SeletorResponsavel extends ConsumerWidget {
  const SeletorResponsavel({
    super.key,
    required this.responsaveis,
    required this.selecionado,
    required this.aoAlterar,
    this.rotulo = 'Responsável',
    this.rotuloNenhum = 'Definir depois',
  });

  final List<DemandaPessoa> responsaveis;
  final DemandaPessoa? selecionado;
  final ValueChanged<DemandaPessoa?> aoAlterar;
  final String rotulo;
  final String rotuloNenhum;

  Future<void> _abrir(BuildContext context, WidgetRef ref) async {
    final eu = ref.read(authProvider).user;
    final podeCadastrar = ref.read(
      temPermissaoProvider(Permissoes.usuariosCriar),
    );
    final lista = [...responsaveis];
    if (selecionado != null && !lista.any((p) => p.id == selecionado!.id)) {
      lista.add(selecionado!);
    }
    final euPessoa = eu == null
        ? null
        : lista.where((p) => p.id == eu.id).firstOrNull ??
              DemandaPessoa(id: eu.id, nome: eu.name, email: eu.email);
    final r = await abrirSeletorBusca<DemandaPessoa>(
      context,
      titulo: rotulo,
      tipoRecentes: 'responsavel',
      hint: 'Buscar por nome ou e-mail',
      opcoes: lista.map(_opcao).toList(),
      chaveSelecionada: selecionado == null ? null : '${selecionado!.id}',
      rotuloNenhum: rotuloNenhum,
      rotuloTodos: 'Todos os usuários',
      novas: ref.read(cadastradasAgoraProvider('responsavel')),
      destaques: [
        if (euPessoa != null)
          OpcaoBusca(
            valor: euPessoa,
            chave: '${euPessoa.id}',
            titulo: 'Eu mesmo',
            secundario: euPessoa.nome,
          ),
      ],
      aoCadastrar: podeCadastrar
          ? (texto) async {
              final criado = await abrirCadastroUsuario(
                context,
                nomeInicial: texto,
              );
              return criado == null ? null : _opcao(criado);
            }
          : null,
      rodape: podeCadastrar
          ? 'Não encontrou? Digite o nome para cadastrar um usuário.'
          : null,
    );
    if (r != null) aoAlterar(r.valor);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CampoSeletor(
      rotulo: rotulo,
      placeholder: rotuloNenhum,
      valor: selecionado?.nome,
      icone: Icons.person_search_outlined,
      aoTocar: () => _abrir(context, ref),
      aoLimpar: () => aoAlterar(null),
    );
  }
}
