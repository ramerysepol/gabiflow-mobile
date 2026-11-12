import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../../demands/domain/pedido_emenda_logica.dart'
    show formatarReais, valorDeTexto;
import '../../../demands/presentation/widgets/demanda_sheet_base.dart';
import '../../../demands/presentation/widgets/valor_moeda_formatter.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/edicao_logica.dart';
import '../providers/emendas_providers.dart';

/// Edita os dados da destinação. Devolve true se salvou.
Future<bool> mostrarSheetEditarDestinacao(
  BuildContext context, {
  required DestinacaoDetalhe destinacao,
}) async {
  final r = await abrirSheetDemanda<bool>(
    context,
    (_) => _SheetEditar(destinacao: destinacao),
  );
  return r ?? false;
}

class _SheetEditar extends ConsumerStatefulWidget {
  const _SheetEditar({required this.destinacao});
  final DestinacaoDetalhe destinacao;

  @override
  ConsumerState<_SheetEditar> createState() => _State();
}

class _State extends ConsumerState<_SheetEditar> {
  late final EdicaoDestinacao _original = EdicaoDestinacao(
    objeto: widget.destinacao.base.objeto,
    valor: widget.destinacao.base.valor,
    bairro: widget.destinacao.base.bairro ?? '',
    observacoes: widget.destinacao.observacoes ?? '',
    convenio: widget.destinacao.convenioNumero ?? '',
    beneficiariosEstimados: widget.destinacao.beneficiariosEstimados,
  );
  late final _objeto = TextEditingController(text: _original.objeto);
  late final _valor = TextEditingController(
    text: formatarReais(_original.valor!),
  );
  late final _bairro = TextEditingController(text: _original.bairro);
  late final _obs = TextEditingController(text: _original.observacoes);
  late final _convenio = TextEditingController(text: _original.convenio);
  late final _benef = TextEditingController(
    text: _original.beneficiariosEstimados?.toString() ?? '',
  );
  Map<String, String> _erros = const {};
  bool _salvando = false;
  String? _erroApi;

  @override
  void dispose() {
    for (final c in [_objeto, _valor, _bairro, _obs, _convenio, _benef]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final novo = EdicaoDestinacao(
      objeto: _objeto.text,
      valor: valorDeTexto(_valor.text),
      bairro: _bairro.text,
      observacoes: _obs.text,
      convenio: _convenio.text,
      beneficiariosEstimados: int.tryParse(_benef.text.trim()),
    );
    final erros = validarEdicao(novo);
    if (erros.isNotEmpty) {
      setState(() => _erros = erros);
      return;
    }
    final corpo = corpoDaEdicao(_original, novo);
    if (corpo.isEmpty) {
      Navigator.pop(context, false);
      return;
    }
    setState(() {
      _salvando = true;
      _erroApi = null;
    });
    try {
      await ref
          .read(emendasDataSourceProvider)
          .atualizar(widget.destinacao.id, corpo);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erroApi = e is ErroApi ? e.mensagem : mensagemAmigavel(e);
        });
      }
    }
  }

  InputDecoration _dec(String rotulo, {String? chave}) => InputDecoration(
    labelText: rotulo,
    errorText: chave == null ? null : _erros[chave],
    border: const OutlineInputBorder(),
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return DemandaSheetCorpo(
      titulo: 'Editar destinação',
      children: [
        TextField(
          controller: _objeto,
          minLines: 2,
          maxLines: 5,
          decoration: _dec('Objeto', chave: 'objeto'),
        ),
        gap,
        TextField(
          controller: _valor,
          keyboardType: TextInputType.number,
          inputFormatters: [ValorMoedaFormatter()],
          decoration: _dec('Valor', chave: 'valor'),
        ),
        gap,
        TextField(
          controller: _bairro,
          decoration: _dec('Bairro / localidade', chave: 'bairro'),
        ),
        gap,
        TextField(
          controller: _convenio,
          decoration: _dec('Convênio', chave: 'convenio'),
        ),
        gap,
        TextField(
          controller: _benef,
          keyboardType: TextInputType.number,
          decoration: _dec('Beneficiários estimados'),
        ),
        gap,
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 5,
          decoration: _dec('Observações internas'),
        ),
        if (_erroApi != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _erroApi!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 14),
        DemandaBotaoSheet(
          rotulo: 'Salvar',
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
