import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import '../providers/demanda_providers.dart';
import 'demanda_sheet_base.dart';
import 'demanda_tags_campo.dart';
import 'seletores/seletor_orgao.dart';
import 'seletores/seletor_responsavel.dart';

final _fmtApi = DateFormat('yyyy-MM-dd');
final _fmtTela = DateFormat('dd/MM/yyyy');

/// Editar a demanda (PATCH): texto, prioridade, canal, prazo, data de
/// solicitação, tags, órgão e responsável (este via `atribuir`).
class DemandaSheetEditar extends ConsumerStatefulWidget {
  const DemandaSheetEditar({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  ConsumerState<DemandaSheetEditar> createState() => _EditarState();
}

class _EditarState extends ConsumerState<DemandaSheetEditar> {
  late final _titulo = TextEditingController(text: widget.demanda.titulo);
  late final _descricao = TextEditingController(text: widget.demanda.descricao);
  late final _obs = TextEditingController(text: widget.demanda.observacoes);
  late String _prioridade = widget.demanda.prioridade;
  late String _canal = widget.demanda.canal;
  late DateTime? _prazo = parseData(widget.demanda.prazo);
  late DateTime? _solicitacao = parseData(widget.demanda.dataSolicitacao);
  late List<String> _tags = [...widget.demanda.tags];
  late DemandaOrgao? _orgao = widget.demanda.orgao;
  late DemandaPessoa? _responsavel = widget.demanda.responsavel;
  bool _salvando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _descricao.dispose();
    _obs.dispose();
    super.dispose();
  }

  Future<DateTime?> _data(DateTime? atual) {
    final h = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: atual ?? h,
      firstDate: DateTime(h.year - 5),
      lastDate: h.add(const Duration(days: 730)),
    );
  }

  String? _dia(DateTime? d) => d == null ? null : _fmtApi.format(d);

  Map<String, dynamic> _corpo() {
    final d = widget.demanda;
    final mesmasTags =
        _tags.length == d.tags.length && _tags.every(d.tags.contains);
    return {
      if (_titulo.text.trim() != d.titulo) 'titulo': _titulo.text.trim(),
      if (_descricao.text.trim() != d.descricao)
        'descricao': _descricao.text.trim(),
      if (_obs.text.trim() != (d.observacoes ?? ''))
        'observacoes': _obs.text.trim(),
      if (_prioridade != d.prioridade) 'prioridade': _prioridade,
      if (_canal != d.canal) 'canal': _canal,
      if (_prazo != null && _dia(_prazo) != (d.prazo ?? '').split('T').first)
        'prazo': _dia(_prazo),
      if (_solicitacao != null &&
          _dia(_solicitacao) != (d.dataSolicitacao ?? '').split('T').first)
        'dataSolicitacao': _dia(_solicitacao),
      if (!mesmasTags) 'tags': _tags,
      if (_orgao?.id != d.orgao?.id) ...{
        'orgaoId': _orgao?.id,
        'orgaoNome': _orgao?.nome,
      },
    };
  }

  Future<void> _salvar() async {
    if (_titulo.text.trim().length < 3) {
      _msg('O título precisa de pelo menos 3 caracteres.');
      return;
    }
    final d = widget.demanda;
    final corpo = _corpo();
    final mudouResp = _responsavel?.id != d.responsavel?.id;
    if (corpo.isEmpty && !mudouResp) {
      Navigator.pop(context);
      return;
    }
    setState(() => _salvando = true);
    try {
      final ds = ref.read(demandaDataSourceProvider);
      if (corpo.isNotEmpty) await ds.editar(d.id, corpo);
      if (mudouResp) await ds.atribuir(d.id, _responsavel?.id);
      if (!mounted) return;
      demandaAtualizada(ref, d.id);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      _msg(mensagemAmigavel(e));
    }
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Widget _campo(TextEditingController c, String rotulo, int min, int max) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          minLines: min,
          maxLines: max,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: rotulo,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  Widget _botaoData(
    String rotulo,
    DateTime? v,
    ValueChanged<DateTime> aoMudar,
  ) => OutlinedButton.icon(
    onPressed: () async {
      final r = await _data(v);
      if (r != null && mounted) aoMudar(r);
    },
    icon: const Icon(Icons.event_outlined),
    label: Text(v == null ? rotulo : '$rotulo: ${_fmtTela.format(v)}'),
  );

  @override
  Widget build(BuildContext context) {
    final o = ref.watch(demandaOpcoesProvider).valueOrNull;
    return DemandaSheetCorpo(
      titulo: 'Editar demanda',
      children: [
        _campo(_titulo, 'Título', 1, 2),
        _campo(_descricao, 'Descrição', 3, 6),
        _campo(_obs, 'Observações', 2, 4),
        Wrap(
          spacing: 8,
          children: [
            for (final p in DemandaVocab.prioridadeLista)
              ChoiceChip(
                label: Text(DemandaVocab.prioridade(p)),
                selected: _prioridade == p,
                onSelected: (_) => setState(() => _prioridade = p),
              ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: DemandaVocab.canalLista.contains(_canal)
              ? _canal
              : 'outro',
          decoration: const InputDecoration(
            labelText: 'Canal',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final c in DemandaVocab.canalLista)
              DropdownMenuItem(value: c, child: Text(DemandaVocab.canal(c))),
          ],
          onChanged: (v) => setState(() => _canal = v ?? _canal),
        ),
        const SizedBox(height: 12),
        _botaoData('Prazo', _prazo, (d) => setState(() => _prazo = d)),
        const SizedBox(height: 8),
        _botaoData(
          'Data da solicitação',
          _solicitacao,
          (d) => setState(() => _solicitacao = d),
        ),
        const SizedBox(height: 12),
        SeletorOrgao(
          orgaos: o?.orgaos ?? const [],
          selecionado: _orgao,
          aoAlterar: (v) => setState(() => _orgao = v),
        ),
        const SizedBox(height: 12),
        SeletorResponsavel(
          responsaveis: o?.responsaveis ?? const [],
          selecionado: _responsavel,
          rotuloNenhum: 'Sem responsável',
          aoAlterar: (p) => setState(() => _responsavel = p),
        ),
        const SizedBox(height: 12),
        DemandaTagsCampo(
          tags: _tags,
          aoAlterar: (t) => setState(() => _tags = t),
        ),
        const SizedBox(height: 16),
        DemandaBotaoSheet(
          rotulo: 'Salvar alterações',
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
