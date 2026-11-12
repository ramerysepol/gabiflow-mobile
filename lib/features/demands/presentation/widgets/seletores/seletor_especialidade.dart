import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/opcoes_logica.dart';
import '../../providers/cadastro_opcoes_provider.dart';
import '../../providers/demanda_providers.dart';
import 'campo_seletor.dart';
import 'erro_texto.dart';
import 'folha_editar_opcao.dart';
import 'seletor_busca_sheet.dart';

OpcaoBusca<String> _opcao(String nome) =>
    OpcaoBusca(valor: nome, chave: nome, titulo: nome);

/// Seletor de especialidade médica com cadastro no catálogo do gabinete.
/// Sem busca mostra TODAS (as cadastradas agora ficam no topo); quem pode
/// editar cadastros vê o lápis para renomear/desativar.
class SeletorEspecialidade extends ConsumerWidget {
  const SeletorEspecialidade({
    super.key,
    required this.especialidades,
    required this.valor,
    required this.aoAlterar,
    this.badge,
  });

  final List<String> especialidades;
  final String? valor;
  final ValueChanged<String?> aoAlterar;
  final Widget? badge;

  /// Lápis só com permissão E com o catálogo (servidor novo).
  bool _podeEditar(WidgetRef ref) =>
      ref.watch(podeEditarCadastrosProvider) &&
      edicaoEspecialidadeDisponivel(
        ref.watch(demandaOpcoesProvider).valueOrNull,
      );

  Future<OpcaoBusca<String>?> _cadastrar(
    BuildContext context,
    WidgetRef ref,
    String texto,
  ) async {
    try {
      final r = await ref
          .read(cadastroOpcoesProvider)
          .cadastrarEspecialidade(texto);
      return _opcao(r.nome);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(erroTexto(e))));
      }
      return null;
    }
  }

  ConfigEdicaoOpcao _config(WidgetRef ref, String nome) {
    final acoes = ref.read(cadastroOpcoesProvider);
    return ConfigEdicaoOpcao(
      titulo: 'Editar especialidade',
      descricao:
          'O nome corrigido passa a aparecer nas demandas que já usam esta '
          'especialidade e no Ação Social (catálogo compartilhado).',
      rotuloNome: 'Nome da especialidade',
      nomeAtual: nome,
      maxNome: 120,
      rotuloDesativar: 'Desativar esta especialidade',
      avisoDesativar:
          'Ela deixa de aparecer como opção em novas demandas e no Ação '
          'Social. As demandas que já usam continuam como estão.',
      aoSalvar: (novo, _) => acoes.renomearEspecialidade(nome, novo),
      aoDesativar: () => acoes.desativarEspecialidade(nome),
      aoReativar: acoes.reativarEspecialidade,
    );
  }

  /// Edita [nome] (da lista ou do campo) e atualiza o campo se for o valor.
  Future<ResultadoEdicao<String>?> _editar(
    BuildContext context,
    WidgetRef ref,
    String nome,
  ) async {
    final d = await abrirFolhaEditarOpcao(context, _config(ref, nome));
    if (d == null || !context.mounted) return null;
    final msg = ScaffoldMessenger.of(context);
    switch (d.acao) {
      case AcaoEdicao.salvou:
        final r = d.editada!;
        if (valor == nome) aoAlterar(r.nome);
        msg.showSnackBar(
          SnackBar(
            content: Text(
              mensagemRenomeado(
                'Especialidade renomeada',
                r.demandasAtualizadas,
              ),
            ),
          ),
        );
        return EdicaoAlterada(_opcao(r.nome));
      case AcaoEdicao.desativou:
        msg.showSnackBar(
          SnackBar(
            content: Text('"$nome" desativada: não aparece mais como opção'),
          ),
        );
        return const EdicaoDesativada();
      case AcaoEdicao.usarExistente:
        final ex = d.existente!;
        return EdicaoUsarExistente(_opcao(ex.nome));
    }
  }

  Future<void> _editarDoCampo(BuildContext context, WidgetRef ref) async {
    final r = await _editar(context, ref, valor!);
    if (r is EdicaoUsarExistente<String>) aoAlterar(r.opcao.valor);
  }

  Future<void> _abrir(BuildContext context, WidgetRef ref) async {
    final lista = [
      ...especialidades,
      if (valor != null && valor!.isNotEmpty && !especialidades.contains(valor))
        valor!,
    ];
    final podeEditar = _podeEditar(ref);
    final r = await abrirSeletorBusca<String>(
      context,
      titulo: 'Especialidade',
      tipoRecentes: 'especialidade',
      hint: 'Buscar especialidade',
      opcoes: lista.map(_opcao).toList(),
      chaveSelecionada: valor,
      rotuloNenhum: 'Nenhuma',
      rotuloTodos: 'Todas',
      novas: ref.read(cadastradasAgoraProvider('especialidade')),
      aoCadastrar: (texto) => _cadastrar(context, ref, texto),
      aoEditar: podeEditar ? (o) => _editar(context, ref, o.valor) : null,
    );
    if (r != null) aoAlterar(r.valor);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tem = valor != null && valor!.isNotEmpty;
    return CampoSeletor(
      rotulo: 'Especialidade',
      placeholder: 'Toque para buscar a especialidade',
      valor: valor,
      badge: badge,
      aoTocar: () => _abrir(context, ref),
      aoLimpar: () => aoAlterar(null),
      aoEditar: tem && _podeEditar(ref)
          ? () => _editarDoCampo(context, ref)
          : null,
    );
  }
}
