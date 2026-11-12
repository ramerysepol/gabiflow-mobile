import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/google_agenda_datasource.dart';
import '../providers/event_provider.dart';
import '../widgets/seletor_cor_evento.dart';

/// Configuracao do Google Calendar (painel: /dashboard/agenda/configuracao):
/// conta conectada, calendario sincronizado e desconexao.
class GoogleConfiguracaoPage extends ConsumerStatefulWidget {
  const GoogleConfiguracaoPage({super.key});

  @override
  ConsumerState<GoogleConfiguracaoPage> createState() =>
      _GoogleConfiguracaoPageState();
}

class _GoogleConfiguracaoPageState
    extends ConsumerState<GoogleConfiguracaoPage> {
  String? _trocando;
  bool _desconectando = false;
  bool _conectando = false;

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  String _erro(Object e) {
    final t = e.toString().replaceFirst('Exception: ', '');
    if (t.contains('403')) return 'Você não tem permissão para esta ação.';
    return t.length > 140 ? 'Não foi possível concluir agora.' : t;
  }

  Future<void> _atualizar() async {
    ref.invalidate(googleAgendaStatusProvider);
    ref.invalidate(googleCalendariosProvider);
    await ref.read(eventListProvider.notifier).refresh();
  }

  Future<void> _conectar() async {
    setState(() => _conectando = true);
    try {
      final url = await ref.read(googleAgendaDatasourceProvider).authUrl();
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      _aviso(
        'Conclua a autorização no navegador e volte — depois puxe para atualizar.',
      );
    } catch (e) {
      _aviso(_erro(e));
    } finally {
      if (mounted) setState(() => _conectando = false);
    }
  }

  Future<void> _selecionar(CalendarioGoogle c) async {
    if (c.selecionado || _trocando != null) return;
    setState(() => _trocando = c.id);
    try {
      final n = await ref
          .read(googleAgendaDatasourceProvider)
          .selecionarCalendario(c);
      await _atualizar();
      _aviso('"${c.nome}" selecionado. $n evento(s) importado(s).');
    } catch (e) {
      _aviso('Falha ao trocar calendário: ${_erro(e)}');
    } finally {
      if (mounted) setState(() => _trocando = null);
    }
  }

  Future<void> _desconectar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desconectar o Google Calendar?'),
        content: const Text(
          'Os eventos já sincronizados continuam no sistema, mas os novos não serão enviados ao Google.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Desconectar',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _desconectando = true);
    try {
      await ref.read(googleAgendaDatasourceProvider).desconectar();
      await _atualizar();
      _aviso('Desconectado do Google Calendar.');
    } catch (e) {
      _aviso(_erro(e));
    } finally {
      if (mounted) setState(() => _desconectando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.agendaVer))) {
      return const SemPermissao(titulo: 'Google Calendar');
    }
    final podeGerir = ref.watch(temPermissaoProvider(Permissoes.agendaCriar));
    final status = ref.watch(googleAgendaStatusProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Google Calendar')),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            status.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) =>
                  const Text('Não foi possível ler o status do Google.'),
              data: (s) => s.conectado
                  ? _Conectado(
                      status: s,
                      podeGerir: podeGerir,
                      desconectando: _desconectando,
                      aoDesconectar: _desconectar,
                      trocando: _trocando,
                      aoSelecionar: _selecionar,
                    )
                  : _Desconectado(
                      podeGerir: podeGerir,
                      conectando: _conectando,
                      aoConectar: _conectar,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Desconectado extends StatelessWidget {
  const _Desconectado({
    required this.podeGerir,
    required this.conectando,
    required this.aoConectar,
  });

  final bool podeGerir;
  final bool conectando;
  final VoidCallback aoConectar;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A agenda do gabinete ainda não está conectada. Ao conectar, você '
              'escolhe qual calendário da conta Google usar e os eventos são '
              'sincronizados nos dois sentidos.',
            ),
            if (podeGerir) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: conectando ? null : aoConectar,
                icon: const Icon(Icons.calendar_month_rounded),
                label: const Text('Conectar Google Calendar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Conectado extends ConsumerWidget {
  const _Conectado({
    required this.status,
    required this.podeGerir,
    required this.desconectando,
    required this.aoDesconectar,
    required this.trocando,
    required this.aoSelecionar,
  });

  final GoogleAgendaStatus status;
  final bool podeGerir;
  final bool desconectando;
  final VoidCallback aoDesconectar;
  final String? trocando;
  final void Function(CalendarioGoogle) aoSelecionar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    final calendarios = ref.watch(googleCalendariosProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF16A34A),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Conta Google conectada',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Calendário ativo: ${status.calendario ?? '—'}'),
                if (status.conectadoEm != null)
                  Text(
                    'Conectado em ${fmt.format(status.conectadoEm!.toLocal())}',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                if (status.ultimaSync != null)
                  Text(
                    'Última sincronização: ${fmt.format(status.ultimaSync!.toLocal())}',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                if (status.erroSync != null)
                  Text(
                    'Último erro: ${status.erroSync}',
                    style: TextStyle(fontSize: 12, color: cs.error),
                  ),
                if (podeGerir) ...[
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: desconectando ? null : aoDesconectar,
                    icon: desconectando
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.link_off_rounded),
                    label: const Text('Desconectar'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Calendário sincronizado',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        calendarios.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Não foi possível listar os calendários.'),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(googleCalendariosProvider),
                  child: const Text('Tentar de novo'),
                ),
              ],
            ),
          ),
          data: (lista) => Card(
            child: Column(
              children: [
                for (final c in lista)
                  ListTile(
                    leading: CircleAvatar(
                      radius: 10,
                      backgroundColor: corDeHex(c.corHex) ?? cs.primary,
                    ),
                    title: Text(c.nome),
                    subtitle: Text(
                      [
                        if (c.principal) 'Principal',
                        c.proprio ? 'Seu' : 'Compartilhado',
                        if (!c.podeEscrever) 'Somente leitura',
                      ].join(' · '),
                    ),
                    trailing: trocando == c.id
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : (c.selecionado
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: Color(0xFF16A34A),
                                )
                              : null),
                    onTap: podeGerir && !c.selecionado
                        ? () => aoSelecionar(c)
                        : null,
                  ),
              ],
            ),
          ),
        ),
        if (podeGerir)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Ao trocar de calendário, os eventos dele são importados para a agenda.',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}
