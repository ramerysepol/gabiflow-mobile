// Identidade de etiqueta de conversa, espelhando o servidor
// (lib/whatsapp/etiquetas/chave.ts e formato.ts do projeto web).
// Puro: sem Flutter.
//
// Item no contrato: "Nome:#cor". Duas etiquetas sao a mesma quando tem a mesma
// CHAVE (nome sem acento, minusculo, espacos reduzidos); a cor nao conta.

const String _letrasComAcento =
    'áàâãäåéèêëíìîïóòôõöúùûüçñýÿÁÀÂÃÄÅÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑÝŸ';
const String _letrasSemAcento =
    'aaaaaaeeeeiiiiooooouuuucnyyAAAAAAEEEEIIIIOOOOOUUUUCNYY';

final Map<String, String> _semAcentoPorLetra = () {
  final com = _letrasComAcento.runes.toList();
  final sem = _letrasSemAcento.runes.toList();
  return {
    for (var i = 0; i < com.length; i++)
      String.fromCharCode(com[i]): String.fromCharCode(sem[i]),
  };
}();

final RegExp _espacos = RegExp(r'[ \t\n\r\f\v ]+');
final RegExp _corHex = RegExp(r'^#[0-9a-fA-F]{6}$');

/// Tira espacos das pontas e reduz os internos (inclusive U+00A0) a um.
String limparEspacosEtiqueta(String texto) =>
    texto.replaceAll(_espacos, ' ').replaceAll(RegExp(r'^ +| +$'), '');

/// Chave de identidade do NOME de uma etiqueta.
String chaveEtiqueta(String nome) {
  final sb = StringBuffer();
  for (final r in nome.runes) {
    final letra = String.fromCharCode(r);
    sb.write(_semAcentoPorLetra[letra] ?? letra);
  }
  return limparEspacosEtiqueta(sb.toString().toLowerCase());
}

/// Separa "Nome:#cor". So o ULTIMO ":" seguido de "#" separa a cor; sem sufixo
/// de cor o item inteiro e o nome. Cor invalida e descartada (nula).
({String nome, String? cor}) separarEtiqueta(String item) {
  final bruto = limparEspacosEtiqueta(item);
  final idx = bruto.lastIndexOf(':');
  final sufixo = idx > 0 ? bruto.substring(idx + 1) : '';
  if (sufixo.startsWith('#')) {
    final cor = sufixo.trim();
    return (
      nome: limparEspacosEtiqueta(bruto.substring(0, idx)),
      cor: _corHex.hasMatch(cor) ? cor.toLowerCase() : null,
    );
  }
  return (nome: bruto, cor: null);
}

/// Chave de um item "Nome:#cor" (ignora a cor).
String chaveDoItemEtiqueta(String item) =>
    chaveEtiqueta(separarEtiqueta(item).nome);
