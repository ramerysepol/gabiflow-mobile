import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/operacao_longa.dart';
import '../../domain/publicacao_logica.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/envelopes_providers.dart';
import 'emendas_comuns.dart';

/// Pede confirmação e roda a importação do Portal da Transparência (efeito
/// real: cria e atualiza destinações; pode levar minutos). Devolve true se
/// rodou até o fim, com sucesso ou com erro da fonte.
Future<bool> importarComConfirmacao(
  BuildContext context,
  WidgetRef ref, {
  int? ano,
  String rotuloBotao = 'Importar agora',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Importar do Portal da Transparência?'),
      content: Text(
        'Busca a execução das emendas federais${ano == null ? '' : ' de $ano'} '
        '(empenhado, liquidado, pago) e cria ou atualiza destinações, avançando '
        'o status (nunca retrocede). Pode levar alguns minutos.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(rotuloBotao),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  avisar(context, 'Importando… pode levar alguns minutos.');
  try {
    final r = await ref.read(emendasExtrasDsProvider).importar(ano: ano);
    ref.invalidate(importacoesEmendasProvider);
    emendasAtualizado(ref);
    if (context.mounted) avisar(context, resumoImportacao(r));
    return true;
  } catch (e) {
    if (servidorContinuaTrabalhando(e)) {
      // O proxy desistiu, mas a importação segue no servidor: recarrega agora
      // e de novo em alguns segundos, sem mostrar erro.
      ref.invalidate(importacoesEmendasProvider);
      emendasAtualizado(ref);
      if (context.mounted) {
        avisar(
          context,
          'A importação continua no servidor. Atualizando em instantes…',
        );
        emendasAtualizadoDepois(context);
      }
      return true;
    }
    if (context.mounted) avisar(context, mensagemErroEmenda(e));
    return false;
  }
}
