import 'package:flutter/material.dart';

import '../../domain/edicao_projeto.dart';
import '../../domain/json_ler.dart';

class _Linha {
  _Linha(this.original, String numero, String texto)
    : numero = TextEditingController(text: numero),
      texto = TextEditingController(text: texto);
  final Map<String, dynamic> original;
  final TextEditingController numero;
  final TextEditingController texto;

  void dispose() {
    numero.dispose();
    texto.dispose();
  }

  /// Mantem o que nao e editado aqui (alineas, incisos de paragrafo).
  Map<String, dynamic> paraMapa() => {
    ...original,
    'numero': numero.text.trim(),
    'texto': texto.text.trim(),
  };
}

/// Edita UM artigo: numero, caput, incisos e paragrafos. Alineas e incisos
/// de paragrafos existentes sao preservados. Devolve o artigo atualizado (ou
/// nulo ao cancelar); remover e' tratado pela lista.
Future<Map<String, dynamic>?> editarArtigo(
  BuildContext context,
  Map<String, dynamic> artigo,
) => showModalBottomSheet<Map<String, dynamic>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _ArtigoSheet(artigo: artigo),
);

class _ArtigoSheet extends StatefulWidget {
  const _ArtigoSheet({required this.artigo});
  final Map<String, dynamic> artigo;

  @override
  State<_ArtigoSheet> createState() => _State();
}

class _State extends State<_ArtigoSheet> {
  late final _numero = TextEditingController(
    text: texto(widget.artigo['numero']) ?? '',
  );
  late final _caput = TextEditingController(
    text: texto(widget.artigo['caput']) ?? '',
  );
  late final List<_Linha> _incisos = [
    for (final i in listaMapas(widget.artigo['incisos']))
      _Linha(i, texto(i['numero']) ?? '', texto(i['texto']) ?? ''),
  ];
  late final List<_Linha> _paragrafos = [
    for (final p in listaMapas(widget.artigo['paragrafos']))
      _Linha(p, texto(p['numero']) ?? '', texto(p['texto']) ?? ''),
  ];

  @override
  void dispose() {
    _numero.dispose();
    _caput.dispose();
    for (final l in [..._incisos, ..._paragrafos]) {
      l.dispose();
    }
    super.dispose();
  }

  void _salvar() {
    final resultado = <String, dynamic>{
      ...widget.artigo,
      'numero': _numero.text.trim(),
      'caput': _caput.text.trim(),
    };
    if (_incisos.isEmpty) {
      resultado.remove('incisos');
    } else {
      resultado['incisos'] = [for (final l in _incisos) l.paraMapa()];
    }
    if (_paragrafos.isEmpty) {
      resultado.remove('paragrafos');
    } else {
      resultado['paragrafos'] = [for (final l in _paragrafos) l.paraMapa()];
    }
    Navigator.pop(context, resultado);
  }

  Widget _bloco(
    String titulo,
    List<_Linha> linhas,
    String Function() proximo,
    String nota,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$titulo (${linhas.length})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  setState(() => linhas.add(_Linha(const {}, proximo(), ''))),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Adicionar'),
            ),
          ],
        ),
        for (var i = 0; i < linhas.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 78,
                  child: TextField(
                    controller: linhas[i].numero,
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: linhas[i].texto,
                        minLines: 2,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if ((linhas[i].original['alineas'] is List &&
                              (linhas[i].original['alineas'] as List)
                                  .isNotEmpty) ||
                          (linhas[i].original['incisos'] is List &&
                              (linhas[i].original['incisos'] as List)
                                  .isNotEmpty))
                        Text(
                          nota,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remover',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => setState(() {
                    linhas.removeAt(i).dispose();
                  }),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: teclado),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                TextField(
                  controller: _numero,
                  decoration: const InputDecoration(
                    labelText: 'Número do artigo',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _caput,
                  minLines: 3,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    labelText: 'Caput',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                _bloco(
                  'Incisos',
                  _incisos,
                  () => proximoInciso(_incisos.length),
                  'Alíneas preservadas.',
                ),
                _bloco(
                  'Parágrafos',
                  _paragrafos,
                  () => numeroParagrafo(_paragrafos.length + 1),
                  'Incisos do parágrafo preservados.',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _salvar,
                    child: const Text('Aplicar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
