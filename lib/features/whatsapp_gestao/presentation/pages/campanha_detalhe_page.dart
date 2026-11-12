import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/gestao_http.dart';
import '../../data/models/campanha_models.dart';
import '../../domain/campanha_logica.dart';
import '../../domain/formatacao_gestao.dart';
import '../../domain/logs_campanha_logica.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/gestao_providers.dart';
import '../widgets/campanha_acoes.dart';
import '../widgets/campanha_chips.dart';
import '../widgets/campanha_logs_lista.dart';
import '../widgets/gestao_comuns.dart';

/// Detalhe da campanha: funil, acoes (pausar/retomar/reagendar/cancelar) e
/// destinatarios com status (web: envio-massa/[id]).
class CampanhaDetalhePage extends ConsumerStatefulWidget {
  const CampanhaDetalhePage({super.key, required this.campanhaId});
  final int campanhaId;

  @override
  ConsumerState<CampanhaDetalhePage> createState() => _CampanhaDetalheState();
}

class _CampanhaDetalheState extends ConsumerState<CampanhaDetalhePage> {
  static const _paginaInicial = 100;
  static const _paginaMais = 200;

  Timer? _timer;
  String? _filtro;
  bool _ocupado = false;

  // Destinatarios: o resumo (polling) vem sem logs; a lista cresce sob demanda.
  List<LogEnvio> _logs = const [];
  bool _logsCompletos = false;
  bool _carregandoLogs = false;
  Object? _erroLogs;

  // Polling para quando o progresso fica parado por muito tempo.
  int _ultimoProgresso = -1;
  DateTime? _ultimaMudanca;
  bool _pollingParado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregarLogs());
    // Enquanto roda, atualiza sozinho o resumo (a web tambem faz polling).
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _tick());
  }

  void _tick() {
    if (_pollingParado) return;
    final d = ref.read(detalheCampanhaProvider(widget.campanhaId)).valueOrNull;
    if (d == null || !campanhaEmAndamento(d.campanha.status)) return;
    final agora = DateTime.now();
    final progresso = d.campanha.totalEnviados + d.campanha.totalErros;
    if (progresso != _ultimoProgresso) {
      _ultimoProgresso = progresso;
      _ultimaMudanca = agora;
    } else if (campanhaSemProgresso(
      ultimaMudanca: _ultimaMudanca,
      agora: agora,
    )) {
      setState(() => _pollingParado = true);
      return;
    }
    ref.invalidate(detalheCampanhaProvider(widget.campanhaId));
    _carregarLogs(recarregar: true);
  }

  /// Busca uma pagina de destinatarios; [recarregar] refaz so' o comeco.
  Future<void> _carregarLogs({bool recarregar = false}) async {
    if (_carregandoLogs) return;
    setState(() => _carregandoLogs = true);
    final limite = recarregar || _logs.isEmpty ? _paginaInicial : _paginaMais;
    final desloc = recarregar || _logs.isEmpty ? 0 : _logs.length;
    try {
      final r = await ref
          .read(gestaoDataSourceProvider)
          .detalhe(
            widget.campanhaId,
            logsLimite: limite,
            logsDeslocamento: desloc,
          );
      if (!mounted) return;
      final e = aplicarPaginaLogs(
        atuais: _logs,
        recebidos: r.logs,
        limite: limite,
        deslocamento: desloc,
        total: r.logsTotal,
      );
      setState(() {
        _logs = e.itens;
        _logsCompletos = e.completos;
        _erroLogs = null;
      });
    } catch (e) {
      if (mounted) setState(() => _erroLogs = e);
    } finally {
      if (mounted) setState(() => _carregandoLogs = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _executar(Future<String> Function() acao) async {
    setState(() => _ocupado = true);
    final msg = ScaffoldMessenger.of(context);
    try {
      final texto = await acao();
      ref.invalidate(detalheCampanhaProvider(widget.campanhaId));
      msg.showSnackBar(SnackBar(content: Text(texto)));
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text(textoErro(e))));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pode = ref.watch(
      temAlgumaPermissaoProvider(const [
        PermissoesGestao.campanhas,
        PermissoesGestao.envioMassa,
      ]),
    );
    if (!pode) return const SemPermissao(titulo: 'Campanha');
    final podeAgir = ref.watch(
      temPermissaoProvider(PermissoesGestao.envioMassa),
    );
    final async = ref.watch(detalheCampanhaProvider(widget.campanhaId));

    return Scaffold(
      appBar: AppBar(title: const Text('Campanha')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErroCarregar(
          erro: e,
          onTentar: () =>
              ref.invalidate(detalheCampanhaProvider(widget.campanhaId)),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(detalheCampanhaProvider(widget.campanhaId));
            _carregarLogs(recarregar: true);
            await ref
                .read(detalheCampanhaProvider(widget.campanhaId).future)
                .then((_) {}, onError: (_) {});
          },
          child: _corpo(context, d, podeAgir),
        ),
      ),
    );
  }

  Widget _corpo(BuildContext context, DetalheCampanha d, bool podeAgir) {
    final c = d.campanha;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final ds = ref.read(gestaoDataSourceProvider);
    final visiveis = _filtro == null
        ? _logs
        : _logs.where((l) => l.status == _filtro).toList();
    final processados = c.totalEnviados + c.totalErros;
    final filtros = <String?>[
      null,
      for (final s in const ['lido', 'entregue', 'enviado', 'pendente', 'erro'])
        if ((d.contagem[s] ?? 0) > 0) s,
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenH),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                c.nome,
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            SeloStatus.campanha(c.status, cs),
          ],
        ),
        if ((c.descricao ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              c.descricao!,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          [
            if (c.criadoPor != null) 'Criada por ${c.criadoPor}',
            if (c.criadaEm != null) formatarDataHora(c.criadaEm),
            if (c.status == 'agendada' && c.agendadaPara != null)
              'Disparo em ${formatarDataHora(c.agendadaPara)}',
          ].join(' · '),
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        if (campanhaEmAndamento(c.status) && c.totalValidos > 0) ...[
          LinearProgressIndicator(
            value: (processados / c.totalValidos).clamp(0, 1).toDouble(),
            minHeight: 8,
          ),
          const SizedBox(height: 4),
          Text(
            '$processados de ${c.totalValidos} processados',
            style: tt.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        KpiGrade(
          itens: [
            (
              'Destinatários',
              inteiroPtBr(c.totalDestinatarios),
              Icons.groups_outlined,
              cs.primary,
            ),
            (
              'Enviados',
              inteiroPtBr(c.totalEnviados),
              Icons.send_rounded,
              const Color(0xFF7C3AED),
            ),
            (
              'Entregues · ${percentual(c.taxaEntrega)}',
              inteiroPtBr(c.totalEntregues),
              Icons.done_all_rounded,
              const Color(0xFF16A34A),
            ),
            (
              'Lidos · ${percentual(c.taxaLeitura)}',
              inteiroPtBr(c.totalLidos),
              Icons.visibility_outlined,
              const Color(0xFF0284C7),
            ),
            (
              'Inválidos/bloqueados',
              inteiroPtBr(c.totalInvalidos),
              Icons.block_rounded,
              const Color(0xFFD97706),
            ),
            (
              'Erros',
              inteiroPtBr(c.totalErros),
              Icons.error_outline_rounded,
              cs.error,
            ),
          ],
        ),
        if (podeAgir) ...[
          const SizedBox(height: AppSpacing.md),
          CampanhaAcoes(
            status: c.status,
            ocupado: _ocupado,
            onPausar: () => _executar(() async {
              await ds.atualizar(c.id, status: 'pausada');
              return 'Campanha pausada.';
            }),
            onRetomar: () => _executar(() async {
              final passou =
                  c.agendadaPara != null &&
                  !c.agendadaPara!.isAfter(DateTime.now());
              if (passou) {
                throw const GestaoErro(
                  'A data agendada já passou. Use "Reagendar" para escolher uma nova.',
                );
              }
              await ds.atualizar(c.id, status: 'agendada');
              return 'Campanha retomada.';
            }),
            onReagendar: (quando) => _executar(() async {
              await ds.atualizar(c.id, agendadaPara: quando);
              return 'Campanha reagendada para ${formatarDataHora(quando)}.';
            }),
            onCancelar: () => _executar(() async {
              await ds.atualizar(c.id, status: 'cancelada');
              return 'Campanha cancelada. Os envios restantes foram suspensos.';
            }),
          ),
        ],
        if (_pollingParado && campanhaEmAndamento(c.status))
          Card(
            child: ListTile(
              leading: const Icon(Icons.hourglass_empty_rounded),
              title: const Text('Sem progresso há mais de 10 minutos'),
              subtitle: const Text(
                'A atualização automática foi pausada. Toque para tentar de novo.',
              ),
              onTap: () {
                setState(() {
                  _pollingParado = false;
                  _ultimaMudanca = DateTime.now();
                });
                ref.invalidate(detalheCampanhaProvider(widget.campanhaId));
              },
            ),
          ),
        if (campanhaEmAndamento(c.status))
          TextButton.icon(
            onPressed: () => context.push('/home/constituents/envio/${c.id}'),
            icon: const Icon(Icons.timeline_rounded),
            label: const Text('Ver tela de progresso'),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Destinatários (${d.logsTotal ?? (_logsCompletos ? _logs.length : d.contagemTotal)})',
          style: tt.titleSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_erroLogs != null && _logs.isEmpty)
          ErroCarregar(erro: _erroLogs!, onTentar: _carregarLogs)
        else if (_logs.isEmpty && _carregandoLogs)
          const Center(child: CircularProgressIndicator())
        else if (_logs.isEmpty)
          const SemDados(
            'Os destinatários aparecem aqui quando o envio começa.',
          )
        else ...[
          ChipsEscolha<String?>(
            valores: filtros,
            atual: _filtro,
            rotulo: (s) => s == null
                ? 'Todos'
                : '${rotuloStatusEnvio(s)} (${d.contagem[s] ?? 0})',
            onMudou: (s) => setState(() => _filtro = s),
          ),
          for (final l in visiveis) LogEnvioTile(log: l),
          if (!_logsCompletos)
            TextButton(
              onPressed: _carregandoLogs ? null : _carregarLogs,
              child: Text(
                _carregandoLogs
                    ? 'Carregando...'
                    : 'Mostrar mais destinatários',
              ),
            ),
        ],
      ],
    );
  }
}
