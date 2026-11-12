import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/demanda_model.dart';
import '../../../domain/opcoes_logica.dart';
import '../../providers/cadastro_opcoes_provider.dart';
import '../../providers/demanda_providers.dart';
import 'campo_seletor.dart';
import 'folha_editar_opcao.dart';
import 'modal_cadastro_orgao.dart';
import 'seletor_busca_sheet.dart';

OpcaoBusca<DemandaOrgao> _opcao(DemandaOrgao o) => OpcaoBusca(
  valor: o,
  chave: '${o.id ?? o.nome}',
  titulo: o.nome,
  secundario: o.sigla,
);

/// Seletor de órgão: busca ranqueada com realce, recentes, cadastro completo e
/// (para quem pode editar cadastros) lápis para renomear/desativar. Sem busca,
/// lista TODOS os órgãos.
class SeletorOrgao extends ConsumerWidget {
  const SeletorOrgao({
    super.key,
    required this.orgaos,
    required this.selecionado,
    required this.aoAlterar,
    this.rotulo = 'Órgão',
    this.badge,
    this.permitirNenhum = true,
  });

  final List<DemandaOrgao> orgaos;
  final DemandaOrgao? selecionado;
  final ValueChanged<DemandaOrgao?> aoAlterar;
  final String rotulo;
  final Widget? badge;
  final bool permitirNenhum;

  ConfigEdicaoOpcao _config(WidgetRef ref, DemandaOrgao o) {
    final acoes = ref.read(cadastroOpcoesProvider);
    return ConfigEdicaoOpcao(
      titulo: 'Editar órgão',
      descricao:
          'O nome corrigido vale para o cadastro de Órgãos/Parceiros e '
          'aparece nas demandas que já usam este órgão.',
      rotuloNome: 'Nome do órgão',
      nomeAtual: o.nome,
      maxNome: 191,
      comSigla: true,
      siglaAtual: o.sigla,
      rotuloDesativar: 'Desativar este órgão',
      avisoDesativar:
          'Ele deixa de aparecer como opção em novas demandas e '
          'encaminhamentos. As demandas que já usam continuam como estão.',
      aoSalvar: (nome, sigla) => acoes.editarOrgao(o, nome, sigla),
      aoDesativar: () => acoes.desativarOrgao(o),
      aoReativar: acoes.reativarOrgao,
    );
  }

  DemandaOrgao _usado(DemandaOrgao? lista, String nome, String? id) =>
      lista ?? DemandaOrgao(id: int.tryParse(id ?? ''), nome: nome);

  Future<ResultadoEdicao<DemandaOrgao>?> _editar(
    BuildContext context,
    WidgetRef ref,
    DemandaOrgao o,
  ) async {
    final d = await abrirFolhaEditarOpcao(context, _config(ref, o));
    if (d == null || !context.mounted) return null;
    final msg = ScaffoldMessenger.of(context);
    switch (d.acao) {
      case AcaoEdicao.salvou:
        final r = d.editada!;
        final novo = DemandaOrgao(
          id: o.id,
          nome: r.nome,
          sigla: r.sigla,
          tipo: o.tipo,
        );
        if (selecionado?.id == o.id) aoAlterar(novo);
        msg.showSnackBar(
          SnackBar(
            content: Text(
              mensagemRenomeado('Órgão atualizado', r.demandasAtualizadas),
            ),
          ),
        );
        return EdicaoAlterada(_opcao(novo));
      case AcaoEdicao.desativou:
        msg.showSnackBar(
          SnackBar(
            content: Text(
              '"${o.nome}" desativado: não aparece mais como opção',
            ),
          ),
        );
        return const EdicaoDesativada();
      case AcaoEdicao.usarExistente:
        final ex = d.existente!;
        final da = orgaos.where((x) => '${x.id}' == ex.id).firstOrNull;
        return EdicaoUsarExistente(_opcao(_usado(da, ex.nome, ex.id)));
    }
  }

  Future<void> _editarDoCampo(BuildContext context, WidgetRef ref) async {
    final r = await _editar(context, ref, selecionado!);
    if (r is EdicaoUsarExistente<DemandaOrgao>) aoAlterar(r.opcao.valor);
  }

  Future<void> _abrir(BuildContext context, WidgetRef ref) async {
    final podeEditar = ref.read(podeEditarCadastrosProvider);
    final r = await abrirSeletorBusca<DemandaOrgao>(
      context,
      titulo: rotulo,
      tipoRecentes: 'orgao',
      hint: 'Buscar por nome ou sigla',
      opcoes: [
        for (final o in orgaos)
          if (o.id != null) _opcao(o),
      ],
      chaveSelecionada: selecionado == null
          ? null
          : '${selecionado!.id ?? selecionado!.nome}',
      rotuloNenhum: permitirNenhum ? 'Nenhum' : null,
      rotuloTodos: 'Todos os órgãos',
      novas: ref.read(cadastradasAgoraProvider('orgao')),
      aoCadastrar: (texto) async {
        final criado = await abrirCadastroOrgao(context, nomeInicial: texto);
        return criado == null ? null : _opcao(criado);
      },
      aoEditar: podeEditar ? (o) => _editar(context, ref, o.valor) : null,
    );
    if (r != null) aoAlterar(r.valor);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editavel =
        selecionado?.id != null && ref.watch(podeEditarCadastrosProvider);
    return CampoSeletor(
      rotulo: rotulo,
      placeholder: 'Toque para buscar o órgão',
      valor: selecionado?.nome,
      badge: badge,
      icone: Icons.account_balance_outlined,
      aoTocar: () => _abrir(context, ref),
      aoLimpar: permitirNenhum ? () => aoAlterar(null) : null,
      aoEditar: editavel ? () => _editarDoCampo(context, ref) : null,
    );
  }
}
