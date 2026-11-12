import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/sessao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/sessoes_logica.dart';
import '../providers/legislativo_providers.dart';
import '../widgets/estados_legislativo.dart';
import '../widgets/painel_listas.dart';

/// Sessoes por periodo, agrupadas em proximas e ja realizadas.
class SessoesListaPage extends ConsumerStatefulWidget {
  const SessoesListaPage({super.key});

  @override
  ConsumerState<SessoesListaPage> createState() => _SessoesListaPageState();
}

class _SessoesListaPageState extends ConsumerState<SessoesListaPage> {
  late PeriodoParams _periodo = _doAtalho(0);
  int? _atalho = 0;

  PeriodoParams _doAtalho(int i) {
    final a = atalhosPeriodo(DateTime.now())[i];
    return (de: a.de, ate: a.ate);
  }

  Future<void> _escolherIntervalo() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(
        start: DateTime.tryParse(_periodo.de) ?? DateTime.now(),
        end: DateTime.tryParse(_periodo.ate) ?? DateTime.now(),
      ),
    );
    if (r != null) {
      setState(() {
        _atalho = null;
        _periodo = (de: paraDataApi(r.start), ate: paraDataApi(r.end));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Sessões');
    }
    final async = ref.watch(sessoesPeriodoProvider(_periodo));
    final atalhos = atalhosPeriodo(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Sessões e pauta')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                for (var i = 0; i < atalhos.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(atalhos[i].rotulo),
                      selected: _atalho == i,
                      onSelected: (_) => setState(() {
                        _atalho = i;
                        _periodo = _doAtalho(i);
                      }),
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.date_range_rounded, size: 16),
                  label: Text(
                    _atalho == null
                        ? '${_periodo.de.split('-').reversed.join('/')} a ${_periodo.ate.split('-').reversed.join('/')}'
                        : 'Outro período',
                  ),
                  onPressed: _escolherIntervalo,
                ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const CarregandoLegislativo(altura: 110),
              error: (e, _) => ErroLegislativoView(
                mensagem: mensagemDeErro(e),
                onTentar: () =>
                    ref.invalidate(sessoesPeriodoProvider(_periodo)),
              ),
              data: (sessoes) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(sessoesPeriodoProvider(_periodo));
                  await ref
                      .read(sessoesPeriodoProvider(_periodo).future)
                      .catchError((_) => <SessaoResumo>[]);
                },
                child: _Lista(sessoes: sessoes),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.sessoes});
  final List<SessaoResumo> sessoes;

  @override
  Widget build(BuildContext context) {
    if (sessoes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          VazioLegislativo(
            icone: Icons.event_busy_outlined,
            titulo: 'Nenhuma sessão no período',
            descricao:
                'As sessões são importadas da Casa a cada sincronização. Ajuste o período ou sincronize no painel.',
          ),
        ],
      );
    }
    final g = agruparSessoes(sessoes, paraDataApi(DateTime.now()));
    Widget grupo(
      String titulo,
      List<SessaoResumo> itens, {
      bool passada = false,
    }) => itens.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                child: Text(
                  titulo.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final s in itens)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: SessaoTile(sessao: s, destaquePassada: passada),
                  ),
                ),
            ],
          );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '${plural(sessoes.length, 'sessão', 'sessões')} no período',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        grupo('Próximas', g.proximas),
        grupo('Já realizadas', g.passadas, passada: true),
      ],
    );
  }
}
