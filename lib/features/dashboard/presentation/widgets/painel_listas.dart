import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/painel_modelos.dart';
import '../../domain/rotulos_painel.dart';
import 'painel_cartao.dart';

Color _corStatus(GrupoStatusDemanda g) => switch (g) {
  GrupoStatusDemanda.pendente => const Color(0xFF64748B),
  GrupoStatusDemanda.emAndamento => const Color(0xFF3B82F6),
  GrupoStatusDemanda.concluida => const Color(0xFF10B981),
  GrupoStatusDemanda.cancelada => const Color(0xFFF43F5E),
};

/// "Demandas recentes": toque abre a demanda.
class ListaDemandasRecentes extends StatelessWidget {
  const ListaDemandasRecentes({super.key, required this.demandas});
  final List<PainelDemanda> demandas;

  @override
  Widget build(BuildContext context) {
    if (demandas.isEmpty) {
      return const PainelVazio('Nenhuma demanda recente encontrada');
    }
    return Column(
      children: [
        for (final d in demandas)
          ListTile(
            dense: true,
            onTap: () => context.push('/home/demands/${d.id}'),
            title: Text(d.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                if (d.municipe != null) d.municipe!,
                if (d.protocolo != null) d.protocolo!,
                if (d.data != null) formatarData(d.data),
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: _Selo(
              rotuloStatusDemanda(d.status),
              _corStatus(grupoStatusDemanda(d.status)),
            ),
          ),
      ],
    );
  }
}

class _Selo extends StatelessWidget {
  const _Selo(this.texto, this.cor);
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      texto,
      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: cor),
    ),
  );
}

/// "Agenda da semana": toque abre o compromisso.
class ListaAgendaSemana extends StatelessWidget {
  const ListaAgendaSemana({super.key, required this.eventos});
  final List<PainelEvento> eventos;

  @override
  Widget build(BuildContext context) {
    if (eventos.isEmpty) {
      return const PainelVazio('Nenhum compromisso nesta semana');
    }
    return Column(
      children: [
        for (final e in eventos)
          ListTile(
            dense: true,
            onTap: () => context.push('/home/agenda/${e.id}'),
            leading: const Icon(Icons.event_rounded, size: 20),
            title: Text(e.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                e.diaInteiro
                    ? formatarData(e.inicio)
                    : formatarDataHora(e.inicio),
                if (e.local != null && e.local!.isNotEmpty) e.local!,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

/// Feed "Atividade recente": autor + rotulo da web + titulo; toque abre a demanda.
class FeedAtividades extends StatelessWidget {
  const FeedAtividades({super.key, required this.atividades});
  final List<PainelAtividade> atividades;

  @override
  Widget build(BuildContext context) {
    if (atividades.isEmpty) {
      return const PainelVazio('Nenhuma atividade recente');
    }
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final a in atividades)
          ListTile(
            dense: true,
            onTap: a.demandaId == null
                ? null
                : () => context.push('/home/demands/${a.demandaId}'),
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: cs.primary.withValues(alpha: 0.1),
              child: Icon(_icone(a.tipo), size: 16, color: cs.primary),
            ),
            title: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: a.autor,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' ${rotuloAtividade(a.tipo)} '),
                  TextSpan(
                    text: a.titulo,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(formatarDataHora(a.data)),
          ),
      ],
    );
  }

  IconData _icone(String tipo) => switch (tipo) {
    'create' => Icons.add_circle_outline_rounded,
    'comment' => Icons.chat_bubble_outline_rounded,
    'file' => Icons.attach_file_rounded,
    'status' => Icons.swap_horiz_rounded,
    'milestone' => Icons.flag_outlined,
    _ => Icons.edit_outlined,
  };
}

/// Distribuicao geografica com paginacao (`geographicPagination`).
class ListaGeografia extends StatelessWidget {
  const ListaGeografia({super.key, required this.cidades});
  final List<PainelCidade> cidades;

  @override
  Widget build(BuildContext context) {
    if (cidades.isEmpty) return const PainelVazio('Nenhuma cidade encontrada');
    final maximo = cidades
        .map((c) => c.quantidade)
        .reduce((a, b) => a > b ? a : b);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        children: [
          for (final c in cidades)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.cidade, overflow: TextOverflow.ellipsis),
                      ),
                      Text(
                        '${c.quantidade} · ${c.percentual.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  LinearProgressIndicator(
                    value: maximo == 0 ? 0 : c.quantidade / maximo,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
