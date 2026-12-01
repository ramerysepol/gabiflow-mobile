import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../agenda/domain/parametros_novo_evento.dart';
import '../../../data/models/demanda_model.dart';
import '../../../domain/detalhe_logica.dart';
import '../demanda_documento_sheet.dart';
import '../demanda_sheet_base.dart';
import '../demanda_sheet_gestao.dart';
import '../demanda_sheet_status.dart';

const _icones = {
  AcaoDetalhe.atribuir: Icons.person_add_alt_1_outlined,
  AcaoDetalhe.encaminhar: Icons.account_balance_outlined,
  AcaoDetalhe.retornar: Icons.reply_rounded,
  AcaoDetalhe.gerarOficio: Icons.description_outlined,
  AcaoDetalhe.anexar: Icons.attach_file_rounded,
  AcaoDetalhe.agendar: Icons.event_rounded,
};

/// Botão principal "Mudar status" e a grade de 3 colunas com as demais ações.
/// Cada ação respeita a permissão/módulo de [permissoes]; a grade se rearranja
/// quando falta alguma.
class DetalheAcoes extends StatelessWidget {
  const DetalheAcoes({
    super.key,
    required this.demanda,
    required this.permissoes,
  });
  final DemandaDetalhe demanda;
  final PermissoesDetalhe permissoes;

  void _abrir(BuildContext context, AcaoDetalhe a) {
    final d = demanda;
    switch (a) {
      case AcaoDetalhe.atribuir:
        abrirSheetDemanda<bool>(
          context,
          (_) => DemandaSheetAtribuir(demanda: d),
        );
      case AcaoDetalhe.encaminhar:
        abrirSheetDemanda<bool>(
          context,
          (_) => DemandaSheetEncaminhar(demanda: d),
        );
      case AcaoDetalhe.retornar:
        abrirSheetDemanda<bool>(
          context,
          (_) => DemandaSheetRetorno(demanda: d),
        );
      case AcaoDetalhe.gerarOficio:
        abrirDocumentoDaDemanda(context, d);
      case AcaoDetalhe.anexar:
        abrirSheetDemanda<bool>(context, (_) => DemandaSheetAnexar(demanda: d));
      case AcaoDetalhe.agendar:
        context.push(
          rotaNovoEvento(
            demandaId: d.id,
            demandaTitulo: d.titulo,
            eleitorId: d.municipe?.id,
            eleitorNome: d.municipe?.nome,
            titulo: d.titulo,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final acoes = acoesDaGrade(permissoes);
    if (!permissoes.status && acoes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (permissoes.status)
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: () => abrirSheetDemanda<bool>(
                context,
                (_) => DemandaSheetStatus(demanda: demanda),
              ),
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Mudar status'),
            ),
          ),
        if (permissoes.status && acoes.isNotEmpty) const SizedBox(height: 8),
        for (var i = 0; i < acoes.length; i += 3) ...[
          if (i > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + 3; j++) ...[
                  if (j > i) const SizedBox(width: 8),
                  Expanded(
                    child: j < acoes.length
                        ? _BotaoGrade(
                            icone: _icones[acoes[j]]!,
                            rotulo: acoes[j].rotulo,
                            aoTocar: () => _abrir(context, acoes[j]),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BotaoGrade extends StatelessWidget {
  const _BotaoGrade({
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
  });
  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: aoTocar,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 68),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 20),
          const SizedBox(height: 6),
          Text(
            rotulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
