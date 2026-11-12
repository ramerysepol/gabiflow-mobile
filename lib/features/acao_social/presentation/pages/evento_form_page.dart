import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../data/models/acao_social_models.dart';
import '../../data/models/gestao_models.dart';
import '../../domain/acao_social_permissoes.dart';
import '../../domain/evento_formulario.dart';
import '../providers/acao_social_providers.dart';
import '../providers/gestao_providers.dart';
import '../widgets/acao_social_widgets.dart';
import '../widgets/vagas_editor.dart';

/// Criar ou editar evento (EventCreator / dialogo de edicao do EventList).
/// [eventoId] nulo = novo. Criar exige expresso_saude:create, editar
/// expresso_saude:edit, e as duas a permissao de configuracao.
class EventoFormPage extends ConsumerWidget {
  const EventoFormPage({super.key, this.eventoId});

  final String? eventoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editando = eventoId != null;
    final pode =
        ref.watch(
          temPermissaoProvider(PermissoesAcaoSocialConfig.configurar),
        ) &&
        ref.watch(
          temPermissaoProvider(
            editando ? Permissoes.acaoSocialEditar : Permissoes.acaoSocialCriar,
          ),
        );
    if (!pode) return const SemPermissao(titulo: 'Evento');

    final catalogo = ref.watch(catalogoAtivasProvider);
    final evento = editando
        ? ref.watch(eventoAcaoSocialProvider(eventoId!))
        : null;
    final qr = editando ? ref.watch(qrConfigEventoProvider(eventoId!)) : null;

    final erro = catalogo.error ?? evento?.error ?? qr?.error;
    final carregando =
        catalogo.isLoading ||
        (evento?.isLoading ?? false) ||
        (qr?.isLoading ?? false);
    if (erro != null) {
      return Scaffold(
        appBar: AppBar(title: Text(editando ? 'Editar evento' : 'Novo evento')),
        body: AppEmptyState(
          title: 'Não foi possível carregar',
          subtitle: mensagemErroAcaoSocial(erro),
          actionLabel: 'Tentar novamente',
          onAction: () {
            ref.invalidate(catalogoAtivasProvider);
            if (editando) {
              ref.invalidate(eventoAcaoSocialProvider(eventoId!));
              ref.invalidate(qrConfigEventoProvider(eventoId!));
            }
          },
        ),
      );
    }
    if (carregando) {
      return Scaffold(
        appBar: AppBar(title: Text(editando ? 'Editar evento' : 'Novo evento')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return _Formulario(
      catalogo: catalogo.value ?? const [],
      evento: evento?.value,
      qr: qr?.value,
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.catalogo, this.evento, this.qr});

  final List<EspecialidadeCatalogo> catalogo;
  final EventoAcaoSocial? evento;
  final EventoQrConfig? qr;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  bool get _edicao => widget.evento != null;
  final _chave = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.evento?.nome ?? '');
  late final _tag = TextEditingController(text: widget.evento?.tag ?? '');
  late final _descricao = TextEditingController(
    text: widget.evento?.descricao ?? '',
  );
  late final _local = TextEditingController(
    text: widget.evento?.localEvento ?? '',
  );
  late final _validade = TextEditingController(text: _edicao ? '' : '7');
  late final _maxUso = TextEditingController(
    text: (widget.qr?.maxUso ?? 0) > 0 ? '${widget.qr!.maxUso}' : '',
  );
  final Map<String, TextEditingController> _vagas = {};
  late final List<LinhaVaga> _linhas;
  DateTime? _data;
  bool _dataAlterada = false;
  bool _tagManual = false;
  String? _template;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _data = widget.evento?.dataEvento;
    _template = widget.qr?.templateMeta;
    final doEvento = {
      for (final e in widget.evento?.especialidades ?? <EspecialidadeEvento>[])
        e.slug: e,
    };
    final linhas = <LinhaVaga>[
      for (final c in widget.catalogo)
        LinhaVaga(
          slug: c.slug,
          nome: c.nome,
          categoria: c.categoria,
          utilizadas: doEvento[c.slug]?.vagasUtilizadas ?? 0,
        ),
    ];
    // Especialidade do evento que saiu do catalogo continua editavel.
    for (final e in doEvento.values) {
      if (!linhas.any((l) => l.slug == e.slug)) {
        linhas.add(
          LinhaVaga(
            slug: e.slug,
            nome: e.nome,
            categoria: 'outros',
            utilizadas: e.vagasUtilizadas,
          ),
        );
      }
    }
    _linhas = linhas;
    for (final l in linhas) {
      final v = doEvento[l.slug]?.totalVagas ?? 0;
      _vagas[l.slug] = TextEditingController(text: v > 0 ? '$v' : '');
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nome,
      _tag,
      _descricao,
      _local,
      _validade,
      _maxUso,
      ..._vagas.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  EventoFormulario _montar(List<TemplateMeta> templates) {
    final idioma = templates
        .where((t) => t.nome == _template)
        .firstOrNull
        ?.idioma;
    return EventoFormulario(
      nome: _nome.text,
      tag: _tag.text,
      descricao: _descricao.text,
      dataEvento: _edicao && !_dataAlterada ? null : _data,
      local: _local.text,
      validadeDias: int.tryParse(_validade.text.trim()),
      maxUso: int.tryParse(_maxUso.text.trim()),
      vagas: {
        for (final l in _linhas)
          if (_vagas[l.slug]!.text.trim().isNotEmpty || _edicao)
            l.slug: int.tryParse(_vagas[l.slug]!.text.trim()) ?? 0,
      },
      templateMeta: _template,
      templateIdioma: idioma,
    );
  }

  Future<void> _salvar() async {
    final templates = ref.read(templatesMetaProvider).valueOrNull ?? const [];
    final form = _montar(templates);
    final msg = form.validar(criacao: !_edicao);
    final m = ScaffoldMessenger.of(context);
    if (msg != null) {
      m.showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    setState(() => _salvando = true);
    try {
      final ds = ref.read(acaoSocialGestaoDataSourceProvider);
      if (_edicao) {
        await ds.atualizarEvento(widget.evento!.id, form.paraEdicao());
      } else {
        await ds.criarEvento(form.paraCriacao());
      }
      invalidarEventosWidget(ref, widget.evento?.id);
      if (!mounted) return;
      m.showSnackBar(
        SnackBar(
          content: Text(_edicao ? 'Evento atualizado.' : 'Evento criado.'),
        ),
      );
      context.pop(true);
    } catch (e) {
      m.showSnackBar(SnackBar(content: Text(mensagemErroAcaoSocial(e))));
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _escolherData() async {
    final agora = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _data ?? agora,
      firstDate: DateTime(agora.year - 2),
      lastDate: DateTime(agora.year + 5),
    );
    if (d == null) return;
    setState(() {
      _data = d;
      _dataAlterada = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final templates =
        ref.watch(templatesMetaProvider).valueOrNull ?? const <TemplateMeta>[];
    final nomesTemplates = {for (final t in templates) t.nome};
    final opcoesTemplate = [
      ...templates.map((t) => t.nome),
      if (_template != null && !nomesTemplates.contains(_template)) _template!,
    ];

    Widget secao(String titulo) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Text(
        titulo.toUpperCase(),
        style: tt.labelMedium?.copyWith(
          color: corAcaoSocial,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(_edicao ? 'Editar evento' : 'Novo evento')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton(
            onPressed: _salvando ? null : _salvar,
            child: _salvando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_edicao ? 'Salvar alterações' : 'Criar evento'),
          ),
        ),
      ),
      body: Form(
        key: _chave,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          children: [
            secao('Dados do evento'),
            TextField(
              controller: _nome,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nome do evento *'),
              onChanged: (v) {
                if (!_edicao && !_tagManual) _tag.text = slugTagEvento(v);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _tag,
              readOnly: _edicao,
              decoration: InputDecoration(
                labelText: 'Tag (identificador)',
                helperText: _edicao
                    ? 'A tag não pode ser alterada.'
                    : 'Letras, números e hífen. Marca os cadastrados do evento.',
              ),
              onChanged: (v) {
                _tagManual = true;
                final s = slugTagEvento(v);
                if (s != v) {
                  _tag.value = TextEditingValue(
                    text: s,
                    selection: TextSelection.collapsed(offset: s.length),
                  );
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _descricao,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Descrição'),
            ),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: _escolherData,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Data do evento',
                  suffixIcon: Icon(Icons.event_rounded),
                ),
                child: Text(_data == null ? 'Selecionar' : formatarData(_data)),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _local,
              decoration: const InputDecoration(
                labelText: 'Local do evento',
                hintText: 'Ex: Centro Comunitário Norte',
              ),
            ),
            secao('QR Code de cadastro'),
            if (widget.qr?.expiraEm != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  'Validade atual: ${formatarData(widget.qr!.expiraEm)} '
                  '(${widget.qr!.expirado ? 'expirado' : 'vigente'})',
                  style: tt.bodySmall,
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _validade,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _edicao
                          ? 'Renovar validade (dias)'
                          : 'Validade (dias)',
                      helperText: _edicao
                          ? 'Vazio = não alterar'
                          : '0 = sem limite de tempo',
                      helperMaxLines: 2,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _maxUso,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Limite de cadastros',
                      helperText: 'Vazio ou 0 = sem limite',
                      helperMaxLines: 2,
                    ),
                  ),
                ),
              ],
            ),
            secao('Vagas por especialidade'),
            Text(
              _edicao
                  ? 'Ajuste as vagas. 0 desativa a especialidade no evento.'
                  : 'Informe as vagas. Deixe vazio nas que não estarão disponíveis.',
              style: tt.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            VagasEditor(linhas: _linhas, controllers: _vagas),
            if (opcoesTemplate.isNotEmpty) ...[
              secao('Template WhatsApp ao concluir cadastro'),
              DropdownButtonFormField<String?>(
                initialValue: _template,
                isExpanded: true,
                decoration: const InputDecoration(
                  helperText:
                      '{{1}} = nome do destinatário. Só templates com 0 ou 1 variável.',
                  helperMaxLines: 2,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Não enviar template'),
                  ),
                  for (final n in opcoesTemplate)
                    DropdownMenuItem(value: n, child: Text(n)),
                ],
                onChanged: (v) => setState(() => _template = v),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
