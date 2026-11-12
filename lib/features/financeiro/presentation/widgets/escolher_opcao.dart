import 'package:flutter/material.dart';

/// Resultado de um seletor: [valor] nulo = "nenhum" (limpar). Fechar sem
/// escolher devolve null (sem este invólucro).
class Escolha<T> {
  const Escolha(this.valor);
  final T? valor;
}

class OpcaoFin<T> {
  const OpcaoFin(this.valor, this.titulo, {this.subtitulo, this.grupo});
  final T valor;
  final String titulo;
  final String? subtitulo;

  /// Cabecalho de grupo (ex.: nome da verba); opcoes do mesmo grupo ficam juntas.
  final String? grupo;
}

/// Bottom sheet de escolha unica, com busca opcional e agrupamento.
Future<Escolha<T>?> escolherOpcao<T>(
  BuildContext context, {
  required String titulo,
  required List<OpcaoFin<T>> opcoes,
  T? selecionado,
  String? rotuloNenhum,
  bool comBusca = false,
}) => showModalBottomSheet<Escolha<T>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _SheetOpcoes<T>(
    titulo: titulo,
    opcoes: opcoes,
    selecionado: selecionado,
    rotuloNenhum: rotuloNenhum,
    comBusca: comBusca,
  ),
);

class _SheetOpcoes<T> extends StatefulWidget {
  const _SheetOpcoes({
    required this.titulo,
    required this.opcoes,
    required this.selecionado,
    required this.rotuloNenhum,
    required this.comBusca,
  });
  final String titulo;
  final List<OpcaoFin<T>> opcoes;
  final T? selecionado;
  final String? rotuloNenhum;
  final bool comBusca;

  @override
  State<_SheetOpcoes<T>> createState() => _SheetOpcoesState<T>();
}

class _SheetOpcoesState<T> extends State<_SheetOpcoes<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final termo = _q.trim().toLowerCase();
    final filtradas = widget.opcoes
        .where((o) => termo.isEmpty || o.titulo.toLowerCase().contains(termo))
        .toList();
    final itens = <Widget>[];
    String? grupoAtual;
    for (final o in filtradas) {
      if (o.grupo != null && o.grupo != grupoAtual) {
        grupoAtual = o.grupo;
        itens.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
            child: Text(
              o.grupo!,
              style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        );
      }
      itens.add(
        ListTile(
          title: Text(o.titulo),
          subtitle: o.subtitulo == null ? null : Text(o.subtitulo!),
          selected: o.valor == widget.selecionado,
          trailing: o.valor == widget.selecionado
              ? const Icon(Icons.check_rounded)
              : null,
          onTap: () => Navigator.pop(context, Escolha<T>(o.valor)),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(widget.titulo, style: tt.titleMedium),
              ),
            ),
            if (widget.comBusca)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Buscar…',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (widget.rotuloNenhum != null)
                    ListTile(
                      title: Text(widget.rotuloNenhum!),
                      leading: const Icon(Icons.clear_rounded),
                      onTap: () => Navigator.pop(context, Escolha<T>(null)),
                    ),
                  ...itens,
                  if (filtradas.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text('Nada encontrado', style: tt.bodyMedium),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
