// Dados de atendimento (nome do contato, protocolo, sentimento, SLA) de UMA
// conversa, para o cabecalho do chat e as respostas rapidas. Le da lista
// (atualizada por SSE/polling); se a conversa nao esta na lista (ex.:
// deep-link, aba diferente), cai no detalhe GET /conversations/{id}.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/atendimento_info.dart';
import 'central_providers.dart';

class DadosConversaChat {
  final String? nomeContato; // cru da API (sem fallback para telefone)
  final AtendimentoInfo atendimento;
  final bool pausada; // status 'paused' (rota /pause)
  const DadosConversaChat(
    this.nomeContato,
    this.atendimento, {
    this.pausada = false,
  });
}

final _detalheParaChatProvider = FutureProvider.autoDispose
    .family<DadosConversaChat?, int>((ref, id) async {
      try {
        final d = await ref
            .watch(centralDataSourceProvider)
            .detalheConversa(id);
        return DadosConversaChat(
          d.contactName,
          d.atendimento,
          pausada: d.isPaused,
        );
      } catch (_) {
        return null; // 404 por visibilidade etc.: sem dados, sem erro na tela
      }
    });

final dadosConversaChatProvider = Provider.autoDispose
    .family<DadosConversaChat, int>((ref, id) {
      final naLista = ref.watch(
        conversasProvider.select((s) {
          for (final c in s.conversas) {
            if (c.id == id) {
              return DadosConversaChat(
                c.contactName,
                c.atendimento,
                pausada: c.status == 'paused',
              );
            }
          }
          return null;
        }),
      );
      if (naLista != null) return naLista;
      return ref.watch(_detalheParaChatProvider(id)).valueOrNull ??
          const DadosConversaChat(null, AtendimentoInfo.vazio);
    });
