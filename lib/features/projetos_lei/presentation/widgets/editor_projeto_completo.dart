import 'package:flutter/material.dart';

import '../../domain/edicao_projeto.dart';
import '../../domain/json_ler.dart';
import 'artigo_editor_sheet.dart';
import 'comuns.dart';

/// Editor do PL estruturado: ementa, casa, artigos (um editor por artigo),
/// vigencia, revogacao e justificativa. O estado vive em [ControladorProjeto]
/// para a pagina montar o projeto_json ao salvar.
class ControladorProjeto {
  ControladorProjeto(Map<String, dynamic> original)
    : original = copiaProfunda(original),
      ementa = TextEditingController(text: texto(original['ementa']) ?? ''),
      casa = TextEditingController(
        text: texto(original['casa_legislativa']) ?? '',
      ),
      vigencia = TextEditingController(text: texto(original['vigencia']) ?? ''),
      revogacao = TextEditingController(
        text: texto(original['revogacao']) ?? '',
      ),
      justificativa = TextEditingController(
        text: texto(original['justificativa']) ?? '',
      ),
      artigos = listaMapas(original['artigos']);

  final Map<String, dynamic> original;
  final TextEditingController ementa;
  final TextEditingController casa;
  final TextEditingController vigencia;
  final TextEditingController revogacao;
  final TextEditingController justificativa;
  final List<Map<String, dynamic>> artigos;

  void dispose() {
    for (final c in [ementa, casa, vigencia, revogacao, justificativa]) {
      c.dispose();
    }
  }

  /// Preserva campos que o app nao edita (esfera, cargo_propositor etc.).
  Map<String, dynamic> montar() {
    final m = {
      ...original,
      'ementa': ementa.text.trim(),
      'casa_legislativa': casa.text.trim(),
      'artigos': artigos,
      'vigencia': vigencia.text.trim(),
      'justificativa': justificativa.text.trim(),
    };
    if (revogacao.text.trim().isEmpty) {
      m.remove('revogacao');
    } else {
      m['revogacao'] = revogacao.text.trim();
    }
    return m;
  }
}

class EditorProjetoCompleto extends StatefulWidget {
  const EditorProjetoCompleto({super.key, required this.controlador});
  final ControladorProjeto controlador;

  @override
  State<EditorProjetoCompleto> createState() => _State();
}

class _State extends State<EditorProjetoCompleto> {
  ControladorProjeto get c => widget.controlador;

  Future<void> _editar(int i) async {
    final novo = await editarArtigo(context, c.artigos[i]);
    if (novo != null) setState(() => c.artigos[i] = novo);
  }

  Future<void> _remover(int i) async {
    final ok = await confirmar(
      context,
      titulo: 'Remover artigo?',
      mensagem: 'A alteração só vale depois de salvar.',
      confirmar: 'Remover',
      perigoso: true,
    );
    if (ok) setState(() => c.artigos.removeAt(i));
  }

  Future<void> _novo() async {
    final base = {'numero': numeroArtigo(c.artigos.length + 1), 'caput': ''};
    final novo = await editarArtigo(context, base);
    if (novo != null) setState(() => c.artigos.add(novo));
  }

  InputDecoration _dec(String r) => InputDecoration(
    labelText: r,
    alignLabelWithHint: true,
    border: const OutlineInputBorder(),
  );

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: c.ementa,
          minLines: 2,
          maxLines: 5,
          decoration: _dec('Ementa'),
        ),
        const SizedBox(height: 12),
        TextField(controller: c.casa, decoration: _dec('Casa legislativa')),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Artigos (${c.artigos.length})',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton.icon(
              onPressed: _novo,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Novo artigo'),
            ),
          ],
        ),
        for (var i = 0; i < c.artigos.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => _editar(i),
              title: Text(texto(c.artigos[i]['numero']) ?? 'Artigo'),
              subtitle: Text(
                texto(c.artigos[i]['caput']) ?? '(sem texto)',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: c.artigos.length > 1
                  ? IconButton(
                      tooltip: 'Remover',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _remover(i),
                    )
                  : const Icon(Icons.edit_outlined),
            ),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: c.vigencia,
          minLines: 1,
          maxLines: 3,
          decoration: _dec('Cláusula de vigência'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: c.revogacao,
          minLines: 1,
          maxLines: 3,
          decoration: _dec('Cláusula de revogação (opcional)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: c.justificativa,
          minLines: 8,
          maxLines: 30,
          decoration: _dec('Justificativa'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Separe os parágrafos com uma linha em branco.',
            style: tt.labelSmall,
          ),
        ),
      ],
    );
  }
}
