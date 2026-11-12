import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../../demands/domain/pedido_emenda_logica.dart' show preencherPedido;
import '../../../demands/presentation/providers/demanda_providers.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/erro_detalhes.dart';
import '../../domain/nova_destinacao_logica.dart';
import '../../domain/operacao_longa.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/emendas_providers.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/nova_passo_beneficiario.dart';
import '../widgets/nova_passo_emenda.dart';
import '../widgets/nova_passo_pedido.dart';
import '../widgets/sheet_emenda_form.dart';

/// Assistente "Nova destinação" em 3 passos: emenda, beneficiário e pedido.
/// Aceita demandaId, eleitorId, liderancaId e emendaId na rota.
class DestinacaoNovaPage extends ConsumerStatefulWidget {
  const DestinacaoNovaPage({
    super.key,
    this.demandaId,
    this.eleitorId,
    this.liderancaId,
    this.emendaId,
  });

  final int? demandaId;
  final int? eleitorId;
  final int? liderancaId;
  final int? emendaId;

  @override
  ConsumerState<DestinacaoNovaPage> createState() => _State();
}

class _State extends ConsumerState<DestinacaoNovaPage> {
  final _f = NovaDestinacaoForm();
  int _passo = 1;
  final Set<int> _tentou = {};
  bool _salvando = false;
  bool _carregandoOrigem = false;

  @override
  void initState() {
    super.initState();
    _f
      ..emendaId = widget.emendaId
      ..eleitorId = widget.eleitorId
      ..liderancaId = widget.liderancaId
      ..demandaId = widget.demandaId;
    if (widget.liderancaId != null) _f.origem = 'lideranca';
    if (widget.emendaId != null) _passo = 2;
    if (widget.demandaId != null) {
      _carregandoOrigem = true;
      _prefillDemanda(widget.demandaId!);
    }
  }

  Future<void> _prefillDemanda(int id) async {
    try {
      final d = await ref.read(demandaDetalheProvider(id).future);
      final p = preencherPedido(
        demandaId: d.id,
        titulo: d.titulo,
        descricao: d.descricao,
        area: d.area,
        eleitorId: d.municipe?.id,
        municipeNome: d.municipe?.nome,
        bairro: d.bairro ?? d.municipe?.bairro,
      );
      _f
        ..area = p.area
        ..objeto = p.objeto
        ..bairro = p.bairro
        ..origem = 'demanda'
        ..demandaRotulo = '${d.protocolo} · ${d.titulo}'
        ..eleitorId = _f.eleitorId ?? d.municipe?.id
        ..municipeNome = d.municipe?.nome;
    } catch (_) {
      // Sem a demanda o assistente segue manual; o vínculo (demandaId) fica.
    }
    if (mounted) setState(() => _carregandoOrigem = false);
  }

  Map<String, String> get _erros =>
      _tentou.contains(_passo) ? validarPasso(_passo, _f) : const {};

  void _avancar() {
    setState(() => _tentou.add(_passo));
    if (validarPasso(_passo, _f).isNotEmpty) {
      avisar(context, 'Preencha os campos obrigatórios.');
      return;
    }
    if (_passo < 3) setState(() => _passo++);
  }

  Future<bool> _confirmarForcar(String mensagem) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Valor acima do saldo'),
        content: Text('$mensagem\n\nRegistrar mesmo assim?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Registrar mesmo assim'),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _salvar() async {
    setState(() => _tentou.addAll([1, 2, 3]));
    final pendente = primeiroPassoInvalido(_f);
    if (pendente != null) {
      setState(() => _passo = pendente);
      avisar(context, 'Preencha os campos obrigatórios.');
      return;
    }
    setState(() => _salvando = true);
    final ds = ref.read(emendasDataSourceProvider);
    try {
      var forcar = false;
      while (true) {
        try {
          final criada = await ds.criar(
            _f.emendaId!,
            montarCorpoNova(_f, forcar: forcar),
          );
          emendasAtualizado(ref);
          if (!mounted) return;
          avisar(context, 'Destinação criada');
          context.pushReplacement('/home/emendas/destinacoes/${criada.id}');
          return;
        } on ErroApi catch (e) {
          if (e.codigo == 'SALDO_INSUFICIENTE' &&
              !forcar &&
              await _confirmarForcar(textoSaldoInsuficiente(e))) {
            forcar = true;
            continue;
          }
          rethrow;
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _salvando = false);
        avisar(context, mensagemErroEmenda(e));
      }
    }
  }

  /// Cria o envelope ali mesmo e segue para o beneficiário com ele escolhido.
  Future<void> _criarEnvelope() async {
    final criada = await mostrarSheetEmenda(context);
    if (criada == null || !mounted) return;
    emendasAtualizado(ref);
    setState(() {
      _f.emendaId = criada.id;
      _passo = 2;
    });
    avisar(context, 'Emenda "${criada.base.titulo}" criada');
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasCriar))) {
      return const SemPermissao(titulo: 'Nova destinação');
    }
    final opcoesAsync = ref.watch(opcoesEmendasProvider);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nova destinação')),
      body: opcoesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErroEmenda(
          mensagem: mensagemErroEmenda(e),
          aoTentar: () => ref.invalidate(opcoesEmendasProvider),
        ),
        data: (opcoes) {
          final saldo = opcoes.emendasAbertas
              .where((e) => e.id == _f.emendaId)
              .map((e) => e.saldo)
              .firstOrNull;
          return Column(
            children: [
              _Indicador(
                passo: _passo,
                aoVoltarPara: (p) => setState(() => _passo = p),
              ),
              Expanded(
                child: _carregandoOrigem
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        child: _conteudo(opcoes, saldo),
                      ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    border: Border(top: BorderSide(color: cs.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      OutlinedButton(
                        onPressed: _salvando
                            ? null
                            : () => _passo > 1
                                  ? setState(() => _passo--)
                                  : context.pop(),
                        child: Text(_passo > 1 ? 'Voltar' : 'Cancelar'),
                      ),
                      const Spacer(),
                      if (_passo < 3)
                        FilledButton.icon(
                          onPressed: _avancar,
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Continuar'),
                        )
                      else
                        FilledButton.icon(
                          onPressed: _salvando ? null : _salvar,
                          icon: _salvando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check),
                          label: const Text('Criar destinação'),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _conteudo(OpcoesEmendas opcoes, double? saldo) {
    switch (_passo) {
      case 1:
        return NovaPassoEmenda(
          emendas: opcoes.emendasAbertas,
          escolhida: _f.emendaId,
          erro: _erros['emendaId'],
          aoCriar: _criarEnvelope,
          aoEscolher: (id) => setState(() {
            _f.emendaId = id;
            _passo = 2;
          }),
        );
      case 2:
        return NovaPassoBeneficiario(
          f: _f,
          opcoes: opcoes,
          erros: _erros,
          aoMudar: () => setState(() {}),
        );
      default:
        return NovaPassoPedido(
          f: _f,
          opcoes: opcoes,
          erros: _erros,
          saldo: saldo,
          aoMudar: () => setState(() {}),
        );
    }
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({required this.passo, required this.aoVoltarPara});

  final int passo;
  final ValueChanged<int> aoVoltarPara;

  @override
  Widget build(BuildContext context) {
    const nomes = ['Emenda', 'Beneficiário', 'Pedido'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            ChoiceChip(
              label: Text('${i + 1}  ${nomes[i]}'),
              selected: passo == i + 1,
              onSelected: i + 1 < passo ? (_) => aoVoltarPara(i + 1) : null,
            ),
            if (i < 2) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}
