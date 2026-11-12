import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_input_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/models/agenda_status.dart';
import '../../data/models/agenda_tipos.dart';
import '../../domain/campos_opcionais.dart';
import '../../domain/config_recorrencia.dart';
import '../../domain/mensagens_erro_agenda.dart';
import '../../domain/parametros_novo_evento.dart';
import '../../domain/vinculos_evento.dart';
import '../providers/event_provider.dart';
import '../providers/eventos_vinculados_providers.dart';
import '../widgets/campos_evento.dart';
import '../widgets/campos_vinculo_evento.dart';
import '../widgets/participantes_form.dart';
import '../../domain/participantes_evento.dart';
import '../widgets/participante_autocomplete.dart';
import '../widgets/recorrencia_editor.dart';
import '../widgets/seletor_cor_evento.dart';

class EventFormPage extends ConsumerStatefulWidget {
  const EventFormPage({
    super.key,
    this.eventId,
    this.inicial = const ParametrosNovoEvento(),
  });

  final String? eventId;

  /// Vínculo, título e local já preenchidos (criação via query da rota).
  final ParametrosNovoEvento inicial;

  bool get isEdit => eventId != null;

  @override
  ConsumerState<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends ConsumerState<EventFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _tituloCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();

  DateTime? _startDate;
  TimeOfDay? _startTime;
  DateTime? _endDate;
  TimeOfDay? _endTime;
  String _type = 'reuniao';
  String _status = agendaStatusPadrao;
  String? _cor;
  bool _diaTodo = false;
  bool _privado = false;
  final List<ParticipanteForm> _participants = [];

  /// Participantes gravados (edição): só reenvia a lista se ela mudou
  /// (inclusive a confirmação de presença).
  List<ParticipanteForm> _participantesOriginais = const [];

  /// Vínculos atuais e gravados (envia só o que mudou; `null` desvincula).
  VinculoEvento? _municipe;
  VinculoEvento? _demanda;
  int? _municipeOriginalId;
  int? _demandaOriginalId;

  ConfigRecorrencia _recorrencia = const ConfigRecorrencia();

  /// RRULE gravada; so' e' reenviada se a pessoa mexer no seletor.
  String? _rruleOriginal;
  bool _recorrenciaMexida = false;

  /// Valores gravados dos campos opcionais, para saber o que foi esvaziado.
  Map<String, String?> _originais = const {};

  /// Na edicao os campos so' aparecem depois que o evento chega do servidor.
  bool _carregando = false;
  String? _erroAoCarregar;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      _carregarEvento();
    } else {
      _aplicarInicial(widget.inicial);
    }
  }

  void _aplicarInicial(ParametrosNovoEvento p) {
    if (p.titulo != null) _tituloCtrl.text = p.titulo!;
    if (p.local != null) _locationCtrl.text = p.local!;
    if (p.eleitorId != null) {
      _municipe = (
        id: p.eleitorId!,
        nome: p.eleitorNome ?? 'Munícipe #${p.eleitorId}',
      );
    }
    if (p.demandaId != null) {
      _demanda = (
        id: p.demandaId!,
        nome: p.demandaTitulo ?? 'Demanda #${p.demandaId}',
      );
    }
  }

  /// Preenche o formulario com o que esta' gravado. Sem isto a tela de edicao
  /// abria em branco e salvar apagava titulo, local e horario do compromisso.
  Future<void> _carregarEvento() async {
    setState(() {
      _carregando = true;
      _erroAoCarregar = null;
    });

    try {
      final e = await ref.read(eventDetailProvider(widget.eventId!).future);
      if (!mounted) return;

      _tituloCtrl.text = e.titulo;
      _descCtrl.text = e.descricao ?? '';
      _locationCtrl.text = e.location ?? '';
      _urlCtrl.text = e.urlEvento ?? '';
      _notasCtrl.text = e.notasInternas ?? '';

      _originais = {
        'descricao': e.descricao,
        'location': e.location,
        'url_evento': e.urlEvento,
        'notas_internas': e.notasInternas,
        'cor': corDeHex(e.cor) != null ? e.cor!.toLowerCase() : null,
      };

      final inicio = DateTime.tryParse(e.startDate)?.toLocal();
      final fim = e.endDate != null
          ? DateTime.tryParse(e.endDate!)?.toLocal()
          : null;

      setState(() {
        _type = agendaTipoDe(e.type).valor;
        _status = agendaStatusDe(e.status)?.valor ?? agendaStatusPadrao;
        _cor = corDeHex(e.cor) != null ? e.cor!.toLowerCase() : null;
        _diaTodo = e.diaTodo;
        _privado = e.privado;
        _municipeOriginalId = e.eleitorId;
        _demandaOriginalId = e.demandaId;
        _municipe = e.eleitorId == null
            ? null
            : (
                id: e.eleitorId!,
                nome: e.eleitorNome ?? 'Munícipe #${e.eleitorId}',
              );
        _demanda = e.demandaId == null
            ? null
            : (
                id: e.demandaId!,
                nome: e.demandaTitulo ?? 'Demanda #${e.demandaId}',
              );
        _rruleOriginal = e.recurrenceRule;
        _recorrencia = ConfigRecorrencia.deRrule(e.recurrenceRule);
        if (inicio != null) {
          _startDate = inicio;
          _startTime = TimeOfDay.fromDateTime(inicio);
        }
        if (fim != null) {
          _endDate = fim;
          _endTime = TimeOfDay.fromDateTime(fim);
        }
        _participants
          ..clear()
          // Participante da agenda e' nome livre, nao um eleitor cadastrado —
          // o id aqui e' o da propria linha em agenda_participantes.
          ..addAll(
            e.participants.map(
              (p) => ParticipanteForm(
                idServidor: p.id.isEmpty ? null : p.id,
                nome: p.nome,
                telefone: p.telefone,
                email: p.email,
                confirmado: p.confirmado,
              ),
            ),
          );
        _participantesOriginais = List.of(_participants);
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erroAoCarregar = 'Não foi possível carregar o compromisso';
      });
    }
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _urlCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool inicio}) async {
    final base = inicio ? _startDate : (_endDate ?? _startDate);
    final d = await showDatePicker(
      context: context,
      initialDate: base ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: (inicio ? _startTime : _endTime) ?? TimeOfDay.now(),
    );
    setState(() {
      if (inicio) {
        _startDate = d;
        _startTime = t;
      } else {
        _endDate = d;
        _endTime = t;
      }
    });
  }

  String _formatDateTime(DateTime? date, TimeOfDay? time) {
    if (date == null) return 'Selecionar';
    final dateStr = DateFormat('dd/MM/yyyy').format(date);
    if (time == null) return dateStr;
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$dateStr $h:$m';
  }

  DateTime _montar(DateTime date, TimeOfDay? time) => DateTime(
    date.year,
    date.month,
    date.day,
    time?.hour ?? 0,
    time?.minute ?? 0,
  );

  /// Instante em UTC com "Z": sem ele o servidor interpretaria a hora no
  /// fuso dele. E' o mesmo formato que o painel envia (toISOString).
  String _iso(DateTime date, TimeOfDay? time) =>
      _montar(date, time).toUtc().toIso8601String();

  void _aviso(String texto) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null) return _aviso('Selecione a data de início');
    // Fim antes do inicio so' aparecia como evento torto na agenda; o servidor
    // tambem recusa, mas avisar aqui evita a ida e volta.
    if (_endDate != null &&
        _montar(
          _endDate!,
          _endTime,
        ).isBefore(_montar(_startDate!, _startTime))) {
      return _aviso('O término não pode ser antes do início');
    }
    if (_recorrencia.fim == FimRecorrencia.data &&
        _recorrencia.repete &&
        _recorrencia.ate == null) {
      return _aviso('Escolha a data final da repetição');
    }

    HapticFeedback.mediumImpact();

    final body = <String, dynamic>{
      'titulo': _tituloCtrl.text.trim(),
      'start_date': _iso(_startDate!, _startTime),
      'agenda_tipo': _type,
      'status': _status,
      'dia_todo': _diaTodo,
      'privado': _privado,
      if (_endDate != null) 'end_date': _iso(_endDate!, _endTime),
      ...corpoCamposOpcionais(
        edicao: widget.isEdit,
        originais: _originais,
        atuais: {
          'descricao': _descCtrl.text,
          'location': _locationCtrl.text,
          'url_evento': _urlCtrl.text,
          'notas_internas': _notasCtrl.text,
          'cor': _cor,
        },
      ),
      ...corpoVinculosEvento(
        edicao: widget.isEdit,
        eleitorId: _municipe?.id,
        demandaId: _demanda?.id,
        eleitorIdOriginal: _municipeOriginalId,
        demandaIdOriginal: _demandaOriginalId,
      ),
    };
    // Na edição só manda a lista se ela mudou; cada participante existente
    // volta com o seu `id` para o servidor preservar a confirmação.
    if (widget.isEdit
        ? participantesFormMudaram(_participantesOriginais, _participants)
        : _participants.isNotEmpty) {
      body['participants'] = [for (final p in _participants) p.paraCorpo()];
    }
    // Campo ausente nao mexe na repeticao (preserva regras do Google que o
    // seletor nao sabe gerar); null remove.
    if (_recorrenciaMexida) {
      body['recurrence_rule'] = _recorrencia.paraRrule();
    }

    final result = await ref
        .read(eventFormProvider.notifier)
        .save(body, widget.eventId);

    if (!mounted) return;

    if (result != null) {
      ref.read(eventListProvider.notifier).refresh();
      for (final id in {_municipe?.id, _municipeOriginalId}.whereType<int>()) {
        ref.invalidate(eventosDoMunicipeProvider(id));
      }
      for (final id in {_demanda?.id, _demandaOriginalId}.whereType<int>()) {
        ref.invalidate(eventosDaDemandaProvider(id));
      }
      // Sem invalidar, a tela de detalhe volta com os valores em cache.
      if (widget.isEdit) ref.invalidate(eventDetailProvider(widget.eventId!));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit ? 'Evento atualizado!' : 'Evento criado!',
          ),
          backgroundColor: AppColors.successLight,
        ),
      );
      context.pop();
    } else {
      final err = ref.read(eventFormProvider).error ?? '';
      final msg = mensagemErroAgenda(err);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.dangerLight),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(eventFormProvider);
    final cs = Theme.of(context).colorScheme;

    // Chegar aqui sem permissao so' acontece por link direto ou por um item de
    // menu que ficou visivel; melhor explicar do que deixar salvar e tomar 403.
    final permissaoNecessaria = widget.isEdit
        ? Permissoes.agendaEditar
        : Permissoes.agendaCriar;
    if (!ref.watch(temPermissaoProvider(permissaoNecessaria))) {
      return const SemPermissao(titulo: 'Compromisso');
    }

    if (_carregando) {
      return Scaffold(
        appBar: AppBar(title: const Text('Editar Compromisso')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_erroAoCarregar != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Editar Compromisso')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 40, color: cs.error),
              const SizedBox(height: AppSpacing.sm),
              Text(_erroAoCarregar!),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: _carregarEvento,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Editar Compromisso' : 'Novo Compromisso'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              AppInputField(
                label: 'Título *',
                controller: _tituloCtrl,
                textInputAction: TextInputAction.next,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Título é obrigatório'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              CampoTipoEvento(
                valor: _type,
                aoMudar: (v) => setState(() => _type = v),
              ),
              const SizedBox(height: AppSpacing.md),
              CampoStatusEvento(
                valor: _status,
                aoMudar: (v) => setState(() => _status = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _diaTodo,
                onChanged: (v) => setState(() => _diaTodo = v),
                title: const Text('Dia todo'),
                subtitle: const Text('Ocupa o dia inteiro, sem horário'),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _privado,
                onChanged: (v) => setState(() => _privado = v),
                title: const Text('Privado'),
                subtitle: const Text('Não aparece na agenda pública'),
              ),
              const SizedBox(height: AppSpacing.sm),
              CampoDataHora(
                rotulo: 'Data e hora de início *',
                texto: _formatDateTime(_startDate, _startTime),
                vazio: _startDate == null,
                aoTocar: () => _pick(inicio: true),
              ),
              const SizedBox(height: AppSpacing.md),
              CampoDataHora(
                rotulo: 'Data e hora de fim (opcional)',
                texto: _formatDateTime(_endDate, _endTime),
                vazio: _endDate == null,
                aoTocar: () => _pick(inicio: false),
                aoLimpar: _endDate == null
                    ? null
                    : () => setState(() {
                        _endDate = null;
                        _endTime = null;
                      }),
              ),
              const SizedBox(height: AppSpacing.md),
              if (widget.isEdit && _rruleOriginal != null)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    'Este compromisso se repete: as alterações valem para a série inteira.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              RecorrenciaEditor(
                config: _recorrencia,
                aoMudar: (c) => setState(() {
                  _recorrencia = c;
                  _recorrenciaMexida = true;
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              CamposVinculoEvento(
                municipe: _municipe,
                demanda: _demanda,
                aoMudarMunicipe: (v) => setState(() => _municipe = v),
                aoMudarDemanda: (v) => setState(() => _demanda = v),
              ),
              AppInputField(
                label: 'Local',
                controller: _locationCtrl,
                prefixIcon: const Icon(Icons.place_rounded),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Link do evento',
                  hintText: 'https://…',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SeletorCorEvento(
                valor: _cor,
                aoMudar: (c) => setState(() => _cor = c),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _notasCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notas internas',
                  helperText: 'Só a equipe vê',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Participantes',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              ParticipanteAutocomplete(
                onSelected: (c) {
                  final novo = ParticipanteForm(
                    nome: c.nome,
                    telefone: c.telefone,
                    email: c.email,
                  );
                  if (!jaTemParticipante(
                    _participants.map((p) => p.identidade).toList(),
                    novo.identidade,
                  )) {
                    setState(() => _participants.add(novo));
                  }
                },
              ),
              ParticipantesForm(
                participantes: _participants,
                aoMudarConfirmado: (i, v) => setState(
                  () => _participants[i] = _participants[i].comConfirmado(v),
                ),
                aoRemover: (i) => setState(() => _participants.removeAt(i)),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: widget.isEdit ? 'Salvar alterações' : 'Criar evento',
                isLoading: formState.isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
