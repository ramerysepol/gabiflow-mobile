import 'package:flutter/material.dart';

import '../../data/datasources/legislativo_http.dart';
import '../../data/models/monitorado_model.dart';
import '../../domain/monitorados_logica.dart';

/// Folha de criacao/edicao de monitorado. [onSalvar] recebe o corpo (POST ou
/// PUT); a folha fecha com `true` ao salvar e mostra o erro sem fechar.
Future<bool?> abrirFormMonitorado(
  BuildContext context, {
  Monitorado? inicial,
  required bool fonteManual,
  required Future<List<ParlamentarExterno>> Function(String nome) onBuscar,
  required Future<void> Function(Map<String, dynamic> corpo) onSalvar,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _Folha(
    inicial: inicial,
    fonteManual: fonteManual,
    onBuscar: onBuscar,
    onSalvar: onSalvar,
  ),
);

class _Folha extends StatefulWidget {
  const _Folha({
    required this.inicial,
    required this.fonteManual,
    required this.onBuscar,
    required this.onSalvar,
  });
  final Monitorado? inicial;
  final bool fonteManual;
  final Future<List<ParlamentarExterno>> Function(String) onBuscar;
  final Future<void> Function(Map<String, dynamic>) onSalvar;

  @override
  State<_Folha> createState() => _FolhaState();
}

class _FolhaState extends State<_Folha> {
  late String _tipo = widget.inicial?.tipo ?? 'parlamentar';
  late final _nome = TextEditingController(text: widget.inicial?.nome);
  late final _idExterno = TextEditingController(
    text: widget.inicial?.idExterno,
  );
  late final _partido = TextEditingController(text: widget.inicial?.partido);
  late final _motivo = TextEditingController(text: widget.inicial?.motivo);
  final _termo = TextEditingController();
  late List<String> _termos = [...?widget.inicial?.termos];
  List<ParlamentarExterno>? _candidatos;
  bool _buscando = false;
  bool _salvando = false;
  String? _erro;

  bool get _editando => widget.inicial != null;
  bool get _ehTema => _tipo == 'tema';

  @override
  void dispose() {
    for (final c in [_nome, _idExterno, _partido, _motivo, _termo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _buscar() async {
    if (_nome.text.trim().length < 2) {
      setState(() => _erro = 'Digite pelo menos 2 letras do nome');
      return;
    }
    setState(() {
      _buscando = true;
      _erro = null;
    });
    try {
      final r = await widget.onBuscar(_nome.text.trim());
      if (!mounted) return;
      setState(() {
        _candidatos = r;
        if (r.isEmpty) {
          _erro = 'Nenhum parlamentar encontrado com esse nome na fonte';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _erro = mensagemDeErro(e));
    }
    if (mounted) setState(() => _buscando = false);
  }

  void _escolher(ParlamentarExterno c) => setState(() {
    _nome.text = c.nome;
    _idExterno.text = c.idExterno;
    if (c.partido != null) _partido.text = c.partido!;
    _candidatos = null;
  });

  void _addTermo() => setState(() {
    _termos = adicionarTermo(_termos, _termo.text);
    _termo.clear();
  });

  Future<void> _salvar() async {
    final problema = validarMonitorado(
      tipo: _tipo,
      nome: _nome.text,
      termos: _termos,
    );
    if (problema != null) {
      setState(() => _erro = problema);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final corpo = _editando ? corpoEdicaoMonitorado : corpoNovoMonitorado;
      await widget.onSalvar(
        corpo(
          tipo: _tipo,
          nome: _nome.text,
          idExterno: _idExterno.text,
          partido: _partido.text,
          termos: _termos,
          motivo: _motivo.text,
        ),
      );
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
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return Padding(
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
              _editando ? 'Editar ${widget.inicial!.nome}' : 'Novo monitorado',
              style: tema.titleMedium,
            ),
            const SizedBox(height: 12),
            if (!_editando)
              SegmentedButton<String>(
                showSelectedIcon: false,
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() {
                  _tipo = s.first;
                  _candidatos = null;
                  _erro = null;
                }),
                segments: const [
                  ButtonSegment(
                    value: 'parlamentar',
                    label: Text('Parlamentar'),
                  ),
                  ButtonSegment(value: 'tema', label: Text('Tema')),
                ],
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _nome,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) {
                if (!_ehTema && !widget.fonteManual) _buscar();
              },
              decoration: InputDecoration(
                labelText: _ehTema ? 'Nome do tema' : 'Nome do parlamentar',
                hintText: _ehTema
                    ? 'ex.: Saúde pública'
                    : 'ex.: Alice Portugal',
                suffixIcon: (!_ehTema && !widget.fonteManual)
                    ? IconButton(
                        tooltip: 'Buscar na fonte',
                        onPressed: _buscando ? null : _buscar,
                        icon: _buscando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.search_rounded),
                      )
                    : null,
              ),
            ),
            if (!_ehTema && _candidatos != null && _candidatos!.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  border: Border.all(color: cs.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in _candidatos!)
                      ListTile(
                        dense: true,
                        title: Text(c.nome),
                        subtitle: Text(c.legenda),
                        trailing: c.idExterno == _idExterno.text
                            ? const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              )
                            : null,
                        onTap: () => _escolher(c),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _partido,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: 'Partido',
                hintText: 'opcional',
                counterText: '',
              ),
            ),
            if (!_ehTema) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _idExterno,
                decoration: InputDecoration(
                  labelText: 'Identificador na fonte',
                  helperText: widget.fonteManual
                      ? 'Opcional (fonte manual não sincroniza).'
                      : 'Escolha um candidato acima ou informe o id. Sem ele a sincronização não traz as proposições; as emendas ainda são casadas pelo nome.',
                  helperMaxLines: 4,
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              TextField(
                controller: _termo,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addTermo(),
                decoration: InputDecoration(
                  labelText: 'Termos (buscados na ementa)',
                  hintText: 'digite e toque em adicionar',
                  suffixIcon: IconButton(
                    tooltip: 'Adicionar termo',
                    onPressed: _addTermo,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ),
              ),
              if (_termos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final t in _termos)
                        InputChip(
                          label: Text(t),
                          onDeleted: () => setState(
                            () =>
                                _termos = _termos.where((x) => x != t).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _motivo,
              minLines: 2,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Motivo (opcional)',
                hintText: 'Por que acompanhar? ex.: concorre na mesma base',
                alignLabelWithHint: true,
              ),
            ),
            if (_erro != null) Text(_erro!, style: TextStyle(color: cs.error)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: Text(
                _salvando
                    ? 'Salvando…'
                    : (_editando
                          ? 'Salvar alterações'
                          : 'Adicionar monitorado'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
