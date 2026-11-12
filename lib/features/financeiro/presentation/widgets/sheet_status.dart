import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/formatos.dart';
import '../../domain/status_logica.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_providers.dart';
import 'campo_toque.dart';
import 'escolher_opcao.dart';
import 'fin_sheet.dart';
import 'form_avisos.dart';
import 'fin_cores.dart';

/// Muda o status (devolve true se mudou). Data/metodo/conta ao realizar e
/// motivo ao cancelar.
Future<bool?> abrirSheetStatus(BuildContext context, LancamentoDetalhe l) =>
    abrirSheetFin<bool>(context, (_) => _SheetStatus(l: l));

class _SheetStatus extends ConsumerStatefulWidget {
  const _SheetStatus({required this.l});
  final LancamentoDetalhe l;
  @override
  ConsumerState<_SheetStatus> createState() => _SheetStatusState();
}

class _SheetStatusState extends ConsumerState<_SheetStatus> {
  late final List<String> _opcoes = statusAlcancaveis(
    widget.l.resumo.tipo,
    widget.l.resumo.status,
  );
  late String _status = _opcoes.isEmpty ? 'previsto' : _opcoes.first;
  late String _data = (widget.l.resumo.pagamento?.length ?? 0) >= 10
      ? widget.l.resumo.pagamento!.substring(0, 10)
      : dataHoje();
  late String? _metodo = widget.l.resumo.metodo;
  late int? _contaId = widget.l.resumo.contaId;
  final _motivo = TextEditingController();
  bool _enviando = false;
  ErroFinanceiro? _erro;

  bool get _realizando => _status == 'pago' || _status == 'recebido';

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_status == 'cancelado' && _motivo.text.trim().isEmpty) {
      setState(
        () => _erro = const ErroFinanceiro('Informe o motivo do cancelamento.'),
      );
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref
          .read(lancamentosDataSourceProvider)
          .mudarStatus(
            widget.l.id,
            status: _status,
            pagamento: _realizando ? _data : null,
            metodo: _realizando ? _metodo : null,
            contaId: _realizando ? _contaId : null,
            motivo: _motivo.text,
          );
      if (!mounted) return;
      financeiroAtualizado(ref, lancamentoId: widget.l.id);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = ErroFinanceiro.de(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.l.resumo;
    final contas = ref.watch(contasProvider).valueOrNull ?? const [];
    final pendente = comprovantePendente(
      tipo: r.tipo,
      statusAlvo: _status,
      exigeComprovante: r.rubricaExigeComprovante,
      qtdDocumentos: r.qtdDocumentos,
    );
    String? nomeConta() {
      for (final c in contas) {
        if (c.id == _contaId) return c.nome;
      }
      return null;
    }

    return FinSheetCorpo(
      titulo: 'Mudar status',
      subtitulo: '${r.descricao} · atual: ${labelStatus[r.status]}',
      children: [
        if (_opcoes.isEmpty)
          const Text('Este lançamento não admite mudança de status.')
        else ...[
          Wrap(
            spacing: 8,
            children: [
              for (final s in _opcoes)
                ChoiceChip(
                  label: Text(labelStatus[s]!),
                  selected: _status == s,
                  onSelected: (_) => setState(() {
                    _status = s;
                    _erro = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_realizando) ...[
            CampoToque(
              rotulo: r.tipo == 'receita'
                  ? 'Data do recebimento'
                  : 'Data do pagamento',
              valor: dataBr(_data),
              icone: Icons.event_available_outlined,
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: lerDia(_data) ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (d != null && mounted) setState(() => _data = dataIso(d));
              },
            ),
            const SizedBox(height: 12),
            CampoToque(
              rotulo: 'Método',
              valor: _metodo == null ? null : labelMetodo[_metodo],
              vazio: '—',
              onTap: () async {
                final x = await escolherOpcao<String>(
                  context,
                  titulo: 'Método',
                  rotuloNenhum: 'Sem método',
                  selecionado: _metodo,
                  opcoes: [
                    for (final e in labelMetodo.entries)
                      OpcaoFin(e.key, e.value),
                  ],
                );
                if (x != null && mounted) setState(() => _metodo = x.valor);
              },
            ),
            const SizedBox(height: 12),
            CampoToque(
              rotulo: 'Conta',
              valor: nomeConta(),
              vazio: '—',
              onTap: () async {
                final x = await escolherOpcao<int>(
                  context,
                  titulo: 'Conta',
                  rotuloNenhum: 'Sem conta',
                  selecionado: _contaId,
                  opcoes: [for (final c in contas) OpcaoFin(c.id, c.nome)],
                );
                if (x != null && mounted) setState(() => _contaId = x.valor);
              },
            ),
            const SizedBox(height: 12),
          ],
          if (pendente) ...[
            CaixaAviso(
              cor: corAtencao,
              icone: Icons.attach_file_rounded,
              child: Text(
                'A rubrica "${r.rubricaNome}" exige comprovante: anexe a nota ou o recibo '
                'em Documentos antes de marcar como pago.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _motivo,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: _status == 'cancelado'
                  ? 'Motivo (obrigatório)'
                  : 'Observação (opcional)',
              hintText: _status == 'cancelado'
                  ? 'Por que este lançamento está sendo cancelado?'
                  : 'Fica registrado na linha do tempo',
            ),
          ),
          if (_status == 'cancelado')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Cancelado deixa de contar no saldo e só pode voltar para "Previsto".',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (_erro != null) ...[
            const SizedBox(height: 12),
            ErroEnvioAviso(erro: _erro!),
          ],
          const SizedBox(height: 16),
          FinBotaoSheet(
            rotulo: 'Confirmar',
            carregando: _enviando,
            perigo: _status == 'cancelado',
            icone: Icons.swap_horiz_rounded,
            onPressed: pendente ? null : _confirmar,
          ),
        ],
      ],
    );
  }
}
