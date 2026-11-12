import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../domain/previa_teto.dart';
import 'fin_cores.dart';

/// Caixa de aviso colorida (ambar = alerta, rosa = erro).
class CaixaAviso extends StatelessWidget {
  const CaixaAviso({
    super.key,
    required this.cor,
    required this.icone,
    required this.child,
  });
  final Color cor;
  final IconData icone;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.12),
      border: Border.all(color: cor.withValues(alpha: 0.4)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 18, color: cor),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    ),
  );
}

/// Previa de teto em tempo real (antes de salvar).
class PreviaTetoAviso extends StatelessWidget {
  const PreviaTetoAviso({super.key, required this.dados});
  final DadosTeto dados;

  @override
  Widget build(BuildContext context) => CaixaAviso(
    cor: corAtencao,
    icone: Icons.warning_amber_rounded,
    child: Text(
      '${dados.texto} Você poderá confirmar mesmo assim ao salvar.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

class ComprovantePendenteAviso extends StatelessWidget {
  const ComprovantePendenteAviso({super.key});

  @override
  Widget build(BuildContext context) => CaixaAviso(
    cor: corAtencao,
    icone: Icons.attach_file_rounded,
    child: Text(
      'Esta rubrica exige comprovante para marcar como pago: anexe a nota/recibo '
      'ou salve como "Previsto".',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

/// Erro do envio: 409 de teto (com "registrar mesmo assim"), mes fechado,
/// comprovante obrigatorio ou erro generico.
class ErroEnvioAviso extends StatelessWidget {
  const ErroEnvioAviso({
    super.key,
    required this.erro,
    this.onForcar,
    this.enviando = false,
  });
  final ErroFinanceiro erro;
  final VoidCallback? onForcar;
  final bool enviando;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final teto = erro.dadosTeto;
    if (teto != null) {
      return CaixaAviso(
        cor: corEstouro,
        icone: Icons.warning_amber_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(teto.texto, style: tt.bodySmall),
            if (onForcar != null) ...[
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: corEstouro),
                onPressed: enviando ? null : onForcar,
                child: const Text(
                  'Registrar mesmo assim (fica na linha do tempo)',
                ),
              ),
            ],
          ],
        ),
      );
    }
    if (erro.ehMesFechado) {
      return CaixaAviso(
        cor: corEstouro,
        icone: Icons.lock_outline,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${erro.mensagem} Reabra a prestação de contas deste mês para alterar.',
              style: tt.bodySmall,
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () {
                final c = erro.competenciaFechada;
                final mes = (c != null && c.length >= 7)
                    ? '?competencia=${c.substring(0, 7)}'
                    : '';
                context.push('/home/financeiro/prestacoes$mes');
              },
              icon: const Icon(Icons.lock_open_rounded, size: 18),
              label: const Text('Abrir prestações de contas'),
            ),
          ],
        ),
      );
    }
    if (erro.ehComprovanteObrigatorio) {
      return CaixaAviso(
        cor: corEstouro,
        icone: Icons.attach_file_rounded,
        child: Text(erro.mensagem, style: tt.bodySmall),
      );
    }
    return CaixaAviso(
      cor: corEstouro,
      icone: Icons.error_outline,
      child: Text(erro.mensagem, style: tt.bodySmall),
    );
  }
}
