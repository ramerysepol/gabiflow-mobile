import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../providers/event_provider.dart';

/// Card do Google Calendar no topo da Agenda: mostra o status da conexão,
/// permite conectar (OAuth no navegador) e sincronizar manualmente.
/// A sincronização em si é do servidor (bidirecional) — o app só aciona.
class GoogleCalendarCard extends ConsumerStatefulWidget {
  const GoogleCalendarCard({super.key});

  @override
  ConsumerState<GoogleCalendarCard> createState() => _GoogleCalendarCardState();
}

class _GoogleCalendarCardState extends ConsumerState<GoogleCalendarCard> {
  bool _sincronizando = false;
  bool _conectando = false;

  /// Nunca mostrar exceção crua pro atendente: traduz as falhas mais comuns
  /// em orientação (a principal: integração não configurada no gabinete).
  String _mensagemAmigavel(Object e) {
    final s = e.toString().toLowerCase();
    // O servidor mandou o motivo real (last_sync_error): mostrar e' melhor
    // que qualquer traducao — "invalid_grant" leva direto ao reconectar.
    if (s.contains('sync falhou:')) {
      final motivo = e.toString().split('sync falhou:').last.trim();
      if (motivo.contains('invalid_grant') ||
          motivo.contains('unauthorized') ||
          motivo.contains('401')) {
        return 'A autorização do Google expirou. Reconecte a agenda no '
            'painel (Configurações → Agenda → Google Calendar).';
      }
      if (motivo.toLowerCase().contains('quota') ||
          motivo.toLowerCase().contains('rate limit')) {
        return 'O Google limitou temporariamente as sincronizações. '
            'Aguarde um minuto e tente de novo — seus compromissos já '
            'salvos continuam disponíveis.';
      }
      return 'O Google recusou a sincronização: $motivo';
    }
    if (s.contains('500') ||
        s.contains('erro interno') ||
        s.contains('internal') ||
        s.contains('nao retornou')) {
      return 'A agenda Google ainda não está configurada para este gabinete. '
          'Peça ao administrador para configurar a integração no painel '
          '(Configurações → Agenda → Google Calendar).';
    }
    if (s.contains('403') || s.contains('permiss')) {
      return 'Você não tem permissão para conectar o Google Calendar.';
    }
    if (s.contains('socket') ||
        s.contains('connection') ||
        s.contains('timeout')) {
      return 'Sem conexão com o servidor agora. Tente novamente em instantes.';
    }
    return 'Não foi possível concluir agora. Tente novamente em instantes.';
  }

  Future<void> _conectar() async {
    setState(() => _conectando = true);
    try {
      final url = await ref.read(googleAgendaDatasourceProvider).authUrl();
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Conclua a autorização no navegador e volte — depois puxe para atualizar.',
            ),
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_mensagemAmigavel(e)),
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _conectando = false);
    }
  }

  Future<void> _sincronizar() async {
    setState(() => _sincronizando = true);
    try {
      await ref.read(googleAgendaDatasourceProvider).sincronizar();
      ref.invalidate(googleAgendaStatusProvider);
      await ref.read(eventListProvider.notifier).refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agenda sincronizada com o Google.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_mensagemAmigavel(e)),
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(googleAgendaStatusProvider);
    final cs = Theme.of(context).colorScheme;
    // Conectar e sincronizar exigem schedule:create no servidor (as mesmas
    // rotas do painel); quem so' consulta ve o status, sem os botoes.
    final podeGerir = ref.watch(temPermissaoProvider(Permissoes.agendaCriar));

    return status.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (s) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          0,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: s.conectado
                ? const Color(0xFF4285F4).withValues(alpha: 0.08)
                : cs.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: s.conectado
                  ? const Color(0xFF4285F4).withValues(alpha: 0.35)
                  : cs.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(
                s.conectado
                    ? Icons.cloud_done_rounded
                    : Icons.cloud_off_rounded,
                size: 20,
                color: s.conectado ? const Color(0xFF4285F4) : cs.outline,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.conectado
                          ? 'Google Calendar conectado'
                          : 'Google Calendar',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      s.conectado
                          ? (s.erroSync != null
                                ? 'Erro na última sync: ${s.erroSync}'
                                : s.ultimaSync != null
                                ? 'Sync: ${DateFormat('dd/MM HH:mm').format(s.ultimaSync!.toLocal())}'
                                : 'Conectado — sincronize agora')
                          : 'Veja seus compromissos do Google aqui',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: s.erroSync != null
                            ? cs.error
                            : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Configurar Google Calendar',
                visualDensity: VisualDensity.compact,
                onPressed: () => context.push('/home/agenda/configuracao'),
                icon: Icon(
                  Icons.settings_rounded,
                  size: 20,
                  color: cs.onSurfaceVariant,
                ),
              ),
              if (s.conectado && podeGerir)
                IconButton(
                  tooltip: 'Sincronizar agora',
                  onPressed: _sincronizando ? null : _sincronizar,
                  icon: _sincronizando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.sync_rounded,
                          size: 20,
                          color: Color(0xFF4285F4),
                        ),
                )
              else if (!s.conectado && podeGerir)
                TextButton(
                  onPressed: _conectando ? null : _conectar,
                  child: _conectando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Conectar',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
