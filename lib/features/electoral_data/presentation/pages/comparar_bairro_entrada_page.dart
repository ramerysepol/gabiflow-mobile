import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../comparativo_args.dart';
import '../providers/comparativo_bairro_providers.dart';
import '../providers/eleitoral_providers.dart';
import '../widgets/seletor_municipio_sheet.dart';
import '../widgets/seletores_comparativo_sheets.dart';

/// Entrada direta do "Comparar bairro": município, bairro e dois candidatos.
class ComparaBairroEntradaPage extends ConsumerStatefulWidget {
  const ComparaBairroEntradaPage({super.key});

  @override
  ConsumerState<ComparaBairroEntradaPage> createState() =>
      _ComparaBairroEntradaPageState();
}

class _ComparaBairroEntradaPageState
    extends ConsumerState<ComparaBairroEntradaPage> {
  String? _municipioId;
  String? _municipioNome;
  String? _bairro;
  CandidatoBusca? _a;
  CandidatoBusca? _b;

  bool get _pronto =>
      _municipioId != null &&
      _bairro != null &&
      _a != null &&
      _b != null &&
      _a!.sequencial != _b!.sequencial;

  void _escolherMunicipio() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SeletorMunicipioSheet(
        onSelected: (id, nome) => setState(() {
          if (id != _municipioId) _bairro = null;
          _municipioId = id;
          _municipioNome = nome;
        }),
      ),
    );
  }

  Future<void> _escolherBairro() async {
    final nome = await escolherBairro(context, _municipioId!);
    if (nome != null && mounted) setState(() => _bairro = nome);
  }

  Future<void> _escolherCand(bool a) async {
    final c = await escolherCandidato(
      context,
      titulo: a ? 'Candidato A' : 'Candidato B',
    );
    if (c == null || !mounted) return;
    setState(() => a ? _a = c : _b = c);
  }

  void _comparar() {
    context.push(
      '/home/eleitoral/comparar/bairros/secoes',
      extra: ComparativoArgs(
        municipio: _municipioId!,
        nomeMunicipio: _municipioNome!,
        candA: _a!.sequencial,
        candB: _b!.sequencial,
        nomeA: _a!.nomeUrna,
        nomeB: _b!.nomeUrna,
        bairro: _bairro,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final eleicao = ref.watch(selectedElectionProvider);
    final repetido =
        _a != null && _b != null && _a!.sequencial == _b!.sequencial;
    return Scaffold(
      appBar: AppBar(title: const Text('Comparar bairro')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (eleicao != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Eleição: ${eleicao.label}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ),
          _Campo(
            rotulo: 'Município',
            valor: _municipioNome,
            vazio: 'Escolher município',
            icone: Icons.location_city,
            onTap: _escolherMunicipio,
          ),
          _Campo(
            rotulo: 'Bairro',
            valor: _bairro,
            vazio: _municipioId == null
                ? 'Escolha o município primeiro'
                : 'Escolher bairro',
            icone: Icons.holiday_village_outlined,
            onTap: _municipioId == null ? null : _escolherBairro,
          ),
          _Campo(
            rotulo: 'Candidato A',
            valor: _a == null ? null : '${_a!.nomeUrna} · ${_a!.partido}',
            vazio: 'Buscar candidato A',
            icone: Icons.person_search,
            cor: corComparativoA(cs),
            onTap: () => _escolherCand(true),
          ),
          _Campo(
            rotulo: 'Candidato B',
            valor: _b == null ? null : '${_b!.nomeUrna} · ${_b!.partido}',
            vazio: 'Buscar candidato B',
            icone: Icons.person_search,
            cor: corComparativoB(cs),
            onTap: () => _escolherCand(false),
          ),
          if (repetido)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Escolha dois candidatos diferentes.',
                style: TextStyle(fontSize: 12, color: cs.error),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _pronto ? _comparar : null,
            icon: const Icon(Icons.compare_arrows_rounded),
            label: const Text('Comparar'),
          ),
        ],
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({
    required this.rotulo,
    required this.valor,
    required this.vazio,
    required this.icone,
    required this.onTap,
    this.cor,
  });

  final String rotulo;
  final String? valor;
  final String vazio;
  final IconData icone;
  final VoidCallback? onTap;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = cor ?? cs.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: valor != null
                  ? c.withValues(alpha: 0.5)
                  : cs.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(icone, color: onTap == null ? cs.outline : c),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rotulo,
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      valor ?? vazio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: valor != null
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: valor != null
                            ? cs.onSurface
                            : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
