import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/sessao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/sessoes_logica.dart';
import '../providers/sessoes_alertas_providers.dart';
import '../widgets/abrir_link.dart';
import '../widgets/chips_legislativo.dart';
import '../widgets/estados_legislativo.dart';
import '../widgets/painel_briefing.dart';
import '../widgets/pauta_sessao.dart';

/// Detalhe da sessao: cabecalho, pauta e painel do briefing.
class SessaoDetalhePage extends ConsumerStatefulWidget {
  const SessaoDetalhePage({super.key, required this.id});
  final int id;

  @override
  ConsumerState<SessaoDetalhePage> createState() => _SessaoDetalhePageState();
}

class _SessaoDetalhePageState extends ConsumerState<SessaoDetalhePage> {
  Timer? _poll;
  final _chaves = <int, GlobalKey>{};

  GlobalKey _chave(int itemId) => _chaves.putIfAbsent(itemId, GlobalKey.new);

  /// Rola ate o item correspondente do briefing.
  void _verNoBriefing(int itemId) {
    final ctx = _chaves[itemId]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// Enquanto o servidor diz "gerando" (outra tela/usuario ou timeout), consulta de novo.
  void _ajustarPolling(bool gerando) {
    if (gerando && _poll == null) {
      _poll = Timer.periodic(const Duration(seconds: 6), (_) {
        if (mounted) {
          ref.read(sessaoDetalheProvider(widget.id).notifier).atualizar();
        }
      });
    } else if (!gerando && _poll != null) {
      _poll!.cancel();
      _poll = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Sessão');
    }
    final async = ref.watch(sessaoDetalheProvider(widget.id));
    _ajustarPolling(async.valueOrNull?.briefing?.emAndamentoEm() ?? false);
    return Scaffold(
      appBar: AppBar(title: const Text('Sessão')),
      body: async.when(
        loading: () => const CarregandoLegislativo(linhas: 3, altura: 150),
        error: (e, _) => ErroLegislativoView(
          mensagem: (e is ErroLegislativo && e.status == 404)
              ? 'Sessão não encontrada.'
              : mensagemDeErro(e),
          onTentar: () => ref.invalidate(sessaoDetalheProvider(widget.id)),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(sessaoDetalheProvider(widget.id));
            await ref
                .read(sessaoDetalheProvider(widget.id).future)
                .catchError((_) => d);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Cabecalho(sessao: d.sessao),
                const SizedBox(height: 12),
                PautaSessao(
                  itens: d.itens,
                  briefing: d.briefing,
                  pautaSyncEm: d.sessao.pautaSyncEm,
                  onVerNoBriefing: _verNoBriefing,
                ),
                const SizedBox(height: 12),
                PainelBriefing(
                  sessaoId: widget.id,
                  briefing: d.briefing,
                  temPauta: d.itens.isNotEmpty,
                  chaveDoItem: _chave,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.sessao});
  final SessaoResumo sessao;

  @override
  Widget build(BuildContext context) {
    final s = sessao;
    final cs = Theme.of(context).colorScheme;
    final c = s.contagens;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dataSessaoLegivel(s.data, s.hora),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ChipTipoSessao(s.tipo),
                if (s.briefingStatus != null)
                  ChipStatusBriefing(s.briefingStatus!),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              [
                s.titulo ?? '—',
                if (s.orgao != null) s.orgao!,
                if (s.situacao != null) s.situacao!,
              ].join(' · '),
            ),
            const SizedBox(height: 4),
            Text(
              '${plural(c.itens, 'item', 'itens')} · ${c.doParlamentar} do parlamentar · ${c.deMonitorado} de monitorados',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            if (s.pautaSyncEm != null)
              Text(
                'Pauta atualizada ${dataLegivel(s.pautaSyncEm)}',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            if (s.url != null)
              TextButton.icon(
                onPressed: () => abrirLink(context, s.url),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Ver na Casa'),
              ),
          ],
        ),
      ),
    );
  }
}
