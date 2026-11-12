// Base de conhecimento do bot: listar (leitura) e criar/editar/ativar/excluir
// (so em modo edicao). Cada acao e imediata e pede confirmacao.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/bot_logica.dart';
import '../providers/bot_providers.dart';
import 'dialogos_gestao.dart';
import 'gestao_comuns.dart';

class BotConhecimento extends ConsumerWidget {
  const BotConhecimento({
    super.key,
    required this.artigos,
    required this.editando,
    required this.aoAlterar,
  });
  final List<ArtigoConhecimento> artigos;
  final bool editando;
  final VoidCallback aoAlterar;

  Future<void> _novo(BuildContext context, WidgetRef ref) async {
    final corpo = await _abrirForm(context, null);
    if (corpo == null || !context.mounted) return;
    final ok = await executarComAviso(
      context,
      () => ref.read(botDataSourceProvider).criarArtigo(corpo),
      sucesso: 'Artigo criado',
    );
    if (ok) aoAlterar();
  }

  Future<void> _editar(
    BuildContext context,
    WidgetRef ref,
    ArtigoConhecimento a,
  ) async {
    final corpo = await _abrirForm(context, a);
    if (corpo == null || !context.mounted) return;
    final ok = await executarComAviso(
      context,
      () => ref.read(botDataSourceProvider).editarArtigo(corpo),
      sucesso: 'Artigo atualizado',
    );
    if (ok) aoAlterar();
  }

  Future<void> _alternar(
    BuildContext context,
    WidgetRef ref,
    ArtigoConhecimento a,
    bool v,
  ) async {
    final ok = await confirmarAcao(
      context,
      titulo: v ? 'Ativar artigo?' : 'Desativar artigo?',
      texto: v
          ? '"${a.titulo}" volta a ser usado pelo bot nas respostas.'
          : 'O bot deixa de usar "${a.titulo}" nas respostas.',
      rotulo: v ? 'Ativar' : 'Desativar',
    );
    if (!ok || !context.mounted) return;
    final feito = await executarComAviso(
      context,
      () => ref.read(botDataSourceProvider).editarArtigo({
        'id': a.id,
        'ativo': v,
      }),
      sucesso: v ? 'Artigo ativado' : 'Artigo desativado',
    );
    if (feito) aoAlterar();
  }

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    ArtigoConhecimento a,
  ) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Excluir artigo?',
      texto:
          '"${a.titulo}" será removido da base de conhecimento. Não pode ser desfeito.',
      rotulo: 'Excluir',
      perigosa: true,
    );
    if (!ok || !context.mounted) return;
    final feito = await executarComAviso(
      context,
      () => ref.read(botDataSourceProvider).excluirArtigo(a.id),
      sucesso: 'Artigo excluído',
    );
    if (feito) aoAlterar();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CartaoSecao(
      titulo: 'Base de conhecimento (${artigos.length})',
      acao: editando
          ? TextButton.icon(
              onPressed: () => _novo(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Novo'),
            )
          : null,
      child: artigos.isEmpty
          ? const SemDados('Nenhum artigo cadastrado.')
          : Column(
              children: [
                for (final a in artigos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      a.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${rotuloCategoria(a.categoria)} · prioridade ${a.prioridade} · '
                      '${a.consultas} consultas${a.ativo ? '' : ' · inativo'}',
                    ),
                    onTap: editando
                        ? () => _editar(context, ref, a)
                        : () => _ver(context, a),
                    trailing: editando
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: a.ativo,
                                onChanged: (v) => _alternar(context, ref, a, v),
                              ),
                              IconButton(
                                tooltip: 'Excluir',
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () => _excluir(context, ref, a),
                              ),
                            ],
                          )
                        : Icon(
                            a.ativo
                                ? Icons.check_circle_outline
                                : Icons.pause_circle_outline,
                            color: a.ativo ? Colors.green : null,
                          ),
                  ),
              ],
            ),
    );
  }

  void _ver(BuildContext context, ArtigoConhecimento a) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(a.titulo, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(rotuloCategoria(a.categoria)),
                const SizedBox(height: 12),
                SelectableText(a.conteudo),
                if (a.tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('Tags: ${a.tags.join(', ')}'),
                ],
              ],
            ),
          ),
        ),
      );
}

/// Devolve o corpo (POST completo ou PUT so com o que mudou) ou null.
Future<Map<String, dynamic>?> _abrirForm(
  BuildContext context,
  ArtigoConhecimento? a,
) => showModalBottomSheet<Map<String, dynamic>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _FormArtigo(artigo: a),
);

class _FormArtigo extends StatefulWidget {
  const _FormArtigo({this.artigo});
  final ArtigoConhecimento? artigo;
  @override
  State<_FormArtigo> createState() => _FormState();
}

class _FormState extends State<_FormArtigo> {
  late final _titulo = TextEditingController(text: widget.artigo?.titulo);
  late final _conteudo = TextEditingController(text: widget.artigo?.conteudo);
  late final _tags = TextEditingController(
    text: widget.artigo?.tags.join(', '),
  );
  late final _prio = TextEditingController(
    text: '${widget.artigo?.prioridade ?? 50}',
  );
  late String _cat = widget.artigo?.categoria ?? 'faq';
  late bool _ativo = widget.artigo?.ativo ?? true;

  @override
  void dispose() {
    for (final c in [_titulo, _conteudo, _tags, _prio]) {
      c.dispose();
    }
    super.dispose();
  }

  void _salvar() {
    final titulo = _titulo.text.trim();
    final conteudo = _conteudo.text.trim();
    final prio = int.tryParse(_prio.text.trim());
    if (titulo.isEmpty || conteudo.isEmpty) {
      return avisar(context, 'Título e conteúdo são obrigatórios.', erro: true);
    }
    if (prio == null)
      return avisar(context, 'Prioridade inválida.', erro: true);
    final tags = tagsDeTexto(_tags.text);
    final a = widget.artigo;
    if (a == null) {
      return Navigator.pop(context, {
        'categoria': _cat,
        'titulo': titulo,
        'conteudo': conteudo,
        'tags': tags,
        'prioridade': prio,
        'ativo': _ativo,
      });
    }
    final corpo = corpoEdicaoArtigo(
      a,
      categoria: _cat,
      titulo: titulo,
      conteudo: conteudo,
      tags: tags,
      prioridade: prio,
      ativo: _ativo,
    );
    if (corpo == null) return Navigator.pop(context);
    Navigator.pop(context, corpo);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.artigo == null ? 'Novo artigo' : 'Editar artigo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titulo,
            decoration: const InputDecoration(
              labelText: 'Título',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _cat,
            decoration: const InputDecoration(
              labelText: 'Categoria',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in categoriasConhecimento)
                DropdownMenuItem(value: c.$1, child: Text(c.$2)),
            ],
            onChanged: (v) => setState(() => _cat = v ?? _cat),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _conteudo,
            minLines: 5,
            maxLines: 12,
            decoration: const InputDecoration(
              labelText: 'Conteúdo',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tags,
            decoration: const InputDecoration(
              labelText: 'Tags (separadas por vírgula)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _prio,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Prioridade',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ativo'),
            value: _ativo,
            onChanged: (v) => setState(() => _ativo = v),
          ),
          FilledButton(onPressed: _salvar, child: const Text('Salvar artigo')),
        ],
      ),
    ),
  );
}
