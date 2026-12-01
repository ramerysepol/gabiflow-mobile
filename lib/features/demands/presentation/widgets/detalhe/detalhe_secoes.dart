import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/modulos.dart';
import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/widgets/linha_recolhivel.dart';
import '../../../../agenda/presentation/providers/eventos_vinculados_providers.dart';
import '../../../data/models/demanda_model.dart';
import '../../../domain/detalhe_logica.dart';
import '../../providers/documentos_providers.dart';
import '../../providers/emenda_demanda_providers.dart';
import 'botao_pdf_documento.dart';
import 'estado_async.dart';
import '../demanda_agenda_card.dart';
import '../demanda_anexos_section.dart';
import '../demanda_documentos_card.dart';
import '../demanda_emendas_card.dart';
import '../demanda_encaminhamentos.dart';
import '../demanda_saude_card.dart';
import '../demanda_timeline.dart';

/// Blocos recolhíveis do detalhe, cada um com resumo de uma linha: Saúde,
/// órgão e encaminhamentos, documentos, pedidos de emenda, agenda, vínculos,
/// anexos e histórico. Só aparecem os que têm conteúdo (ou permissão).
class DetalheSecoes extends ConsumerWidget {
  const DetalheSecoes({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = demanda;
    final tt = Theme.of(context).textTheme;
    final podeStatus = ref.watch(
      temPermissaoProvider(Permissoes.demandasStatus),
    );
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.demandasEditar),
    );
    final podeVerDocumentos = ref.watch(
      temPermissaoProvider(Permissoes.documentosListar),
    );
    final podeVerEmendas = ref.watch(
      temPermissaoProvider(Permissoes.emendasListar),
    );
    final agendaAtiva = ref.watch(moduloHabilitadoProvider(Modulos.eventos));
    final podeVerAgenda =
        agendaAtiva && ref.watch(temPermissaoProvider(Permissoes.agendaVer));

    final documentos = podeVerDocumentos
        ? ref.watch(documentosDaDemandaProvider(d.id))
        : null;
    final emendas = podeVerEmendas
        ? ref.watch(destinacoesDaDemandaProvider(d.id))
        : null;
    final agenda = podeVerAgenda
        ? ref.watch(eventosDaDemandaProvider(d.id))
        : null;

    final linhas = <Widget>[
      if (d.ehSaude && d.saude != null)
        LinhaRecolhivel(
          titulo: 'Saúde',
          resumo: resumoSaude(d.saude!),
          filhos: [DemandaSaudeCard(demanda: d, podeEditar: podeEditar)],
        ),
      if (d.orgao != null || d.encaminhamentos.isNotEmpty)
        LinhaRecolhivel(
          titulo: 'Órgão e encaminhamentos',
          resumo: resumoOrgao(d),
          filhos: [
            if (d.orgao != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('Órgão: ${d.orgao!.nome}', style: tt.bodyMedium),
              ),
            if (d.encaminhamentos.isEmpty)
              Text(
                'Ainda não foi encaminhada. Use "Encaminhar ao órgão".',
                style: tt.bodySmall,
              )
            else
              DemandaEncaminhamentos(
                demandaId: d.id,
                itens: d.encaminhamentos,
                podeResponder: podeStatus,
              ),
          ],
        ),
      if (documentos != null)
        LinhaRecolhivel(
          titulo: 'Documentos',
          resumo: resumoAsync(
            documentos,
            vazio: 'Nenhum documento',
            comDados: (n) => '${resumoDocumentos(n)} · toque para abrir o PDF',
          ),
          filhos: [
            CorpoAsync(
              valor: documentos,
              vazio: 'Nenhum documento gerado para esta demanda.',
              aoTentarDeNovo: () =>
                  ref.invalidate(documentosDaDemandaProvider(d.id)),
              dados: (_) =>
                  DemandaDocumentosCard(demandaId: d.id, embutido: true),
            ),
          ],
        ),
      if (emendas != null)
        LinhaRecolhivel(
          titulo: 'Pedidos de emenda',
          resumo: resumoAsync(
            emendas,
            vazio: 'Nenhum pedido',
            comDados: resumoEmendas,
          ),
          filhos: [
            CorpoAsync(
              valor: emendas,
              vazio: 'Nenhum pedido de emenda para esta demanda.',
              aoTentarDeNovo: () =>
                  ref.invalidate(destinacoesDaDemandaProvider(d.id)),
              dados: (_) => DemandaEmendasCard(demandaId: d.id, embutido: true),
            ),
          ],
        ),
      if (agenda != null)
        LinhaRecolhivel(
          titulo: 'Agenda',
          resumo: resumoAsync(
            agenda,
            vazio: 'Nenhum compromisso',
            comDados: resumoAgenda,
          ),
          filhos: [DemandaAgendaCard(demandaId: d.id, embutido: true)],
        ),
      if (d.vinculos.isNotEmpty)
        LinhaRecolhivel(
          titulo: 'Vínculos',
          resumo: resumoVinculos(d.vinculos.length),
          filhos: [
            for (final o in d.oficiosVinculados)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(o.rotulo, style: tt.bodySmall)),
                    if (o.documentoId != null)
                      BotaoPdfDocumento(documentoId: o.documentoId!),
                  ],
                ),
              ),
            for (final v in d.vinculos.where((v) => !v.startsWith('Ofício ')))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(v, style: tt.bodySmall),
              ),
          ],
        ),
      LinhaRecolhivel(
        titulo: 'Anexos',
        resumo: resumoAnexos(d.anexos.length),
        filhos: [DemandaAnexosSection(demanda: d)],
      ),
      LinhaRecolhivel(
        titulo: 'Histórico',
        resumo: resumoHistorico(d.eventos.length),
        filhos: [
          if (podeEditar) ...[
            DemandaCaixaComentario(demandaId: d.id),
            const SizedBox(height: 12),
          ],
          DemandaTimeline(eventos: d.eventos),
        ],
      ),
    ];
    return GrupoRecolhivel(linhas: linhas);
  }
}
