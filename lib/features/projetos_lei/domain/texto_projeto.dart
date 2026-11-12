import 'json_ler.dart';

/// Monta o texto do projeto a partir do projeto_json (a web mostra o
/// html_content num iframe; no app renderizamos a mesma estrutura nativamente).

enum EstiloLinha {
  titulo,
  rotulo,
  ementa,
  artigo,
  inciso,
  paragrafo,
  alinea,
  corpo,
}

class LinhaDocumento {
  const LinhaDocumento(this.estilo, this.texto);
  final EstiloLinha estilo;
  final String texto;
}

List<LinhaDocumento> _incisos(List<Map<String, dynamic>> incisos) {
  final r = <LinhaDocumento>[];
  for (final i in incisos) {
    r.add(
      LinhaDocumento(EstiloLinha.inciso, _numTexto(i['numero'], i['texto'])),
    );
    for (final a in listaMapas(i['alineas'])) {
      final letra = texto(a['letra']);
      r.add(
        LinhaDocumento(
          EstiloLinha.alinea,
          '${letra == null ? '' : '$letra) '}${texto(a['texto']) ?? ''}'.trim(),
        ),
      );
    }
  }
  return r;
}

String _numTexto(Object? numero, Object? txt) {
  final n = texto(numero);
  final t = texto(txt) ?? '';
  return n == null ? t : '$n - $t'.replaceFirst(RegExp(r'\s*-\s*$'), '');
}

/// Linhas do documento para projeto completo (com artigos) ou proposicao leve.
List<LinhaDocumento> linhasDoProjeto(Object? projetoJson) {
  final p = mapa(projetoJson);
  if (p == null) return const [];
  final r = <LinhaDocumento>[];
  final ementa = texto(p['ementa']);

  if (p['artigos'] is! List) {
    final titulo = texto(p['titulo']);
    if (titulo != null) r.add(LinhaDocumento(EstiloLinha.titulo, titulo));
    if (ementa != null) r.add(LinhaDocumento(EstiloLinha.ementa, ementa));
    for (final par in (texto(p['corpo']) ?? '').split(RegExp(r'\n\s*\n'))) {
      final t = par.trim();
      if (t.isEmpty) continue;
      if (t.startsWith('#')) {
        r.add(
          LinhaDocumento(
            EstiloLinha.rotulo,
            t.replaceFirst(RegExp(r'^#+\s*'), ''),
          ),
        );
      } else {
        r.add(LinhaDocumento(EstiloLinha.corpo, t));
      }
    }
    return r;
  }

  final casa = texto(p['casa_legislativa']);
  if (casa != null) r.add(LinhaDocumento(EstiloLinha.rotulo, casa));
  if (ementa != null) r.add(LinhaDocumento(EstiloLinha.ementa, ementa));
  for (final a in listaMapas(p['artigos'])) {
    r.add(
      LinhaDocumento(
        EstiloLinha.artigo,
        '${texto(a['numero']) ?? 'Art.'} ${texto(a['caput']) ?? ''}'.trim(),
      ),
    );
    r.addAll(_incisos(listaMapas(a['incisos'])));
    for (final par in listaMapas(a['paragrafos'])) {
      r.add(
        LinhaDocumento(
          EstiloLinha.paragrafo,
          '${texto(par['numero']) ?? ''} ${texto(par['texto']) ?? ''}'.trim(),
        ),
      );
      r.addAll(_incisos(listaMapas(par['incisos'])));
    }
  }
  final vigencia = texto(p['vigencia']);
  if (vigencia != null) r.add(LinhaDocumento(EstiloLinha.artigo, vigencia));
  final revogacao = texto(p['revogacao']);
  if (revogacao != null) r.add(LinhaDocumento(EstiloLinha.artigo, revogacao));
  final just = texto(p['justificativa']);
  if (just != null) {
    r.add(const LinhaDocumento(EstiloLinha.rotulo, 'Justificativa'));
    for (final par in just.split(RegExp(r'\n\s*\n'))) {
      if (par.trim().isNotEmpty) {
        r.add(LinhaDocumento(EstiloLinha.corpo, par.trim()));
      }
    }
  }
  return r;
}

/// Texto corrido (copiar/compartilhar).
String textoCorrido(Object? projetoJson) =>
    linhasDoProjeto(projetoJson).map((l) => l.texto).join('\n\n');
