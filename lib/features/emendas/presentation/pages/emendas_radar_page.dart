import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/radar_completo_modelos.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/radar_logica.dart';
import '../providers/emendas_providers.dart';
import '../providers/envelopes_providers.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/radar_alertas.dart';
import '../widgets/radar_resumo_linhas.dart';

/// Radar territorial completo: alertas com sugestão da IA e tabela por local.
class EmendasRadarPage extends ConsumerStatefulWidget {
  const EmendasRadarPage({super.key});

  @override
  ConsumerState<EmendasRadarPage> createState() => _State();
}

class _State extends ConsumerState<EmendasRadarPage> {
  int? _ano;
  final _busca = TextEditingController();
  String _termo = '';
  Timer? _novaTentativa;
  bool _jaTentouDeNovo = false;

  @override
  void dispose() {
    _novaTentativa?.cancel();
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Radar territorial');
    }
    final radar = ref.watch(radarCompletoProvider(_ano));
    // 502/504/524 ou timeout: o servidor segue calculando o radar. Uma nova
    // tentativa automática depois de alguns segundos, antes de mostrar erro.
    ref.listen(radarCompletoProvider(_ano), (_, novo) {
      if (novo.hasError &&
          !_jaTentouDeNovo &&
          servidorContinuaTrabalhando(novo.error!)) {
        _jaTentouDeNovo = true;
        _novaTentativa?.cancel();
        _novaTentativa = Timer(const Duration(seconds: 8), () {
          if (mounted) ref.invalidate(radarCompletoProvider(_ano));
        });
      }
    });
    final anos = ref.watch(opcoesEmendasProvider).valueOrNull?.anos ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Radar territorial')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(radarCompletoProvider(_ano));
          try {
            await ref.read(radarCompletoProvider(_ano).future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH,
            AppSpacing.md,
            AppSpacing.screenH,
            AppSpacing.xl,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    radar.hasValue
                        ? subtituloRadar(radar.value!)
                        : 'Votos × demandas × destinações',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                DropdownButton<int?>(
                  value: _ano,
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Todas as emendas'),
                    ),
                    for (final a in anos)
                      DropdownMenuItem(value: a, child: Text('$a')),
                  ],
                  onChanged: (v) => setState(() {
                    _ano = v;
                    _jaTentouDeNovo = false;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._conteudo(radar),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo(AsyncValue<RadarCompleto> radar) {
    if (radar.isLoading && !radar.hasValue) return [const _EsperaIa()];
    if (radar.hasError && !radar.hasValue) {
      final e = radar.error!;
      if (e is ErroApi && e.codigo == 'RADAR_NAO_CONFIGURADO') {
        return [_NaoConfigurado(mensagem: e.mensagem)];
      }
      return [
        SizedBox(
          height: 260,
          child: EstadoErroEmenda(
            mensagem: servidorContinuaTrabalhando(e)
                ? 'O servidor ainda está montando o radar. Tentando de novo em instantes…'
                : mensagemErroEmenda(e),
            aoTentar: () => ref.invalidate(radarCompletoProvider(_ano)),
          ),
        ),
      ];
    }
    final r = radar.value!;
    const gap = SizedBox(height: 12);
    return [
      RadarResumoGrade(resumo: r.resumo),
      if (r.avisos.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          r.avisos.join(' · '),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: const Color(0xFFB45309)),
        ),
      ],
      gap,
      RadarAlertas(alertas: r.alertas),
      gap,
      TextField(
        controller: _busca,
        onChanged: (v) => setState(() => _termo = v),
        decoration: InputDecoration(
          hintText: r.escopo == 'bairros'
              ? 'Filtrar bairro'
              : 'Filtrar município',
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
      gap,
      RadarLinhasLista(
        escopo: r.escopo,
        linhas: linhasVisiveis(r.linhas, busca: _termo),
      ),
    ];
  }
}

class _EsperaIa extends StatelessWidget {
  const _EsperaIa();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text('Analisando o território…', style: tt.titleSmall),
          const SizedBox(height: 4),
          Text(
            'A IA está redigindo as sugestões de cada alerta. Isso pode levar até 2 minutos.',
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _NaoConfigurado extends StatelessWidget {
  const _NaoConfigurado({required this.mensagem});
  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.settings_suggest_outlined,
            size: 40,
            color: cs.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text('Configure o candidato no TSE', style: tt.titleSmall),
          const SizedBox(height: 4),
          Text(
            '$mensagem\n\nInforme o sequencial do TSE, o ano e a UF da eleição em '
            'Configurações → Parlamentar, no painel web.',
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
