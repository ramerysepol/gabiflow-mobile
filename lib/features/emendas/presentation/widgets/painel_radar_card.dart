import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../domain/emendas_vocabulario.dart';
import '../providers/emendas_providers.dart';
import 'emendas_comuns.dart';

const _coresAlerta = {
  'deserto_entrega': Color(0xFFDC2626),
  'demanda_sem_recurso': Color(0xFFD97706),
  'concentracao': Color(0xFF7C3AED),
  'oportunidade': Color(0xFF0284C7),
};

/// Radar territorial resumido (5 principais alertas, sem IA).
class PainelRadarCard extends ConsumerWidget {
  const PainelRadarCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radar = ref.watch(radarEmendasProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: 'Radar territorial',
      icone: Icons.radar,
      subtitulo: 'Votos × demandas × emendas',
      acao: TextButton(
        onPressed: () => context.push('/home/emendas/radar'),
        child: const Text('Ver completo'),
      ),
      child: radar.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) {
          final naoConfigurado =
              e is ErroApi && e.codigo == 'RADAR_NAO_CONFIGURADO';
          if (naoConfigurado) {
            return Column(
              children: [
                Icon(
                  Icons.settings_suggest_outlined,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(height: 6),
                Text('Configure o candidato no TSE', style: tt.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'O radar cruza seus votos por município/bairro com demandas e '
                  'destinações. Peça ao administrador para informar o sequencial '
                  'do TSE, o ano e a UF da eleição em Configurações → Parlamentar '
                  'no painel web.',
                  textAlign: TextAlign.center,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            );
          }
          return Row(
            children: [
              Icon(Icons.error_outline, size: 18, color: cs.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  e is ErroApi ? e.mensagem : mensagemAmigavel(e),
                  style: tt.bodySmall,
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(radarEmendasProvider),
                child: const Text('Tentar'),
              ),
            ],
          );
        },
        data: (r) {
          final alertas = r.alertas.take(5).toList();
          if (alertas.isEmpty) {
            return const VazioCartao(
              'Nenhum alerta: território equilibrado para os dados atuais.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final a in alertas)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(color: cs.outlineVariant),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text(a.titulo, style: tt.bodyMedium)),
                          const SizedBox(width: 6),
                          PilulaEmenda(
                            texto: rotuloAlertaRadar[a.tipo] ?? a.tipo,
                            cor: _coresAlerta[a.tipo] ?? cs.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        a.detalhe,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              if (r.avisos.isNotEmpty)
                Text(
                  r.avisos.first,
                  style: tt.bodySmall?.copyWith(color: const Color(0xFFB45309)),
                ),
            ],
          );
        },
      ),
    );
  }
}
