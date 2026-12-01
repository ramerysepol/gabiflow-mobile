// Selecao de etiquetas do editor, por CHAVE de identidade (ver etiqueta_chave).
// Puro: sem Flutter.

import 'etiqueta_chave.dart';

class EtiquetasSelecao {
  EtiquetasSelecao();

  /// Seleciona as etiquetas que a conversa ja tem (itens "Nome:#cor" do servidor).
  factory EtiquetasSelecao.dosItens(Iterable<String> atuais) {
    final s = EtiquetasSelecao();
    for (final item in atuais) {
      final nome = separarEtiqueta(item).nome;
      if (nome.isEmpty) continue;
      s.marcar(item);
    }
    return s;
  }

  // chave -> item original (preserva ordem); inclui as desmarcadas conhecidas.
  final Map<String, String> _itens = {};
  final Set<String> _marcadas = {};

  bool estaMarcada(String nome) => _marcadas.contains(chaveEtiqueta(nome));

  /// Marca [itemOuNome] (aceita "Nome:#cor" ou so o nome).
  void marcar(String itemOuNome) {
    final chave = chaveDoItemEtiqueta(itemOuNome);
    if (chave.isEmpty) return;
    _itens.putIfAbsent(chave, () => itemOuNome);
    _marcadas.add(chave);
  }

  void desmarcar(String nome) => _marcadas.remove(chaveEtiqueta(nome));

  void definir(String nome, bool marcada) =>
      marcada ? marcar(nome) : desmarcar(nome);

  /// Itens aplicados no inicio cuja chave nao esta no catalogo (continuam
  /// visiveis para poderem ser desmarcados). Devolve o nome para exibicao.
  List<String> foraDoCatalogo(Iterable<String> nomesDoCatalogo) {
    final noCatalogo = nomesDoCatalogo.map(chaveEtiqueta).toSet();
    return [
      for (final e in _itens.entries)
        if (!noCatalogo.contains(e.key)) separarEtiqueta(e.value).nome,
    ];
  }

  /// Lista a enviar: nome do catalogo para as marcadas do catalogo, item
  /// original para as demais; sem chaves repetidas.
  List<String> paraEnviar(Iterable<String> nomesDoCatalogo) {
    final porChave = <String, String>{};
    for (final n in nomesDoCatalogo) {
      porChave.putIfAbsent(chaveEtiqueta(n), () => n);
    }
    return [
      for (final chave in _itens.keys)
        if (_marcadas.contains(chave)) porChave[chave] ?? _itens[chave]!,
    ];
  }
}
