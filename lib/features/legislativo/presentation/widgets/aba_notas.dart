import 'package:flutter/material.dart';

import '../../data/models/detalhe_model.dart';

/// Aba Notas: tema, palavras-chave, notas internas e "arquivar localmente".
/// Sem `legislativo:manage` mostra so leitura.
class AbaNotas extends StatefulWidget {
  const AbaNotas({
    super.key,
    required this.detalhe,
    required this.podeEditar,
    required this.onSalvar,
  });
  final ProposicaoDetalhe detalhe;
  final bool podeEditar;
  final Future<void> Function(Map<String, dynamic> campos) onSalvar;

  @override
  State<AbaNotas> createState() => _AbaNotasState();
}

class _AbaNotasState extends State<AbaNotas> {
  late final _tema = TextEditingController();
  late final _palavras = TextEditingController();
  late final _notas = TextEditingController();
  bool _arquivada = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void didUpdateWidget(covariant AbaNotas old) {
    super.didUpdateWidget(old);
    // Detalhe novo do servidor (depois de salvar/sincronizar) substitui o rascunho.
    if (!identical(old.detalhe, widget.detalhe) && !_salvando) _carregar();
  }

  void _carregar() {
    final p = widget.detalhe.proposicao;
    _tema.text = p.tema ?? '';
    _palavras.text = p.palavrasChave.join(', ');
    _notas.text = widget.detalhe.notas ?? '';
    _arquivada = p.arquivadaLocalmente;
  }

  @override
  void dispose() {
    _tema.dispose();
    _palavras.dispose();
    _notas.dispose();
    super.dispose();
  }

  List<String> get _lista => _palavras.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    final msg = ScaffoldMessenger.of(context);
    String texto = 'Proposição atualizada';
    try {
      await widget.onSalvar({
        'tema': _tema.text.trim().isEmpty ? null : _tema.text.trim(),
        'palavrasChave': _lista,
        'notas': _notas.text.trim().isEmpty ? null : _notas.text.trim(),
        'arquivadaLocalmente': _arquivada,
      });
    } catch (e) {
      texto = e.toString();
    }
    if (mounted) setState(() => _salvando = false);
    msg.showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.detalhe.proposicao;
    if (!widget.podeEditar) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Leitura('Tema', p.tema),
          _Leitura('Palavras-chave', p.palavrasChave.join(', ')),
          _Leitura('Notas internas', widget.detalhe.notas),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _tema,
          decoration: const InputDecoration(
            labelText: 'Tema',
            hintText: 'ex.: Saúde, Educação, Mobilidade',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _palavras,
          decoration: const InputDecoration(
            labelText: 'Palavras-chave (separadas por vírgula)',
            hintText: 'creche, bairro, convênio',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notas,
          minLines: 4,
          maxLines: 8,
          maxLength: 5000,
          decoration: const InputDecoration(
            labelText: 'Notas internas',
            hintText: 'Contexto, articulações, próximos passos…',
            alignLabelWithHint: true,
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _arquivada,
          onChanged: (v) => setState(() => _arquivada = v),
          title: const Text('Arquivar localmente'),
          subtitle: const Text(
            'Some das listas padrão sem apagar nada; a sincronização continua atualizando.',
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _salvando ? null : _salvar,
          icon: _salvando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_salvando ? 'Salvando…' : 'Salvar'),
        ),
      ],
    );
  }
}

class _Leitura extends StatelessWidget {
  const _Leitura(this.rotulo, this.valor);
  final String rotulo;
  final String? valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text((valor == null || valor!.isEmpty) ? '—' : valor!),
      ],
    ),
  );
}
