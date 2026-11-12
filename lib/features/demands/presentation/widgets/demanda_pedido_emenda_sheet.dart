import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/emenda_destinacao_model.dart';
import '../../domain/pedido_emenda_logica.dart';
import '../providers/demanda_providers.dart';
import '../providers/emenda_demanda_providers.dart';
import 'pedido_emenda_campos.dart';
import 'pedido_emenda_municipio.dart';
import 'valor_moeda_formatter.dart';

/// Abre o formulário em tela cheia. Devolve true quando o pedido foi criado.
Future<bool?> abrirPedidoEmenda(BuildContext context, DemandaDetalhe d) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => DemandaPedidoEmendaSheet(demanda: d),
    ),
  );
}

/// "Gerar pedido de emenda" a partir da demanda.
class DemandaPedidoEmendaSheet extends ConsumerStatefulWidget {
  const DemandaPedidoEmendaSheet({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  ConsumerState<DemandaPedidoEmendaSheet> createState() => _State();
}

class _State extends ConsumerState<DemandaPedidoEmendaSheet> {
  late final PedidoEmendaForm _f;
  late final TextEditingController _nome, _cnpj, _bairro, _objeto, _obs;
  final _valor = TextEditingController();
  Map<String, String> _erros = {};
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final d = widget.demanda;
    _f = preencherPedido(
      demandaId: d.id,
      titulo: d.titulo,
      descricao: d.descricao,
      area: d.area,
      eleitorId: d.municipe?.id,
      municipeNome: d.municipe?.nome,
      bairro: d.bairro ?? d.municipe?.bairro,
    );
    _nome = TextEditingController(text: _f.beneficiarioNome);
    _cnpj = TextEditingController();
    _bairro = TextEditingController(text: _f.bairro);
    _objeto = TextEditingController(text: _f.objeto);
    _obs = TextEditingController();
  }

  @override
  void dispose() {
    for (final c in [_nome, _cnpj, _bairro, _objeto, _obs, _valor]) {
      c.dispose();
    }
    super.dispose();
  }

  void _sincronizar() {
    _f
      ..beneficiarioNome = _nome.text
      ..cnpj = _cnpj.text
      ..bairro = _bairro.text
      ..objeto = _objeto.text
      ..observacoes = _obs.text
      ..valor = valorDeTexto(_valor.text);
  }

  Future<void> _salvar({bool forcar = false}) async {
    _sincronizar();
    final erros = validarPedido(_f);
    setState(() => _erros = erros);
    if (erros.isNotEmpty) return;
    setState(() => _salvando = true);
    final ds = ref.read(emendaDemandaDataSourceProvider);
    try {
      final criada = await ds.criarDestinacao(
        _f.emendaId!,
        montarCorpoPedido(_f, forcar: forcar),
      );
      ref.invalidate(destinacoesDaDemandaProvider(_f.demandaId));
      ref.invalidate(demandaDetalheProvider(_f.demandaId));
      if (!mounted) return;
      await mostrarPedidoCriado(context, criada);
      if (mounted) Navigator.of(context).pop(true);
    } on SaldoInsuficienteException catch (e) {
      if (mounted && await confirmarExcessoSaldo(context, e.mensagem) == true) {
        return _salvar(forcar: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final r = await showDatePicker(
      context: context,
      initialDate: _f.dataSolicitacao,
      firstDate: DateTime(hoje.year - 5),
      lastDate: DateTime(hoje.year + 2),
    );
    if (r != null) setState(() => _f.dataSolicitacao = r);
  }

  @override
  Widget build(BuildContext context) {
    final op = ref.watch(emendaOpcoesProvider);
    final ehMunicipio = _f.beneficiarioTipo == 'municipio';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedido de emenda'),
        leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
      ),
      body: op.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(mensagemAmigavel(e), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(emendaOpcoesProvider),
                  child: const Text('Tentar de novo'),
                ),
              ],
            ),
          ),
        ),
        data: (o) => _formulario(o, ehMunicipio),
      ),
    );
  }

  Widget _formulario(EmendaOpcoes o, bool ehMunicipio) {
    const gap = SizedBox(height: 14);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text(
          'Demanda ${widget.demanda.protocolo}',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        gap,
        DropdownButtonFormField<int>(
          initialValue: _f.emendaId,
          isExpanded: true,
          decoration: decoracaoPedido(
            'Emenda (envelope) *',
            erro: _erros['emendaId'],
            dica: o.emendasAbertas.isEmpty ? 'Nenhuma emenda aberta' : null,
          ),
          items: [
            for (final e in o.emendasAbertas)
              DropdownMenuItem(
                value: e.id,
                child: Text(
                  '${e.ano} · ${e.titulo} (saldo ${formatarReais(e.saldo)})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _f.emendaId = v),
        ),
        gap,
        DropPedido(
          'Tipo de beneficiário',
          _f.beneficiarioTipo,
          rotuloBeneficiario,
          o.beneficiarioTipos,
          (v) => setState(() => _f.beneficiarioTipo = v),
        ),
        gap,
        TextField(
          controller: _nome,
          textCapitalization: TextCapitalization.words,
          decoration: decoracaoPedido(
            'Nome do beneficiário *',
            erro: _erros['beneficiarioNome'],
          ),
        ),
        if (!ehMunicipio) ...[
          gap,
          TextField(
            controller: _cnpj,
            keyboardType: TextInputType.number,
            maxLength: 18,
            decoration: decoracaoPedido(
              'CNPJ (opcional)',
              erro: _erros['cnpj'],
            ),
          ),
        ],
        gap,
        PedidoEmendaMunicipio(
          recentes: o.municipiosRecentes,
          nome: _f.municipioNome,
          uf: _f.uf,
          obrigatorio: ehMunicipio,
          erro: _erros['municipio'],
          aoEscolher: (ibge, nome, uf) => setState(() {
            _f
              ..municipioIbge = ibge
              ..municipioNome = nome
              ..uf = uf;
            if (ehMunicipio && _nome.text.trim().isEmpty) {
              _nome.text = nomePrefeitura(nome);
            }
          }),
          aoLimpar: () => setState(() {
            _f
              ..municipioIbge = null
              ..municipioNome = null
              ..uf = null;
          }),
        ),
        gap,
        TextField(controller: _bairro, decoration: decoracaoPedido('Bairro')),
        gap,
        DropPedido(
          'Área *',
          _f.area,
          rotuloArea,
          o.areas,
          (v) => setState(() => _f.area = v),
        ),
        gap,
        TextField(
          controller: _objeto,
          minLines: 4,
          maxLines: 8,
          maxLength: objetoMaximo,
          decoration: decoracaoPedido('Objeto *', erro: _erros['objeto']),
        ),
        gap,
        TextField(
          controller: _valor,
          keyboardType: TextInputType.number,
          inputFormatters: [ValorMoedaFormatter()],
          decoration: decoracaoPedido(
            'Valor *',
            erro: _erros['valor'],
            dica: 'R\$ 0,00',
          ),
        ),
        gap,
        DropPedido(
          'Origem do pedido',
          _f.origem,
          rotuloOrigem,
          o.origens,
          (v) => setState(() => _f.origem = v),
        ),
        gap,
        InkWell(
          onTap: _escolherData,
          child: InputDecorator(
            decoration: decoracaoPedido('Data da solicitação'),
            child: Text(
              '${_f.dataSolicitacao.day.toString().padLeft(2, '0')}/'
              '${_f.dataSolicitacao.month.toString().padLeft(2, '0')}/'
              '${_f.dataSolicitacao.year}',
            ),
          ),
        ),
        gap,
        TextField(
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: decoracaoPedido(
            'Beneficiários estimados',
            dica: 'pessoas atendidas',
          ),
          onChanged: (t) => _f.beneficiariosEstimados = int.tryParse(t),
        ),
        gap,
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 5,
          decoration: decoracaoPedido('Observações'),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _salvando ? null : _salvar,
          icon: _salvando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_rounded),
          label: const Text('Gerar pedido de emenda'),
        ),
      ],
    );
  }
}
