import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../constituents/presentation/providers/constituent_provider.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_vocab.dart';
import '../providers/demanda_providers.dart';
import '../widgets/demanda_saude_form.dart';
import '../widgets/demanda_nova_assistente.dart';
import '../widgets/demanda_nova_classificacao.dart';
import '../widgets/demanda_nova_extras.dart';
import '../widgets/demanda_prazo_card.dart';
import '../widgets/municipe_picker.dart';
import '../widgets/nova_demanda_form.dart';
import '../widgets/seletores/campo_seletor.dart';

/// Nova demanda com Assistente: cola o texto, a IA preenche, o atendente confirma.
class DemandaNovaPage extends ConsumerStatefulWidget {
  const DemandaNovaPage({
    super.key,
    this.eleitorId,
    this.conversationId,
    this.textoInicial,
  });

  final int? eleitorId;
  final int? conversationId;
  final String? textoInicial;

  @override
  ConsumerState<DemandaNovaPage> createState() => _DemandaNovaPageState();
}

class _DemandaNovaPageState extends ConsumerState<DemandaNovaPage> {
  final _form = GlobalKey<FormState>();
  late final _texto = TextEditingController(text: widget.textoInicial);
  late final _f = NovaDemandaForm(
    canalInicial: widget.conversationId != null ? 'whatsapp' : 'presencial',
  );
  bool _gerandoIa = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final id = widget.eleitorId;
    if (id != null) _carregarMunicipe(id);
  }

  @override
  void dispose() {
    _texto.dispose();
    _f.dispose();
    super.dispose();
  }

  void _aviso(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _carregarMunicipe(int id) async {
    try {
      final m = await ref
          .read(constituentDataSourceProvider)
          .getConstituentById('$id');
      if (mounted) setState(() => _f.municipe = m);
    } catch (_) {
      // Sem o munícipe pré-carregado o usuário escolhe manualmente.
    }
  }

  Future<void> _escolherMunicipe() async {
    final m = await escolherMunicipe(context);
    if (m != null && mounted) setState(() => _f.municipe = m);
  }

  Future<void> _preencherComIa() async {
    final temTexto = _texto.text.trim().isNotEmpty;
    if (!temTexto && widget.conversationId == null) {
      _aviso('Cole a mensagem ou descreva o pedido primeiro.');
      return;
    }
    setState(() => _gerandoIa = true);
    try {
      final s = await ref
          .read(demandaDataSourceProvider)
          .sugerirIa(
            texto: _texto.text,
            conversationId: widget.conversationId,
            eleitorId: _f.municipe != null
                ? int.tryParse(_f.municipe!.id)
                : null,
          );
      if (!mounted) return;
      setState(() => _f.aplicarSugestao(s));
    } catch (e) {
      if (mounted) _aviso(mensagemAmigavel(e));
    } finally {
      if (mounted) setState(() => _gerandoIa = false);
    }
  }

  Future<void> _escolherPrazo(DateTime inicial) async {
    final h = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: inicial.isBefore(h) ? h : inicial,
      firstDate: DateTime(h.year, h.month, h.day),
      lastDate: h.add(const Duration(days: 730)),
    );
    if (d != null && mounted) setState(() => _f.prazoManual = d);
  }

  Future<void> _escolherDataSolicitacao() async {
    final h = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _f.dataSolicitacao ?? h,
      firstDate: h.subtract(const Duration(days: 365 * 3)),
      lastDate: h,
    );
    if (d != null && mounted) setState(() => _f.dataSolicitacao = d);
  }

  Future<void> _salvar() async {
    if (_f.municipe == null) {
      _aviso('Escolha o munícipe da demanda.');
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _salvando = true);
    try {
      final corpo = _f.corpo(conversationId: widget.conversationId);
      final d = await ref.read(demandaDataSourceProvider).criar(corpo);
      if (!mounted) return;
      ref.read(demandaListaProvider.notifier).recarregar(silencioso: true);
      context.pushReplacement('/home/demands/${d.id}');
    } catch (e) {
      if (mounted) {
        setState(() => _salvando = false);
        _aviso(mensagemAmigavel(e));
      }
    }
  }

  InputDecoration _dec(String rotulo, String campo) => InputDecoration(
    label: Row(
      mainAxisSize: MainAxisSize.min,
      children: [Text(rotulo), if (_f.ia.contains(campo)) const IaBadge()],
    ),
    border: const OutlineInputBorder(),
  );

  @override
  Widget build(BuildContext context) {
    final opcoes = ref.watch(demandaOpcoesProvider).valueOrNull;
    final config =
        ref.watch(demandaConfigProvider).valueOrNull ?? const DemandaConfig();
    final prazo = _f.prazoManual ?? _f.prazoCalculado(config);
    final dias = prazo
        .difference(
          DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
        )
        .inDays;

    return Scaffold(
      appBar: AppBar(title: const Text('Nova demanda')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              DemandaNovaAssistente(
                texto: _texto,
                gerando: _gerandoIa,
                aoPreencher: _preencherComIa,
                comConversa: widget.conversationId != null,
              ),
              const SizedBox(height: AppSpacing.md),
              CampoSeletor(
                rotulo: 'Munícipe',
                placeholder: 'Toque para buscar o munícipe',
                valor: _f.municipe?.nome,
                aoTocar: _escolherMunicipe,
              ),
              const SizedBox(height: AppSpacing.md),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  for (final a in const ['geral', 'saude'])
                    ButtonSegment(
                      value: a,
                      icon: Icon(DemandaVocab.iconeArea(a), size: 18),
                      label: Text(DemandaVocab.area(a)),
                    ),
                ],
                selected: {_f.area},
                onSelectionChanged: (s) => setState(() {
                  _f.area = s.first;
                  _f.ia.remove('area');
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _f.titulo,
                textCapitalization: TextCapitalization.sentences,
                decoration: _dec('Título', 'titulo'),
                onChanged: (_) => _f.ia.remove('titulo'),
                validator: (v) =>
                    (v ?? '').trim().length < 3 ? 'Informe o título' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _f.descricao,
                minLines: 3,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: _dec('Descrição', 'descricao'),
                onChanged: (_) => _f.ia.remove('descricao'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Descreva o pedido' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              if (_f.area == 'saude') ...[
                DemandaSaudeForm(
                  controller: _f.saude,
                  especialidades: opcoes?.especialidades ?? const [],
                  unidadesSaude: opcoes?.unidadesSaude ?? const [],
                  nomeMunicipe: _f.municipe?.nome,
                  iaCampos: _f.ia,
                  aoAlterar: () => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              DemandaNovaClassificacao(
                prioridade: _f.prioridade,
                canal: _f.canal,
                iaCampos: _f.ia,
                aoPrioridade: (p) => setState(() {
                  _f.prioridade = p;
                  _f.ia.remove('prioridade');
                }),
                aoCanal: (c) => setState(() => _f.canal = c),
              ),
              const SizedBox(height: AppSpacing.md),
              DemandaNovaExtras(
                opcoes: opcoes,
                orgao: _f.orgao,
                responsavel: _f.responsavel,
                tags: _f.tags,
                observacoes: _f.observacoes,
                dataSolicitacao: _f.dataSolicitacao,
                iaCampos: _f.ia,
                aoOrgao: (o) => setState(() {
                  _f.orgao = o;
                  _f.ia.remove('orgao');
                }),
                aoResponsavel: (p) => setState(() => _f.responsavel = p),
                aoTags: (t) => setState(() {
                  _f.tags = t;
                  _f.ia.remove('tags');
                }),
                aoData: (d) => setState(() => _f.dataSolicitacao = d),
                aoEscolherData: _escolherDataSolicitacao,
              ),
              const SizedBox(height: AppSpacing.md),
              DemandaPrazoCard(
                prazo: prazo,
                dias: dias,
                manual: _f.prazoManual != null,
                aoAlterar: () => _escolherPrazo(prazo),
                aoRestaurar: () => setState(() => _f.prazoManual = null),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _salvando ? null : _salvar,
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(_salvando ? 'Salvando...' : 'Registrar demanda'),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
