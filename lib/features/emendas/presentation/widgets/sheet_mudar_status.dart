import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../../demands/domain/pedido_emenda_logica.dart'
    show formatarReais, valorDeTexto;
import '../../../demands/presentation/widgets/demanda_sheet_base.dart';
import '../../../demands/presentation/widgets/valor_moeda_formatter.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../domain/aviso_status_resultado.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/status_logica.dart';
import '../providers/emendas_providers.dart';
import 'aviso_status_secao.dart';

/// Abre a mudança de status; devolve nulo se o status NÃO mudou. Se mudou mas
/// o aviso de WhatsApp falhou, [ResultadoMudarStatus.aviso] traz o motivo.
Future<ResultadoMudarStatus?> mostrarSheetMudarStatus(
  BuildContext context, {
  required DestinacaoResumo destinacao,
  String? statusInicial,
}) async {
  return abrirSheetDemanda<ResultadoMudarStatus>(
    context,
    (_) =>
        SheetMudarStatus(destinacao: destinacao, statusInicial: statusInicial),
  );
}

class SheetMudarStatus extends ConsumerStatefulWidget {
  const SheetMudarStatus({
    super.key,
    required this.destinacao,
    this.statusInicial,
  });

  final DestinacaoResumo destinacao;
  final String? statusInicial;

  @override
  ConsumerState<SheetMudarStatus> createState() => _State();
}

class _State extends ConsumerState<SheetMudarStatus> {
  late final List<OpcaoStatus> _opcoes = statusAlcancaveis(
    widget.destinacao.status,
  );
  late String _status;
  DateTime _data = DateTime.now();
  late final _valor = TextEditingController(
    text: formatarReais(widget.destinacao.valor),
  );
  final _comentario = TextEditingController();
  final _mensagem = TextEditingController();
  bool _avisar = false;
  int _destinatarios = 0;
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final ini = widget.statusInicial;
    _status = ini != null && _opcoes.any((o) => o.status == ini)
        ? ini
        : (_opcoes.isEmpty ? widget.destinacao.status : _opcoes.first.status);
  }

  @override
  void dispose() {
    _valor.dispose();
    _comentario.dispose();
    _mensagem.dispose();
    super.dispose();
  }

  bool get _retrocesso =>
      _opcoes.where((o) => o.status == _status).firstOrNull?.retrocesso ??
      false;
  bool get _temValor => !_retrocesso && statusComValor.contains(_status);
  bool get _temAviso =>
      !_retrocesso &&
      statusComAviso.contains(_status) &&
      widget.destinacao.solicitante != null;

  Future<void> _confirmar() async {
    final aviso = _temAviso && _avisar;
    final erro = validarMudancaStatus(
      atual: widget.destinacao.status,
      novo: _status,
      comentario: _comentario.text,
      avisar: aviso,
      destinatarios: _destinatarios,
    );
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref
          .read(emendasDataSourceProvider)
          .mudarStatus(
            widget.destinacao.id,
            montarCorpoStatus(
              atual: widget.destinacao.status,
              novo: _status,
              comentario: _comentario.text,
              data: _data,
              valor: _temValor ? valorDeTexto(_valor.text) : null,
              avisar: aviso,
              mensagem: _mensagem.text,
            ),
          );
      if (mounted) Navigator.pop(context, const ResultadoMudarStatus());
    } catch (e) {
      // O status já foi gravado: só o aviso falhou. Fecha como sucesso.
      if (statusAlteradoMasAvisoFalhou(e)) {
        if (mounted) {
          Navigator.pop(
            context,
            ResultadoMudarStatus(aviso: mensagemErroEmenda(e)),
          );
        }
        return;
      }
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = mensagemErroEmenda(e);
        });
      }
    }
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null && mounted) setState(() => _data = d);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.destinacao;
    final cs = Theme.of(context).colorScheme;
    final aviso = _temAviso && _avisar;
    return DemandaSheetCorpo(
      titulo: 'Mudar status',
      subtitulo:
          '${d.objeto.length > 80 ? '${d.objeto.substring(0, 80)}…' : d.objeto} · atual: ${rotulo(rotuloStatusDestinacao, d.status)}',
      children: [
        DropdownButtonFormField<String>(
          initialValue: _status,
          decoration: const InputDecoration(
            labelText: 'Novo status',
            border: OutlineInputBorder(),
            helperText:
                'Cada fase corresponde a um fato documentável: um passo por vez.',
          ),
          items: [
            for (final o in _opcoes)
              DropdownMenuItem(
                value: o.status,
                child: Text(
                  '${rotulo(rotuloStatusDestinacao, o.status)}${o.retrocesso ? ' (voltar)' : ''}',
                ),
              ),
          ],
          onChanged: _enviando
              ? null
              : (v) => setState(() {
                  _status = v ?? _status;
                  _erro = null;
                }),
        ),
        if (!_retrocesso && _status != 'cancelada') ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _enviando ? null : _escolherData,
            icon: const Icon(Icons.event_outlined),
            label: Text('Data do fato: ${formatarData(_data)}'),
          ),
        ],
        if (_temValor) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _valor,
            keyboardType: TextInputType.number,
            inputFormatters: [ValorMoedaFormatter()],
            decoration: InputDecoration(
              labelText: rotuloValorStatus(_status),
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _comentario,
          minLines: 2,
          maxLines: 5,
          maxLength: 5000,
          decoration: InputDecoration(
            labelText:
                'Comentário ${_retrocesso ? '(obrigatório ao voltar)' : '(opcional)'}',
            border: const OutlineInputBorder(),
          ),
        ),
        if (_retrocesso)
          Text(
            'Retrocesso fica registrado na linha do tempo e não aparece na página pública.',
            style: TextStyle(fontSize: 12, color: cs.error),
          ),
        if (_temAviso) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _avisar,
            onChanged: _enviando
                ? null
                : (v) => setState(() {
                    _avisar = v;
                    _erro = null;
                  }),
            title: const Text('Avisar quem pediu pelo WhatsApp?'),
            subtitle: const Text(
              'Usa o modelo configurado para este status; você pode editar.',
            ),
          ),
          if (_avisar)
            AvisoStatusSecao(
              destinacaoId: d.id,
              status: _status,
              controlador: _mensagem,
              aoCarregarDestinatarios: (n) {
                if (mounted) setState(() => _destinatarios = n);
              },
            ),
        ],
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_erro!, style: TextStyle(color: cs.error)),
          ),
        const SizedBox(height: 14),
        DemandaBotaoSheet(
          rotulo: aviso ? 'Mover e avisar' : 'Mover',
          icone: Icons.swap_horiz,
          carregando: _enviando,
          onPressed: _confirmar,
        ),
      ],
    );
  }
}
