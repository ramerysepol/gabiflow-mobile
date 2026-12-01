/// Tipos de bloco do corpo de um documento exibido como folha.
enum TipoBloco { paragrafo, curto, item }

class BlocoTexto {
  const BlocoTexto(this.tipo, this.texto);
  final TipoBloco tipo;
  final String texto;

  @override
  bool operator ==(Object other) =>
      other is BlocoTexto && other.tipo == tipo && other.texto == texto;

  @override
  int get hashCode => Object.hash(tipo, texto);

  @override
  String toString() => 'BlocoTexto($tipo, $texto)';
}

/// Tamanho máximo de uma linha única tratada como vocativo/fecho.
const int limiteLinhaCurta = 60;

/// Separa o texto em blocos: parágrafos (divididos por linha em branco),
/// itens de lista (linhas iniciadas por "- ") e linhas curtas isoladas
/// (vocativo, fecho), que não recebem recuo.
List<BlocoTexto> separarBlocos(String texto) {
  final saida = <BlocoTexto>[];
  final normal = texto.replaceAll('\r\n', '\n').trim();
  if (normal.isEmpty) return saida;
  for (final bruto in normal.split(RegExp(r'\n[ \t]*\n+'))) {
    final acumulado = <String>[];
    void fecha() {
      if (acumulado.isEmpty) return;
      final t = acumulado.join('\n').trim();
      acumulado.clear();
      if (t.isEmpty) return;
      final curto = !t.contains('\n') && t.length <= limiteLinhaCurta;
      saida.add(BlocoTexto(curto ? TipoBloco.curto : TipoBloco.paragrafo, t));
    }

    for (final linha in bruto.split('\n')) {
      final l = linha.trim();
      if (l.isEmpty) continue;
      if (l.startsWith('- ')) {
        fecha();
        saida.add(BlocoTexto(TipoBloco.item, l.substring(2).trim()));
      } else {
        acumulado.add(l);
      }
    }
    fecha();
  }
  return saida;
}
