import 'package:flutter/material.dart';

import '../../data/models/radar_completo_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';

const coresAlertaRadar = {
  'deserto_entrega': Color(0xFFDC2626),
  'demanda_sem_recurso': Color(0xFFD97706),
  'concentracao': Color(0xFF7C3AED),
  'oportunidade': Color(0xFF0284C7),
};

/// Alertas do radar, cada um com a sugestão da IA quando houver.
class RadarAlertas extends StatelessWidget {
  const RadarAlertas({super.key, required this.alertas});
  final List<AlertaRadarCompleto> alertas;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: 'Alertas (${alertas.length})',
      icone: Icons.notifications_active_outlined,
      child: alertas.isEmpty
          ? const VazioCartao('Nenhum alerta para os dados atuais.')
          : Column(
              children: [
                for (var i = 0; i < alertas.length; i++)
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
                            Expanded(
                              child: Text(
                                alertas[i].titulo,
                                style: tt.bodyMedium,
                              ),
                            ),
                            const SizedBox(width: 6),
                            PilulaEmenda(
                              texto:
                                  rotuloAlertaRadar[alertas[i].tipo] ??
                                  alertas[i].tipo,
                              cor:
                                  coresAlertaRadar[alertas[i].tipo] ??
                                  cs.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          alertas[i].detalhe,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        if (alertas[i].sugestao != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 14,
                                  color: Color(0xFF7C3AED),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    alertas[i].sugestao!,
                                    style: tt.bodySmall?.copyWith(
                                      color: const Color(0xFF6D28D9),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
