import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/formatacao/data_hora.dart';
import '../../../data/models/constituent_model.dart';
import '../../../../agenda/domain/mensagens_erro_agenda.dart';
import '../../../../agenda/presentation/providers/eventos_vinculados_providers.dart';
import '../../../data/datasources/resposta_municipe.dart';
import '../../../domain/agendar_visita.dart';
import '../../providers/constituent_provider.dart';

/// Abre o agendamento da visita. Devolve true se o evento foi criado.
Future<bool> agendarVisita(
  BuildContext context,
  WidgetRef ref,
  ConstituentModel c,
) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AgendarVisitaSheet(municipe: c),
  );
  if (ok == true) {
    ref.invalidate(constituentInteracoesProvider(c.id));
    final id = int.tryParse(c.id);
    if (id != null) ref.invalidate(eventosDoMunicipeProvider(id));
  }
  return ok == true;
}

class AgendarVisitaSheet extends ConsumerStatefulWidget {
  const AgendarVisitaSheet({super.key, required this.municipe});
  final ConstituentModel municipe;

  @override
  ConsumerState<AgendarVisitaSheet> createState() => _AgendarVisitaSheetState();
}

class _AgendarVisitaSheetState extends ConsumerState<AgendarVisitaSheet> {
  late DateTime _inicio;
  late DateTime _fim;
  bool _salvando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final agora = DateTime.now();
    // Próxima hora cheia, como ponto de partida editável.
    _inicio = DateTime(agora.year, agora.month, agora.day, agora.hour + 1);
    _fim = fimPadraoVisita(_inicio);
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _inicio,
      firstDate: DateTime(hoje.year, hoje.month, hoje.day),
      lastDate: DateTime(hoje.year + 3),
      locale: const Locale('pt', 'BR'),
      helpText: 'Data da visita',
    );
    if (d == null) return;
    setState(() {
      _inicio = DateTime(d.year, d.month, d.day, _inicio.hour, _inicio.minute);
      _fim = DateTime(d.year, d.month, d.day, _fim.hour, _fim.minute);
    });
  }

  Future<void> _escolherHora({required bool inicio}) async {
    final base = inicio ? _inicio : _fim;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
      helpText: inicio ? 'Início da visita' : 'Fim da visita',
    );
    if (t == null) return;
    setState(() {
      final novo = DateTime(base.year, base.month, base.day, t.hour, t.minute);
      if (inicio) {
        _inicio = novo;
        if (!_fim.isAfter(_inicio)) _fim = fimPadraoVisita(_inicio);
      } else {
        _fim = novo;
      }
    });
  }

  Future<void> _salvar() async {
    if (!_fim.isAfter(_inicio)) {
      setState(() => _erro = 'O fim precisa ser depois do início.');
      return;
    }
    final m = widget.municipe;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await ref
          .read(municipeAcoesDataSourceProvider)
          .criarEvento(
            montarEventoVisita(
              eleitorId: int.tryParse(m.id),
              nome: m.nome,
              inicio: _inicio,
              fim: _fim,
              cidade: m.cidade,
              telefone: m.telefone,
              email: m.email,
            ),
          );
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = e is MunicipeApiErro && e.code != null
              ? mensagemErroAgenda('${e.code}: ${e.mensagem}')
              : mensagemAmigavelMunicipe(e);
        });
      }
      return;
    }

    // Evento criado. O registro no histórico é complementar: se faltar
    // permissão ou falhar, a visita continua agendada.
    var historicoOk = true;
    if (ref.read(temPermissaoProvider(Permissoes.interacoesCriar))) {
      try {
        await ref
            .read(constituentDataSourceProvider)
            .createInteracao(m.id, montarInteracaoVisita(m.nome, _inicio));
      } catch (_) {
        historicoOk = false;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          historicoOk
              ? 'Visita agendada com sucesso. O evento foi registrado na agenda.'
              : 'Visita agendada, mas não foi possível registrar no histórico.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final m = widget.municipe;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Agendar visita',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(tituloVisita(m.nome), style: tt.bodyMedium),
          if ((m.cidade ?? '').isNotEmpty)
            Text('Local: ${m.cidade}', style: tt.bodySmall),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: const Text('Data'),
            subtitle: Text(formatarData(_inicio)),
            onTap: _escolherData,
          ),
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule_rounded),
                  title: const Text('Início'),
                  subtitle: Text(_hora(_inicio)),
                  onTap: () => _escolherHora(inicio: true),
                ),
              ),
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fim'),
                  subtitle: Text(_hora(_fim)),
                  onTap: () => _escolherHora(inicio: false),
                ),
              ),
            ],
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Agendar'),
            ),
          ),
        ],
      ),
    );
  }

  String _hora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
