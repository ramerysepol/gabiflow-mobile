import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/network/friendly_error.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/auditoria_provider.dart';
import '../widgets/supervisor_cores.dart';

/// Log de auditoria do supervisor (paginado, com filtro por acao e periodo).
class SupervisorAuditoriaPage extends ConsumerStatefulWidget {
  const SupervisorAuditoriaPage({super.key});
  @override
  ConsumerState<SupervisorAuditoriaPage> createState() => _State();
}

class _State extends ConsumerState<SupervisorAuditoriaPage> {
  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.extentAfter < 300) {
        ref.read(auditoriaProvider.notifier).carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _periodo() async {
    final f = ref.read(filtrosAuditoriaProvider);
    final agora = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(agora.year - 3),
      lastDate: agora,
      initialDateRange: f.de != null && f.ate != null
          ? DateTimeRange(start: f.de!, end: f.ate!)
          : null,
    );
    if (r != null) {
      ref.read(filtrosAuditoriaProvider.notifier).state = FiltrosAuditoria(
        acao: f.acao,
        de: r.start,
        ate: r.end,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final liberado =
        ref.watch(moduloHabilitadoProvider(Modulos.whatsapp)) &&
        ref.watch(temPermissaoProvider(permissaoSupervisor));
    if (!liberado) return const SemPermissao(titulo: 'Auditoria');

    final f = ref.watch(filtrosAuditoriaProvider);
    final st = ref.watch(auditoriaProvider);
    final cs = Theme.of(context).colorScheme;
    void definir(FiltrosAuditoria n) =>
        ref.read(filtrosAuditoriaProvider.notifier).state = n;

    return Scaffold(
      appBar: AppBar(
        title: Text(st.carregando ? 'Auditoria' : 'Auditoria (${st.total})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  PopupMenuButton<String?>(
                    onSelected: (v) => definir(
                      FiltrosAuditoria(acao: v, de: f.de, ate: f.ate),
                    ),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: null,
                        child: Text('Todas as ações'),
                      ),
                      for (final a in acoesAuditoria)
                        PopupMenuItem(
                          value: a,
                          child: Text(rotuloAcaoAuditoria(a)),
                        ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.filter_list, size: 18),
                      label: Text(
                        f.acao == null
                            ? 'Todas as ações'
                            : rotuloAcaoAuditoria(f.acao!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.date_range, size: 18),
                    label: Text(
                      f.de == null
                          ? 'Período'
                          : '${formatarData(f.de)} a ${formatarData(f.ate)}',
                    ),
                    onPressed: _periodo,
                  ),
                  if (f.acao != null || f.de != null)
                    TextButton(
                      onPressed: () => definir(const FiltrosAuditoria()),
                      child: const Text('Limpar'),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: st.carregando
                ? const Center(child: CircularProgressIndicator())
                : st.erro != null && st.itens.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          mensagemAmigavel(st.erro!),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () =>
                              ref.read(auditoriaProvider.notifier).recarregar(),
                          child: const Text('Tentar de novo'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () =>
                        ref.read(auditoriaProvider.notifier).recarregar(),
                    child: st.itens.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 120),
                              Center(child: Text('Nenhuma ação registrada.')),
                            ],
                          )
                        : ListView.separated(
                            controller: _rolagem,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: st.itens.length + 1,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              if (i == st.itens.length) {
                                return st.carregandoMais
                                    ? const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      )
                                    : const SizedBox(height: 24);
                              }
                              final a = st.itens[i];
                              final det = resumoDetalhes(a.detalhes);
                              return ListTile(
                                onTap: a.conversaId == null
                                    ? null
                                    : () => context.push(
                                        '/home/whatsapp-supervisor/conversas/${a.conversaId}',
                                      ),
                                title: Row(
                                  children: [
                                    Etiqueta(
                                      rotuloAcaoAuditoria(a.acao),
                                      cs.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        a.supervisor ?? '-',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  [
                                    formatarDataHora(a.criadaEm),
                                    if (a.conversaId != null)
                                      a.contato ?? formatarTelefone(a.telefone),
                                    if (det.isNotEmpty) det,
                                  ].join(' · '),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
