import 'package:flutter/material.dart';

import '../../../data/models/opcao_cadastro_model.dart';

/// Erro dos formulários de cadastro/edição. No 409 (duplicidade) oferece o
/// atalho para o registro que já existe: "Usar X" ou, se estiver desativado
/// e a pessoa puder reativar, "Reativar e usar X".
class AvisoCadastroExistente extends StatelessWidget {
  const AvisoCadastroExistente({
    super.key,
    required this.erro,
    this.existente,
    this.ocupado = false,
    required this.aoUsar,
    this.aoReativar,
  });

  final String? erro;
  final CadastroExistente? existente;
  final bool ocupado;
  final ValueChanged<CadastroExistente> aoUsar;

  /// Nulo = sem permissão de reativar (não oferece o botão).
  final ValueChanged<CadastroExistente>? aoReativar;

  @override
  Widget build(BuildContext context) {
    if (erro == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final e = existente;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(erro!, style: TextStyle(color: cs.error)),
          if (e != null && e.ativo)
            OutlinedButton(
              onPressed: ocupado ? null : () => aoUsar(e),
              child: Text('Usar "${e.nome}"'),
            ),
          if (e != null && !e.ativo && e.id != null && aoReativar != null)
            OutlinedButton(
              onPressed: ocupado ? null : () => aoReativar!(e),
              child: Text('Reativar e usar "${e.nome}"'),
            ),
        ],
      ),
    );
  }
}
