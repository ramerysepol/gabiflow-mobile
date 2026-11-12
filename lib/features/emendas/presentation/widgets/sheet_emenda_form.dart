import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../../demands/presentation/widgets/demanda_sheet_base.dart';
import '../../data/models/envelope_modelos.dart';
import '../../domain/emenda_form_logica.dart';
import '../../domain/emendas_vocabulario.dart';
import '../providers/envelopes_providers.dart';
import 'campo_valor_emenda.dart';

/// Cria ([emenda] nula) ou edita o envelope. Devolve a emenda salva, ou null
/// se o usuário cancelou.
Future<EmendaDetalhe?> mostrarSheetEmenda(
  BuildContext context, {
  EmendaDetalhe? emenda,
  int? anoInicial,
}) => abrirSheetDemanda<EmendaDetalhe>(
  context,
  (_) => _SheetEmenda(emenda: emenda, anoInicial: anoInicial),
);

class _SheetEmenda extends ConsumerStatefulWidget {
  const _SheetEmenda({this.emenda, this.anoInicial});
  final EmendaDetalhe? emenda;
  final int? anoInicial;

  @override
  ConsumerState<_SheetEmenda> createState() => _State();
}

class _State extends ConsumerState<_SheetEmenda> {
  late final EmendaForm _f;
  late final _titulo = TextEditingController(text: _f.titulo);
  late final _ano = TextEditingController(text: '${_f.ano}');
  late final _numero = TextEditingController(text: _f.numeroOficial);
  late final _autor = TextEditingController(text: _f.autorNome);
  late final _funcao = TextEditingController(text: _f.funcaoOrcamentaria);
  late final _obs = TextEditingController(text: _f.observacoes);
  bool _enviando = false;
  bool _tentou = false;
  String? _erroServidor;

  bool get _edicao => widget.emenda != null;

  @override
  void initState() {
    super.initState();
    final e = widget.emenda;
    _f = e == null
        ? EmendaForm(ano: widget.anoInicial)
        : EmendaForm(
            ano: e.base.ano,
            esfera: e.base.esfera,
            tipo: e.base.tipo,
            titulo: e.base.titulo,
            valorTotal: e.base.valorTotal,
            numeroOficial: e.base.numeroOficial ?? '',
            autorNome: e.autorNome ?? '',
            funcaoOrcamentaria: e.funcaoOrcamentaria ?? '',
            observacoes: e.observacoes ?? '',
            tituloEditado: true,
          );
    _titulo.text = _f.titulo;
  }

  @override
  void dispose() {
    for (final c in [_titulo, _ano, _numero, _autor, _funcao, _obs]) {
      c.dispose();
    }
    super.dispose();
  }

  void _sugerirTitulo() {
    aplicarTituloSugerido(_f);
    _titulo.text = _f.titulo;
  }

  Future<void> _salvar() async {
    setState(() => _tentou = true);
    if (validarEmenda(_f).isNotEmpty) return;
    setState(() {
      _enviando = true;
      _erroServidor = null;
    });
    final ds = ref.read(emendasEnvelopesDsProvider);
    try {
      final corpo = corpoEmenda(_f);
      final salva = _edicao
          ? await ds.atualizar(widget.emenda!.id, corpo)
          : await ds.criar(corpo);
      if (mounted) Navigator.pop(context, salva);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erroServidor = e is ErroApi ? e.mensagem : mensagemAmigavel(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final erros = _tentou ? validarEmenda(_f) : const <String, String>{};
    const gap = SizedBox(height: 12);
    final mostrarFonte = _edicao || _f.esfera == 'federal';
    return DemandaSheetCorpo(
      titulo: _edicao ? 'Editar emenda' : 'Nova emenda',
      subtitulo: _edicao
          ? null
          : 'O envelope do ano: quanto há disponível para destinar.',
      children: [
        SegmentedButton<String>(
          segments: [
            for (final e in esferas)
              ButtonSegment(value: e, label: Text(rotuloEsfera[e]!)),
          ],
          selected: {_f.esfera},
          onSelectionChanged: (s) => setState(() => _f.esfera = s.first),
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ano,
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  _f.ano = int.tryParse(v) ?? 0;
                  setState(_sugerirTitulo);
                },
                decoration: InputDecoration(
                  labelText: 'Ano',
                  errorText: erros['ano'],
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                initialValue: _f.tipo,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final t in rotuloTipoEmenda.entries)
                    DropdownMenuItem(value: t.key, child: Text(t.value)),
                ],
                onChanged: (v) => setState(() {
                  _f.tipo = v ?? _f.tipo;
                  _sugerirTitulo();
                }),
              ),
            ),
          ],
        ),
        gap,
        TextField(
          controller: _titulo,
          maxLength: 255,
          onChanged: (v) {
            _f.titulo = v;
            _f.tituloEditado = true;
          },
          decoration: InputDecoration(
            labelText: 'Título *',
            errorText: erros['titulo'],
            border: const OutlineInputBorder(),
          ),
        ),
        CampoValorEmenda(
          valor: _f.valorTotal,
          aoMudar: (v) => _f.valorTotal = v,
          erro: erros['valorTotal'],
        ),
        gap,
        TextField(
          controller: _numero,
          maxLength: 40,
          onChanged: (v) => _f.numeroOficial = v,
          decoration: InputDecoration(
            labelText: 'Nº oficial',
            hintText: _f.esfera == 'federal'
                ? 'ex.: 202410010005'
                : 'nº na LOA',
            border: const OutlineInputBorder(),
          ),
        ),
        if (mostrarFonte) ...[
          TextField(
            controller: _autor,
            onChanged: (v) => _f.autorNome = v,
            decoration: const InputDecoration(
              labelText: 'Autor (como no Portal)',
              border: OutlineInputBorder(),
            ),
          ),
          gap,
          TextField(
            controller: _funcao,
            maxLength: 80,
            onChanged: (v) => _f.funcaoOrcamentaria = v,
            decoration: const InputDecoration(
              labelText: 'Função orçamentária',
              hintText: 'ex.: 10 - Saúde',
              border: OutlineInputBorder(),
            ),
          ),
        ],
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 5,
          onChanged: (v) => _f.observacoes = v,
          decoration: const InputDecoration(
            labelText: 'Observações',
            border: OutlineInputBorder(),
          ),
        ),
        if (_erroServidor != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _erroServidor!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 14),
        DemandaBotaoSheet(
          rotulo: _edicao ? 'Salvar alterações' : 'Criar emenda',
          carregando: _enviando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
