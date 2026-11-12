import 'package:flutter/material.dart';

import '../../domain/texto_projeto.dart';

/// Renderiza o texto do projeto (artigos, incisos, paragrafos, justificativa)
/// a partir do projeto_json, equivalente ao documento formatado da web.
class DocumentoProjeto extends StatelessWidget {
  const DocumentoProjeto({super.key, required this.projetoJson});
  final Object? projetoJson;

  @override
  Widget build(BuildContext context) {
    final linhas = linhasDoProjeto(projetoJson);
    final tt = Theme.of(context).textTheme;
    if (linhas.isEmpty) {
      return const Text('Este projeto não tem texto estruturado.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final l in linhas) _linha(context, l, tt)],
    );
  }

  Widget _linha(BuildContext context, LinhaDocumento l, TextTheme tt) {
    final base = tt.bodyMedium?.copyWith(height: 1.45);
    final (estilo, recuo, espaco) = switch (l.estilo) {
      EstiloLinha.titulo => (
        tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        0.0,
        10.0,
      ),
      EstiloLinha.rotulo => (
        tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        0.0,
        10.0,
      ),
      EstiloLinha.ementa => (
        base?.copyWith(fontStyle: FontStyle.italic),
        28.0,
        12.0,
      ),
      EstiloLinha.artigo => (base, 0.0, 8.0),
      EstiloLinha.paragrafo => (base, 12.0, 6.0),
      EstiloLinha.inciso => (base, 20.0, 4.0),
      EstiloLinha.alinea => (base, 32.0, 4.0),
      EstiloLinha.corpo => (base, 0.0, 10.0),
    };
    return Padding(
      padding: EdgeInsets.only(left: recuo, bottom: espaco),
      child: Text(l.texto, style: estilo),
    );
  }
}
