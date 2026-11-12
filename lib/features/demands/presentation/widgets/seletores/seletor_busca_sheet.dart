import 'package:flutter/material.dart';

import '../../../data/recentes_busca.dart';
import '../../../domain/busca_opcoes.dart';
import 'linha_opcao_busca.dart';

/// Uma opção do seletor. [secundario] entra na busca como "sigla" (sigla do
/// órgão, e-mail do responsável) e é mostrado ao lado/abaixo do título.
class OpcaoBusca<T> {
  final T valor;
  final String chave;
  final String titulo;
  final String? secundario;
  const OpcaoBusca({
    required this.valor,
    required this.chave,
    required this.titulo,
    this.secundario,
  });

  CamposBusca get campos => CamposBusca(titulo, secundario);
}

/// Resultado do seletor; [valor] nulo = "nenhum" (limpar). Fechar sem escolher
/// devolve null (sem este invólucro).
class SelecaoBusca<T> {
  final T? valor;
  const SelecaoBusca(this.valor);
}

/// O que a edição de uma opção resultou, para o seletor atualizar a lista.
sealed class ResultadoEdicao<T> {
  const ResultadoEdicao();
}

/// Renomeada/alterada: a [opcao] substitui a que foi editada.
class EdicaoAlterada<T> extends ResultadoEdicao<T> {
  final OpcaoBusca<T> opcao;
  const EdicaoAlterada(this.opcao);
}

/// Desativada: sai da lista.
class EdicaoDesativada<T> extends ResultadoEdicao<T> {
  const EdicaoDesativada();
}

/// Atalho do 409: escolhe o registro que já existia.
class EdicaoUsarExistente<T> extends ResultadoEdicao<T> {
  final OpcaoBusca<T> opcao;
  const EdicaoUsarExistente(this.opcao);
}

Future<SelecaoBusca<T>?> abrirSeletorBusca<T>(
  BuildContext context, {
  required String titulo,
  required String tipoRecentes,
  required List<OpcaoBusca<T>> opcoes,
  String? chaveSelecionada,
  String hint = 'Buscar…',
  String? rotuloNenhum,
  List<OpcaoBusca<T>> destaques = const [],
  Future<OpcaoBusca<T>?> Function(String texto)? aoCadastrar,
  Future<ResultadoEdicao<T>?> Function(OpcaoBusca<T> opcao)? aoEditar,
  List<String> novas = const [],
  String rotuloTodos = 'Todos',
  String? rodape,
}) {
  return showModalBottomSheet<SelecaoBusca<T>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => SeletorBuscaSheet<T>(
      titulo: titulo,
      tipoRecentes: tipoRecentes,
      opcoes: opcoes,
      chaveSelecionada: chaveSelecionada,
      hint: hint,
      rotuloNenhum: rotuloNenhum,
      destaques: destaques,
      aoCadastrar: aoCadastrar,
      aoEditar: aoEditar,
      novas: novas,
      rotuloTodos: rotuloTodos,
      rodape: rodape,
    ),
  );
}

class SeletorBuscaSheet<T> extends StatefulWidget {
  const SeletorBuscaSheet({
    super.key,
    required this.titulo,
    required this.tipoRecentes,
    required this.opcoes,
    this.chaveSelecionada,
    this.hint = 'Buscar…',
    this.rotuloNenhum,
    this.destaques = const [],
    this.aoCadastrar,
    this.aoEditar,
    this.novas = const [],
    this.rotuloTodos = 'Todos',
    this.rodape,
  });

  final String titulo;
  final String tipoRecentes;
  final List<OpcaoBusca<T>> opcoes;
  final String? chaveSelecionada;
  final String hint;
  final String? rotuloNenhum;
  final List<OpcaoBusca<T>> destaques;
  final Future<OpcaoBusca<T>?> Function(String texto)? aoCadastrar;

  /// Com valor, cada linha ganha o lápis (só para quem pode editar).
  final Future<ResultadoEdicao<T>?> Function(OpcaoBusca<T> opcao)? aoEditar;

  /// Chaves cadastradas nesta sessão: grupo "Cadastradas agora", com selo.
  final List<String> novas;
  final String rotuloTodos;
  final String? rodape;

  @override
  State<SeletorBuscaSheet<T>> createState() => _SeletorBuscaSheetState<T>();
}

class _SeletorBuscaSheetState<T> extends State<SeletorBuscaSheet<T>> {
  final _ctrl = TextEditingController();
  List<String> _recentes = const [];
  late List<OpcaoBusca<T>> _opcoes = [...widget.opcoes];
  late List<String> _novas = [...widget.novas];
  late String? _chaveSel = widget.chaveSelecionada;

  @override
  void initState() {
    super.initState();
    RecentesBusca.ler(widget.tipoRecentes).then((l) {
      if (mounted) setState(() => _recentes = l);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _escolher(OpcaoBusca<T> o) {
    RecentesBusca.registrar(widget.tipoRecentes, o.chave);
    Navigator.pop(context, SelecaoBusca<T>(o.valor));
  }

  Future<void> _cadastrar() async {
    final criado = await widget.aoCadastrar!(_ctrl.text.trim());
    if (criado != null && mounted) _escolher(criado);
  }

  Future<void> _editar(OpcaoBusca<T> o) async {
    final r = await widget.aoEditar!(o);
    if (r == null || !mounted) return;
    switch (r) {
      case EdicaoAlterada<T>(:final opcao):
        setState(() {
          _opcoes = [
            for (final x in _opcoes)
              if (x.chave == o.chave) opcao else x,
          ];
          _novas = [for (final c in _novas) c == o.chave ? opcao.chave : c];
          if (_chaveSel == o.chave) _chaveSel = opcao.chave;
          _recentes = [
            for (final c in _recentes) c == o.chave ? opcao.chave : c,
          ];
        });
      case EdicaoDesativada<T>():
        setState(
          () => _opcoes = _opcoes.where((x) => x.chave != o.chave).toList(),
        );
      case EdicaoUsarExistente<T>(:final opcao):
        _escolher(opcao);
    }
  }

  @override
  Widget build(BuildContext context) {
    final termo = _ctrl.text;
    final vazio = termo.trim().isEmpty;
    final altura = MediaQuery.of(context).size.height * 0.8;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: altura,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.titulo,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Expanded(child: _lista(vazio, termo)),
            if (widget.rodape != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  widget.rodape!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cabecalho(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
    child: Text(
      t,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _item(
    OpcaoBusca<T> o, {
    List<Trecho> trechosNome = const [],
    List<Trecho> trechosSec = const [],
    IconData? icone,
    bool editavel = true,
  }) {
    return LinhaOpcaoBusca(
      titulo: o.titulo,
      secundario: o.secundario,
      trechosTitulo: trechosNome,
      trechosSecundario: trechosSec,
      icone: icone,
      selecionada: o.chave == _chaveSel,
      nova: _novas.contains(o.chave),
      aoTocar: () => _escolher(o),
      aoEditar: editavel && widget.aoEditar != null ? () => _editar(o) : null,
    );
  }

  List<Widget> _semBusca() {
    final children = <Widget>[];
    if (widget.rotuloNenhum != null) {
      children.add(
        ListTile(
          dense: true,
          leading: const Icon(Icons.block_rounded),
          title: Text(widget.rotuloNenhum!),
          onTap: () => Navigator.pop(context, SelecaoBusca<T>(null)),
        ),
      );
    }
    for (final d in widget.destaques) {
      children.add(
        _item(d, icone: Icons.person_pin_circle_outlined, editavel: false),
      );
    }
    final g = agruparSemBusca<OpcaoBusca<T>>(
      _opcoes,
      (o) => o.campos,
      (o) => o.chave,
      chavesNovas: _novas,
      chavesRecentes: _recentes,
    );
    if (g.novas.isNotEmpty) {
      children.add(_cabecalho('Cadastradas agora'));
      children.addAll(g.novas.map((o) => _item(o)));
    }
    if (g.recentes.isNotEmpty) {
      children.add(_cabecalho('Recentes'));
      children.addAll(g.recentes.map((o) => _item(o, icone: Icons.history)));
    }
    if (g.demais.isNotEmpty) {
      if (g.novas.isNotEmpty || g.recentes.isNotEmpty) {
        children.add(_cabecalho(widget.rotuloTodos));
      }
      children.addAll(g.demais.map((o) => _item(o)));
    }
    return children;
  }

  List<Widget> _comBusca(String termo) {
    final children = <Widget>[];
    final res = buscarOpcoes<OpcaoBusca<T>>(_opcoes, termo, (o) => o.campos);
    children.addAll(
      res.map(
        (r) => _item(
          r.item,
          trechosNome: r.trechosNome,
          trechosSec: r.trechosSigla,
        ),
      ),
    );
    final exato = existeExato<OpcaoBusca<T>>(_opcoes, termo, (o) => o.campos);
    if (res.isEmpty && widget.aoCadastrar == null) {
      children.add(
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Nenhum resultado')),
        ),
      );
    }
    if (widget.aoCadastrar != null && exato == null) {
      children.add(
        ListTile(
          leading: const Icon(Icons.add_circle_outline_rounded),
          title: Text('Cadastrar "${termo.trim()}"'),
          onTap: _cadastrar,
        ),
      );
    }
    return children;
  }

  Widget _lista(bool vazio, String termo) {
    final linhas = vazio ? _semBusca() : _comBusca(termo);
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: linhas.length,
      itemBuilder: (_, i) => linhas[i],
    );
  }
}
