import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../data/datasources/municipe_ferramentas_datasource.dart';
import '../../../domain/filtro_avancado.dart';
import '../../providers/constituent_provider.dart';
import '../../providers/ferramentas_provider.dart';

/// Filtros salvos do usuário: aplicar, atualizar, renomear e excluir.
class FiltrosSalvosSecao extends ConsumerStatefulWidget {
  const FiltrosSalvosSecao({
    super.key,
    required this.condicoes,
    required this.onCarregar,
  });

  /// Condições em edição no construtor (o que "Salvar" grava).
  final List<FiltroAvancado> condicoes;
  final ValueChanged<List<FiltroAvancado>> onCarregar;

  @override
  ConsumerState<FiltrosSalvosSecao> createState() => _FiltrosSalvosState();
}

class _FiltrosSalvosState extends ConsumerState<FiltrosSalvosSecao> {
  bool _ocupado = false;

  void _aviso(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<String?> _pedirNome(String inicial) {
    final c = TextEditingController(text: inicial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nome do filtro'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(hintText: 'Ex.: Líderes de Lauro'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  Future<void> _executar(Future<void> Function() acao, String ok) async {
    setState(() => _ocupado = true);
    try {
      await acao();
      ref.invalidate(filtrosSalvosProvider);
      if (mounted) _aviso(ok);
    } catch (e) {
      if (mounted) _aviso(mensagemAmigavelMunicipe(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _salvarNovo() async {
    if (!widget.condicoes.any((f) => f.valido)) {
      _aviso('Monte ao menos uma condição para salvar.');
      return;
    }
    final nome = await _pedirNome('');
    if (nome == null || nome.isEmpty) return;
    await _executar(
      () => ref
          .read(municipeFerramentasProvider)
          .salvarFiltro(nome: nome, filtros: widget.condicoes),
      'Filtro salvo.',
    );
  }

  Future<void> _renomear(FiltroSalvo f) async {
    final nome = await _pedirNome(f.nome);
    if (nome == null || nome.isEmpty || nome == f.nome) return;
    await _executar(
      () => ref
          .read(municipeFerramentasProvider)
          .salvarFiltro(
            nome: nome,
            filtros: f.filtros,
            id: f.id,
            descricao: f.descricao,
          ),
      'Filtro renomeado.',
    );
  }

  Future<void> _atualizar(FiltroSalvo f) async {
    if (!widget.condicoes.any((x) => x.valido)) {
      _aviso('Monte ao menos uma condição para atualizar.');
      return;
    }
    await _executar(
      () => ref
          .read(municipeFerramentasProvider)
          .salvarFiltro(
            nome: f.nome,
            filtros: widget.condicoes,
            id: f.id,
            descricao: f.descricao,
          ),
      'Filtro atualizado com as condições atuais.',
    );
  }

  Future<void> _excluir(FiltroSalvo f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir filtro?'),
        content: Text('"${f.nome}" será removido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _executar(
      () => ref.read(municipeFerramentasProvider).excluirFiltro(f.id),
      'Filtro excluído.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final salvos = ref.watch(filtrosSalvosProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Filtros salvos',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _ocupado ? null : _salvarNovo,
              icon: const Icon(Icons.bookmark_add_outlined, size: 18),
              label: const Text('Salvar atual'),
            ),
          ],
        ),
        salvos.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.sm),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text(
            mensagemAmigavelMunicipe(e),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          data: (lista) => lista.isEmpty
              ? Text(
                  'Nenhum filtro salvo ainda.',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              : Column(
                  children: [
                    for (final f in lista)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(f.nome),
                        subtitle: Text('${f.filtros.length} condição(ões)'),
                        onTap: () => widget.onCarregar(f.filtros),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) => switch (v) {
                            'renomear' => _renomear(f),
                            'atualizar' => _atualizar(f),
                            _ => _excluir(f),
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'renomear',
                              child: Text('Renomear'),
                            ),
                            PopupMenuItem(
                              value: 'atualizar',
                              child: Text('Atualizar com as condições atuais'),
                            ),
                            PopupMenuItem(
                              value: 'excluir',
                              child: Text('Excluir'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
