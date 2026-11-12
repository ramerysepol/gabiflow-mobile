import 'package:flutter/material.dart';

import '../../domain/auditoria_modelo.dart';
import 'equipe_comuns.dart';

/// Ações e entidades conhecidas + as que aparecem nos registros carregados
/// (a web monta as opções a partir da página atual).
Future<FiltroAuditoria?> abrirFiltrosAuditoria(
  BuildContext context,
  FiltroAuditoria atual,
  List<LogAuditoria> carregados,
) {
  final acoes = <String>{
    'login',
    'logout',
    'create',
    'update',
    'delete',
    'view',
    for (final l in carregados)
      if (l.acao.isNotEmpty) l.acao,
    if (atual.acao.isNotEmpty) atual.acao,
  };
  final entidades = <String>{
    'auth',
    'user',
    'constituent',
    'demand',
    'document',
    'event',
    'idea',
    'project',
    'finance',
    for (final l in carregados)
      if (l.entidade.isNotEmpty) l.entidade,
    if (atual.entidade.isNotEmpty) atual.entidade,
  };
  return showModalBottomSheet<FiltroAuditoria>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _Filtros(atual: atual, acoes: acoes, entidades: entidades),
  );
}

class _Filtros extends StatefulWidget {
  const _Filtros({
    required this.atual,
    required this.acoes,
    required this.entidades,
  });
  final FiltroAuditoria atual;
  final Set<String> acoes;
  final Set<String> entidades;

  @override
  State<_Filtros> createState() => _State();
}

class _State extends State<_Filtros> {
  late FiltroAuditoria _f = widget.atual;

  Widget _combo(
    String rotulo,
    String valor,
    Map<String, String> itens,
    FiltroAuditoria Function(String) aplicar,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      initialValue: itens.containsKey(valor) ? valor : itens.keys.first,
      isExpanded: true,
      decoration: decoracao(rotulo),
      items: [
        for (final e in itens.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) {
        if (v != null) setState(() => _f = aplicar(v));
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          _combo('Ação', _f.acao, {
            '': 'Todas as ações',
            for (final a in widget.acoes) a: rotuloAcao(a),
          }, (v) => _f.copyWith(acao: v)),
          _combo('Entidade', _f.entidade, {
            '': 'Todas as entidades',
            for (final e in widget.entidades) e: rotuloEntidade(e),
          }, (v) => _f.copyWith(entidade: v)),
          _combo(
            'Período',
            _f.periodo,
            periodosAuditoria,
            (v) => _f.copyWith(periodo: v),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(
                    context,
                    FiltroAuditoria(usuario: widget.atual.usuario),
                  ),
                  child: const Text('Limpar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _f),
                  child: const Text('Aplicar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
