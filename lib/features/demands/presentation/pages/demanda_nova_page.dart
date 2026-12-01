import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../constituents/presentation/providers/constituent_provider.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_vocab.dart';
import '../../domain/nova_logica.dart';
import '../providers/demanda_providers.dart';
import '../widgets/demanda_saude_form.dart';
import '../widgets/demanda_nova_classificacao.dart';
import '../widgets/demanda_nova_extras.dart';
import '../../../../core/widgets/linha_recolhivel.dart';
import '../widgets/demanda_prazo_card.dart';
import '../widgets/municipe_picker.dart';
import '../widgets/nova_demanda_form.dart';
import '../widgets/seletores/campo_seletor.dart';

/// Nova demanda: munícipe, "O que o munícipe precisa?" (com "Preencher com
/// IA"), tipo e título; o resto fica recolhido em "Mais detalhes".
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
  late final _f = NovaDemandaForm(
    canalInicial: widget.conversationId != null ? 'whatsapp' : 'presencial',
  );
  bool _gerandoIa = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    // O texto vindo do chat entra no campo único do pedido.
    final inicial = widget.textoInicial?.trim() ?? '';
    if (inicial.isNotEmpty) _f.descricao.text = inicial;
    final id = widget.eleitorId;
    if (id != null) _carregarMunicipe(id);
  }

  @override
  void dispose() {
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
    } catch (e) {
      // Sem o munícipe pré-carregado o usuário escolhe manualmente, mas
      // precisa saber por que o campo veio vazio.
      if (mounted) {
        _aviso('Não foi possível carregar o munícipe: ${mensagemAmigavel(e)}');
      }
    }
  }

  Future<void> _escolherMunicipe() async {
    final m = await escolherMunicipe(context);
    if (m != null && mounted) setState(() => _f.municipe = m);
  }

  Future<void> _preencherComIa() async {
    final temTexto = _f.descricao.text.trim().isNotEmpty;
    if (!temTexto && widget.conversationId == null) {
      _aviso('Descreva o pedido primeiro.');
      return;
    }
    setState(() => _gerandoIa = true);
    try {
      final s = await ref
          .read(demandaDataSourceProvider)
          .sugerirIa(
            texto: _f.descricao.text,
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
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    CampoSeletor(
                      rotulo: 'Munícipe',
                      placeholder: 'Toque para buscar o munícipe',
                      valor: _f.municipe?.nome,
                      aoTocar: _escolherMunicipe,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _pedido(),
                    const SizedBox(height: AppSpacing.md),
                    _tipo(),
                    const SizedBox(height: AppSpacing.md),
                    _titulo(),
                    const SizedBox(height: AppSpacing.md),
                    _maisDetalhes(opcoes, prazo, dias),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
            _rodape(),
          ],
        ),
      ),
    );
  }

  /// Campo único do pedido (é a descrição) com "Preencher com IA".
  Widget _pedido() {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _f.descricao,
          minLines: 5,
          maxLines: 10,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            label: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'O que o munícipe precisa?'),
                  if (_f.ia.contains('descricao'))
                    const WidgetSpan(child: IaBadge()),
                ],
              ),
            ),
            alignLabelWithHint: true,
            hintText: widget.conversationId != null
                ? 'Descreva o pedido ou deixe vazio e use a conversa do WhatsApp'
                : 'Cole a mensagem ou descreva o pedido do munícipe',
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => _f.ia.remove('descricao'),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Descreva o pedido' : null,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: _gerandoIa ? null : _preencherComIa,
              icon: _gerandoIa
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(_gerandoIa ? 'Analisando...' : 'Preencher com IA'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sugere título, tipo e órgão a partir do texto.',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tipo() => SegmentedButton<String>(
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
  );

  Widget _titulo() => TextFormField(
    controller: _f.titulo,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      label: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Título'),
            if (_f.ia.contains('titulo'))
              const WidgetSpan(child: IaBadge(texto: 'sugerido pela IA')),
          ],
        ),
      ),
      border: const OutlineInputBorder(),
    ),
    onChanged: (_) => _f.ia.remove('titulo'),
    validator: (v) => (v ?? '').trim().length < 3 ? 'Informe o título' : null,
  );

  /// Padrões recolhidos: saúde (quando for o caso), prioridade, canal, órgão,
  /// responsável, tags, observações, data e prazo.
  Widget _maisDetalhes(DemandaOpcoes? opcoes, DateTime prazo, int dias) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      clipBehavior: Clip.antiAlias,
      child: LinhaRecolhivel(
        titulo: 'Mais detalhes',
        resumo: resumoMaisDetalhes(
          prioridade: _f.prioridade,
          canal: _f.canal,
          orgao: _f.orgao,
          responsavel: _f.responsavel,
          prazoManual: _f.prazoManual,
          saude: _f.area == 'saude',
          tipoPedido: _f.saude.tipoPedido,
          urgencia: _f.saude.urgencia,
        ),
        filhos: [
          const SizedBox(height: 4),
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
        ],
      ),
    );
  }

  /// Botão fixo "Criar demanda", fora da rolagem.
  Widget _rodape() => Material(
    color: Theme.of(context).colorScheme.surface,
    elevation: 3,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton.icon(
          onPressed: _salvando ? null : _salvar,
          icon: _salvando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_rounded),
          label: Text(_salvando ? 'Salvando...' : 'Criar demanda'),
        ),
      ),
    ),
  );
}
