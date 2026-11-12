import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../domain/formatos.dart';
import '../providers/monitorados_providers.dart';
import '../widgets/chips_legislativo.dart';
import '../widgets/estados_legislativo.dart';
import '../widgets/proposicao_card.dart';
import '../../domain/vocabulario.dart';

/// Proposicoes de um monitorado (destino do alerta `monitorado_proposicao`).
class MonitoradoDetalhePage extends ConsumerWidget {
  const MonitoradoDetalhePage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Monitorado');
    }
    final async = ref.watch(proposicoesMonitoradoProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: Text(async.valueOrNull?.monitorado.nome ?? 'Monitorado'),
      ),
      body: async.when(
        loading: () => const CarregandoLegislativo(altura: 120),
        error: (e, _) => ErroLegislativoView(
          mensagem: (e is ErroLegislativo && e.status == 404)
              ? 'Monitorado não encontrado.'
              : mensagemDeErro(e),
          onTentar: () => ref.invalidate(proposicoesMonitoradoProvider(id)),
        ),
        data: (s) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(proposicoesMonitoradoProvider(id));
            await ref
                .read(proposicoesMonitoradoProvider(id).future)
                .catchError((_) => s);
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: s.items.isEmpty ? 2 : s.items.length + 2,
            itemBuilder: (_, i) {
              if (i == 0) return _Cabecalho(estado: s);
              if (s.items.isEmpty) {
                return VazioLegislativo(
                  icone: Icons.description_outlined,
                  titulo: 'Nenhuma proposição deste monitorado ainda',
                  descricao: s.monitorado.syncEm != null
                      ? 'A fonte não devolveu proposições nos anos configurados.'
                      : 'As proposições chegam na próxima sincronização (ou use “Sincronizar agora” no painel).',
                );
              }
              if (i <= s.items.length) {
                return ProposicaoCard(proposicao: s.items[i - 1]);
              }
              final n = ref.read(proposicoesMonitoradoProvider(id).notifier);
              if (s.temMais && !s.carregandoMais && s.erroMais == null) {
                Future.microtask(n.carregarMais);
              }
              if (s.carregandoMais) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return s.erroMais == null
                  ? const SizedBox.shrink()
                  : TextButton(
                      onPressed: n.carregarMais,
                      child: Text('${s.erroMais} Toque para tentar de novo.'),
                    );
            },
          ),
        ),
      ),
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.estado});
  final ProposicoesMonitoradoState estado;

  @override
  Widget build(BuildContext context) {
    final m = estado.monitorado;
    final tema = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final info = [
      plural(estado.total, 'proposição', 'proposições'),
      if (m.partido != null) m.partido!,
      if (m.ehTema && m.termos.isNotEmpty) 'termos: ${m.termos.join(', ')}',
      if (m.syncEm != null) 'sincronizado ${tempoRelativo(m.syncEm)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChipLegislativo(
                m.ehTema ? 'Tema' : 'Parlamentar',
                m.ehTema ? Tom.aviso : Tom.violeta,
              ),
              if (m.semIdNaFonte)
                const ChipLegislativo('Sem id na fonte', Tom.aviso),
            ],
          ),
          const SizedBox(height: 6),
          Text(info, style: tema.bodySmall),
          if (m.motivo != null)
            Text(
              m.motivo!,
              style: tema.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
