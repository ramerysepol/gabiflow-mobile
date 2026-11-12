import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/agenda_status.dart';
import '../../data/models/agenda_tipos.dart';
import '../../data/models/event_model.dart';
import '../../domain/ocorrencias.dart';
import '../../domain/regra_recorrencia.dart';
import '../providers/event_provider.dart';
import '../widgets/mover_evento.dart';
import '../widgets/seletor_cor_evento.dart';

class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(eventDetailProvider(id));

    // Quem so' tem `schedule:view` continua consultando a agenda, mas sem os
    // botoes de alterar — o servidor recusaria de qualquer forma.
    if (!ref.watch(temPermissaoProvider(Permissoes.agendaVer))) {
      return const SemPermissao(titulo: 'Compromisso');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compromisso'),
        actions: [
          asyncData.whenOrNull(
                data: (e) => SePodeVer(
                  permissao: Permissoes.agendaEditar,
                  child: IconButton(
                    tooltip: 'Mover para…',
                    icon: const Icon(Icons.drive_file_move_rounded),
                    onPressed: () => _mover(context, ref, e),
                  ),
                ),
              ) ??
              const SizedBox.shrink(),
          asyncData.whenOrNull(
                data: (e) => SePodeVer(
                  permissao: Permissoes.agendaEditar,
                  child: IconButton(
                    tooltip: 'Editar',
                    icon: const Icon(Icons.edit_rounded),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.push('/home/agenda/new?id=$id');
                    },
                  ),
                ),
              ) ??
              const SizedBox.shrink(),
          asyncData.whenOrNull(
                data: (e) => SePodeVer(
                  permissao: Permissoes.agendaExcluir,
                  child: IconButton(
                    tooltip: 'Excluir',
                    icon: Icon(
                      Icons.delete_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: () => _confirmDelete(
                      context,
                      ref,
                      RegraRecorrencia.tentarLer(e.recurrenceRule) != null,
                    ),
                  ),
                ),
              ) ??
              const SizedBox.shrink(),
        ],
      ),
      body: asyncData.when(
        loading: () => const _LoadingSkeleton(),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48),
              const SizedBox(height: AppSpacing.md),
              const Text('Erro ao carregar evento'),
              TextButton(
                onPressed: () => ref.invalidate(eventDetailProvider(id)),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        data: (event) => _Conteudo(event: event),
      ),
    );
  }

  Future<void> _mover(BuildContext context, WidgetRef ref, EventModel e) {
    final ini = DateTime.tryParse(e.startDate)?.toLocal() ?? DateTime.now();
    final fim = e.endDate != null
        ? DateTime.tryParse(e.endDate!)?.toLocal()
        : null;
    return moverEvento(
      context,
      ref,
      Ocorrencia(
        evento: e,
        inicio: ini,
        fim: fim ?? ini,
        recorrente: RegraRecorrencia.tentarLer(e.recurrenceRule) != null,
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    bool recorrente,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir evento'),
        content: Text(
          recorrente
              ? 'Este compromisso se repete. Excluir remove a série inteira, não só esta ocorrência. Deseja continuar?'
              : 'Tem certeza que deseja excluir este evento?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Excluir',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    HapticFeedback.heavyImpact();
    final ok = await ref.read(eventFormProvider.notifier).delete(id);

    if (!context.mounted) return;
    if (ok) {
      ref.read(eventListProvider.notifier).refresh();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Evento excluído!')));
      context.pop();
    }
  }
}

class _Conteudo extends ConsumerWidget {
  const _Conteudo({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeVerMunicipe = ref.watch(
      temPermissaoProvider(Permissoes.eleitoresListar),
    );
    final podeVerDemanda = ref.watch(
      temPermissaoProvider(Permissoes.demandasListar),
    );
    final cs = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final start = DateTime.tryParse(event.startDate)?.toLocal();
    final end = event.endDate != null
        ? DateTime.tryParse(event.endDate!)?.toLocal()
        : null;
    final tipo = agendaTipoDe(event.type);
    final status = agendaStatusDe(event.status);
    final regra = RegraRecorrencia.tentarLer(event.recurrenceRule);
    final cor = corDeHex(event.cor);
    final hora = DateFormat('HH:mm');

    final horario = event.diaTodo
        ? 'Dia todo'
        : (end != null && start != null
              ? '${hora.format(start)} – ${hora.format(end)}'
              : (start != null ? hora.format(start) : ''));

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(event.titulo, style: tema.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _Selo(texto: tipo.rotulo, cor: tipo.cor),
            if (status != null) _Selo(texto: status.rotulo, cor: status.cor),
            if (event.privado)
              _Selo(texto: 'Privado', cor: cs.onSurfaceVariant),
            if (event.sincronizadoGoogle)
              const _Selo(texto: 'Google Calendar', cor: Color(0xFF4285F4)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          color: cs.primaryContainer,
          child: ListTile(
            leading: Icon(
              Icons.calendar_month_rounded,
              color: cs.primary,
              size: 32,
            ),
            title: Text(
              start != null
                  ? DateFormat(
                      "EEEE, d 'de' MMMM 'de' yyyy",
                      'pt_BR',
                    ).format(start)
                  : event.startDate,
              style: tema.titleSmall?.copyWith(color: cs.onPrimaryContainer),
            ),
            subtitle: Text(
              horario,
              style: tema.bodySmall?.copyWith(
                color: cs.onPrimaryContainer.withValues(alpha: 0.7),
              ),
            ),
          ),
        ),
        if (event.eleitorId != null)
          _CartaoVinculo(
            icone: Icons.person_rounded,
            titulo: 'Munícipe',
            texto: event.eleitorNome ?? 'Munícipe #${event.eleitorId}',
            rota: podeVerMunicipe
                ? '/home/constituents/${event.eleitorId}'
                : null,
          ),
        if (event.demandaId != null)
          _CartaoVinculo(
            icone: Icons.assignment_outlined,
            titulo: 'Demanda',
            texto: event.demandaTitulo ?? 'Demanda #${event.demandaId}',
            rota: podeVerDemanda ? '/home/demands/${event.demandaId}' : null,
          ),
        if (regra != null)
          _Cartao(
            icone: Icons.repeat_rounded,
            titulo: 'Repetição',
            texto: regra.resumo(inicio: start),
          ),
        if ((event.location ?? '').isNotEmpty)
          Card(
            child: ListTile(
              leading: Icon(Icons.place_rounded, color: cs.primary),
              title: Text(event.location!, style: tema.bodyMedium),
              subtitle: const Text('Abrir no mapa'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => launchUrl(
                Uri.parse(
                  'https://maps.google.com?q=${Uri.encodeComponent(event.location!)}',
                ),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ),
        if ((event.urlEvento ?? '').isNotEmpty)
          Card(
            child: ListTile(
              leading: Icon(Icons.link_rounded, color: cs.primary),
              title: Text(
                event.urlEvento!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: const Text('Abrir link do evento'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _abrirLink(context, event.urlEvento!),
            ),
          ),
        if (cor != null)
          Card(
            child: ListTile(
              leading: CircleAvatar(radius: 12, backgroundColor: cor),
              title: const Text('Cor do evento'),
              subtitle: Text(event.cor!.toUpperCase()),
            ),
          ),
        if ((event.descricao ?? '').isNotEmpty)
          _Cartao(
            icone: Icons.notes_rounded,
            titulo: 'Descrição',
            texto: event.descricao!,
          ),
        if ((event.notasInternas ?? '').isNotEmpty)
          _Cartao(
            icone: Icons.lock_outline_rounded,
            titulo: 'Notas internas',
            texto: event.notasInternas!,
          ),
        if (event.participants.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Participantes (${event.participants.length})',
            style: tema.titleSmall?.copyWith(color: cs.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                for (final p in event.participants)
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: cs.primaryContainer,
                      child: Text(
                        p.nome.isNotEmpty ? p.nome[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: cs.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(p.nome),
                    subtitle: Text(
                      [
                        if (p.telefone != null) p.telefone!,
                        p.confirmado
                            ? 'Presença confirmada'
                            : 'Presença pendente',
                      ].join(' · '),
                    ),
                    trailing: Icon(
                      p.confirmado
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: p.confirmado ? cs.primary : cs.onSurfaceVariant,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ),
        ] else if (event.participantCount > 0) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            '${event.participantCount} participante(s)',
            style: tema.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Future<void> _abrirLink(BuildContext context, String url) async {
    final uri = Uri.tryParse(url.contains('://') ? url : 'https://$url');
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link.')),
      );
    }
  }
}

/// Munícipe/demanda vinculados; o toque só existe com permissão de leitura.
class _CartaoVinculo extends StatelessWidget {
  const _CartaoVinculo({
    required this.icone,
    required this.titulo,
    required this.texto,
    required this.rota,
  });

  final IconData icone;
  final String titulo;
  final String texto;
  final String? rota;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icone, color: cs.primary),
        title: Text(titulo),
        subtitle: Text(texto),
        trailing: rota == null ? null : const Icon(Icons.chevron_right_rounded),
        onTap: rota == null ? null : () => context.push(rota!),
      ),
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.icone,
    required this.titulo,
    required this.texto,
  });

  final IconData icone;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icone, color: cs.primary),
        title: Text(titulo),
        subtitle: Text(texto),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  const _Selo({required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Text(
      texto,
      style: TextStyle(color: cor, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerSkeleton.line(width: 240, height: 28),
          const SizedBox(height: AppSpacing.md),
          ShimmerSkeleton.card(height: 80),
          const SizedBox(height: AppSpacing.sm),
          ShimmerSkeleton.card(height: 60),
          const SizedBox(height: AppSpacing.sm),
          ShimmerSkeleton.card(height: 120),
        ],
      ),
    );
  }
}
