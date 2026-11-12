import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../domain/formatos.dart';

/// Folha de tramitacao manual. [onSalvar] recebe o corpo do POST; a folha
/// fecha com `true` quando salva e mostra o erro do servidor sem fechar.
Future<bool?> abrirNovaTramitacao(
  BuildContext context, {
  required Future<void> Function(Map<String, dynamic> corpo) onSalvar,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _Folha(onSalvar: onSalvar),
);

class _Folha extends StatefulWidget {
  const _Folha({required this.onSalvar});
  final Future<void> Function(Map<String, dynamic> corpo) onSalvar;

  @override
  State<_Folha> createState() => _FolhaState();
}

class _FolhaState extends State<_Folha> {
  DateTime _data = DateTime.now();
  final _orgao = TextEditingController();
  final _descricao = TextEditingController();
  final _situacao = TextEditingController();
  final _despacho = TextEditingController();
  final _url = TextEditingController();
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    for (final c in [_orgao, _descricao, _situacao, _despacho, _url]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _valido => _descricao.text.trim().length >= 3;

  String? _ou(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _data = d);
  }

  Future<void> _salvar() async {
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await widget.onSalvar({
        'data': '${paraDataApi(_data)}T12:00:00',
        'orgao': _ou(_orgao),
        'descricao': _descricao.text.trim(),
        'situacao': _ou(_situacao),
        'despacho': _ou(_despacho),
        'url': _ou(_url),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = mensagemDeErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      16 + MediaQuery.of(context).viewInsets.bottom,
    ),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Nova tramitação',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Registre uma movimentação que a fonte não trouxe (ou para proposições manuais).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _salvando ? null : _escolherData,
            icon: const Icon(Icons.event_rounded),
            label: Text('Data: ${formatarData(_data)}'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _orgao,
            decoration: const InputDecoration(
              labelText: 'Órgão',
              hintText: 'ex.: CCJ, Plenário, Mesa Diretora',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descricao,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Descrição',
              hintText: 'O que aconteceu com a proposição',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _situacao,
            decoration: const InputDecoration(
              labelText: 'Situação resultante',
              hintText: 'ex.: Aguardando parecer',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Link do documento',
              hintText: 'https://…',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _despacho,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Despacho (opcional)'),
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (_valido && !_salvando) ? _salvar : null,
            child: Text(_salvando ? 'Salvando…' : 'Salvar'),
          ),
        ],
      ),
    ),
  );
}
