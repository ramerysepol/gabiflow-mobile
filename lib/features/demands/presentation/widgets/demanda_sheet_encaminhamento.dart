import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../../domain/acoes_massa.dart';
import '../providers/demanda_providers.dart';
import 'demanda_sheet_base.dart';
import 'seletores/erro_texto.dart';
import 'seletores/seletor_orgao.dart';
import 'seletores/seletor_responsavel.dart';

void _erro(BuildContext c, Object e) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(erroTexto(e))));

/// Atribuir responsável (busca por nome/e-mail, "Eu mesmo" no topo).
class DemandaSheetAtribuir extends ConsumerStatefulWidget {
  const DemandaSheetAtribuir({super.key, this.demanda, this.idsMassa})
    : assert(demanda != null || idsMassa != null);

  /// Demanda única (null no modo em massa).
  final DemandaDetalhe? demanda;

  /// Ids das demandas selecionadas (modo em massa): fecha com [ResumoAcaoMassa].
  final List<int>? idsMassa;

  @override
  ConsumerState<DemandaSheetAtribuir> createState() => _AtribuirState();
}

class _AtribuirState extends ConsumerState<DemandaSheetAtribuir> {
  late DemandaPessoa? _sel = widget.demanda?.responsavel;
  bool _salvando = false;
  String? _progresso;

  bool get _massa => widget.idsMassa != null;
  bool get _mudou => _massa || _sel?.id != widget.demanda?.responsavel?.id;

  Future<void> _atribuir() async {
    setState(() => _salvando = true);
    try {
      final ds = ref.read(demandaDataSourceProvider);
      if (_massa) {
        final r = await executarEmMassa(
          ids: widget.idsMassa!,
          acao: (id) => ds.atribuir(id, _sel?.id),
          aoProgresso: (f, t) {
            if (mounted) setState(() => _progresso = '$f de $t…');
          },
          erroTexto: mensagemAmigavel,
        );
        if (mounted) Navigator.pop(context, r);
        return;
      }
      await ds.atribuir(widget.demanda!.id, _sel?.id);
      if (!mounted) return;
      demandaAtualizada(ref, widget.demanda!.id);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      _erro(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final opcoes = ref.watch(demandaOpcoesProvider);
    return DemandaSheetCorpo(
      titulo: 'Atribuir responsável',
      subtitulo: _massa
          ? '${widget.idsMassa!.length} demandas selecionadas'
          : null,
      children: [
        opcoes.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(mensagemAmigavel(e)),
          data: (o) => SeletorResponsavel(
            responsaveis: o.responsaveis,
            selecionado: _sel,
            rotuloNenhum: 'Sem responsável',
            aoAlterar: (p) => setState(() => _sel = p),
          ),
        ),
        const SizedBox(height: 16),
        DemandaBotaoSheet(
          rotulo:
              _progresso ?? (_sel == null ? 'Remover responsável' : 'Atribuir'),
          icone: Icons.person_add_alt_1_outlined,
          carregando: _salvando,
          onPressed: _mudou ? _atribuir : null,
        ),
      ],
    );
  }
}

/// Encaminhar ao órgão (opcionalmente gerando ofício).
class DemandaSheetEncaminhar extends ConsumerStatefulWidget {
  const DemandaSheetEncaminhar({super.key, this.demanda, this.idsMassa})
    : assert(demanda != null || idsMassa != null);

  /// Demanda única (null no modo em massa).
  final DemandaDetalhe? demanda;

  /// Ids selecionados (modo em massa): fecha com [ResumoAcaoMassa].
  final List<int>? idsMassa;

  @override
  ConsumerState<DemandaSheetEncaminhar> createState() => _EncaminharState();
}

class _EncaminharState extends ConsumerState<DemandaSheetEncaminhar> {
  late DemandaOrgao? _orgao = widget.demanda?.orgao;
  DateTime? _prazo;
  bool _oficio = true;
  final _textoOficio = TextEditingController();
  bool _enviando = false;
  String? _progresso;

  bool get _massa => widget.idsMassa != null;

  @override
  void dispose() {
    _textoOficio.dispose();
    super.dispose();
  }

  Future<void> _escolherPrazo() async {
    final h = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: h.add(const Duration(days: 15)),
      firstDate: h,
      lastDate: h.add(const Duration(days: 365)),
    );
    if (d != null && mounted) setState(() => _prazo = d);
  }

  Future<void> _enviar() async {
    final o = _orgao;
    if (o == null || o.id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Escolha o órgão.')));
      return;
    }
    setState(() => _enviando = true);
    try {
      final ds = ref.read(demandaDataSourceProvider);
      Future<void> enviar(int id) => ds.encaminhar(
        id,
        orgaoId: o.id,
        prazoResposta: _prazo == null
            ? null
            : DateFormat('yyyy-MM-dd').format(_prazo!),
        gerarOficio: _oficio,
        textoOficio: _textoOficio.text,
      );
      if (_massa) {
        final r = await executarEmMassa(
          ids: widget.idsMassa!,
          acao: enviar,
          aoProgresso: (f, t) {
            if (mounted) setState(() => _progresso = '$f de $t…');
          },
          erroTexto: mensagemAmigavel,
        );
        if (mounted) Navigator.pop(context, r);
        return;
      }
      await enviar(widget.demanda!.id);
      if (!mounted) return;
      demandaAtualizada(ref, widget.demanda!.id);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      _erro(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orgaos =
        ref.watch(demandaOpcoesProvider).valueOrNull?.orgaos ?? const [];
    return DemandaSheetCorpo(
      titulo: 'Encaminhar ao órgão',
      subtitulo: _massa
          ? '${widget.idsMassa!.length} demandas selecionadas'
          : 'Registra o encaminhamento e acompanha a resposta',
      children: [
        SeletorOrgao(
          orgaos: orgaos,
          selecionado: _orgao,
          permitirNenhum: false,
          rotulo: 'Órgão',
          aoAlterar: (o) => setState(() => _orgao = o),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _escolherPrazo,
          icon: const Icon(Icons.event_outlined),
          label: Text(
            _prazo == null
                ? 'Prazo de resposta (opcional)'
                : 'Resposta até ${DateFormat('dd/MM/yyyy').format(_prazo!)}',
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Gerar ofício'),
          subtitle: const Text('Cria o ofício a partir da demanda'),
          value: _oficio,
          onChanged: (v) => setState(() => _oficio = v ?? false),
        ),
        if (_oficio) ...[
          TextField(
            controller: _textoOficio,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Texto do ofício (opcional)',
              helperText: 'Vazio = usa o modelo padrão do gabinete',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        DemandaBotaoSheet(
          rotulo: _progresso ?? 'Encaminhar',
          icone: Icons.send_rounded,
          carregando: _enviando,
          onPressed: _enviar,
        ),
      ],
    );
  }
}
