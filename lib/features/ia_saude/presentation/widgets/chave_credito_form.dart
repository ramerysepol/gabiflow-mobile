import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/ia_saude_repositorio.dart';
import '../../domain/numero_usd.dart';
import '../../domain/saldo_ia.dart';
import '../../domain/situacao_ia.dart';
import '../../domain/textos_saude.dart';
import '../providers/saldos_ia_provider.dart';
import '../providers/saude_ia_provider.dart';
import 'cores_alerta_ia.dart';

/// Uma chave dentro do cartão de créditos: situação, números e formulário.
class ChaveCreditoForm extends ConsumerStatefulWidget {
  const ChaveCreditoForm({super.key, required this.chave});

  final ChaveSaldoIa chave;

  @override
  ConsumerState<ChaveCreditoForm> createState() => _Estado();
}

class _Estado extends ConsumerState<ChaveCreditoForm> {
  late final TextEditingController _saldo = TextEditingController(
    text: valorUsdParaCampo(widget.chave.saldoInformadoUsd),
  );
  late final TextEditingController _limite = TextEditingController(
    text: valorUsdParaCampo(widget.chave.alertaAbaixoDeUsd),
  );
  bool _ocupado = false;
  String? _erro;
  String? _ok;

  @override
  void dispose() {
    _saldo.dispose();
    _limite.dispose();
    super.dispose();
  }

  Future<void> _enviar({required bool parar}) async {
    final c = widget.chave;
    double? saldo;
    double? limite;
    if (!parar) {
      final f = validarFormularioSaldo(_saldo.text, _limite.text);
      if (!f.valido) {
        setState(() {
          _erro = f.erro;
          _ok = null;
        });
        return;
      }
      saldo = f.saldo;
      limite = f.limite;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
      _ok = null;
    });
    try {
      await ref
          .read(iaSaudeRepositorioProvider)
          .salvarSaldo(
            origem: c.origem,
            provedor: c.provedor,
            saldoUsd: saldo,
            limiteUsd: limite,
          );
      ref.invalidate(saldosIaProvider);
      ref.read(saudeIaProvider.notifier).atualizar();
      if (!mounted) return;
      setState(() {
        _ok = parar ? 'Acompanhamento desligado.' : 'Saldo salvo.';
        if (parar) {
          _saldo.clear();
          _limite.clear();
        }
      });
    } on IaSaudeErro catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível salvar agora.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.chave;
    final tema = Theme.of(context);
    final rotulo = c.rotulo.isEmpty
        ? '${rotuloOrigem(c.origem)} (${rotuloProvedor(c.provedor)})'
        : c.rotulo;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rotulo,
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _SeloSituacao(situacao: c.situacao),
            ],
          ),
          const SizedBox(height: 6),
          if (!c.editavel)
            const Text(
              'Esta é a chave do GabiFlow: não há saldo para você informar.',
              key: ValueKey('chave_gabiflow'),
            )
          else ...[
            _Resumo(chave: c),
            const SizedBox(height: AppSpacing.sm),
            _campo(
              _saldo,
              'Saldo atual no provedor (US\$)',
              chave: 'campo_saldo',
            ),
            const SizedBox(height: AppSpacing.sm),
            _campo(
              _limite,
              'Avisar quando ficar abaixo de (US\$)',
              chave: 'campo_limite',
              ajuda: 'Vazio = automático: 20% do saldo, mínimo US\$ 1,00.',
            ),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _erro!,
                  key: const ValueKey('erro_creditos'),
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
            if (_ok != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_ok!, key: const ValueKey('ok_creditos')),
              ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  key: const ValueKey('salvar_creditos'),
                  onPressed: _ocupado ? null : () => _enviar(parar: false),
                  child: const Text('Salvar'),
                ),
                if (c.acompanhando)
                  TextButton(
                    key: const ValueKey('parar_acompanhar'),
                    onPressed: _ocupado ? null : () => _enviar(parar: true),
                    child: const Text('Parar de acompanhar'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _campo(
    TextEditingController ctrl,
    String rotulo, {
    required String chave,
    String? ajuda,
  }) {
    return TextField(
      key: ValueKey(chave),
      controller: ctrl,
      enabled: !_ocupado,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: rotulo,
        helperText: ajuda,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _SeloSituacao extends StatelessWidget {
  const _SeloSituacao({required this.situacao});
  final SituacaoIa situacao;

  @override
  Widget build(BuildContext context) {
    final cor = situacao.eProblema
        ? corAlertaIa(context, situacao)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        tituloSituacao(situacao),
        style: TextStyle(color: cor, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({required this.chave});
  final ChaveSaldoIa chave;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    if (!chave.acompanhando) {
      return const Text(
        'Sem acompanhamento: informe o saldo para receber o aviso de créditos baixos.',
        key: ValueKey('sem_acompanhamento'),
      );
    }
    final em = textoDesde(chave.saldoInformadoEm);
    final fracao = chave.fracaoRestante;
    final linhas = <String>[
      'Saldo informado: ${formatarUsd(chave.saldoInformadoUsd!)}'
          '${em == null ? '' : ' em $em'}',
      if (chave.gastoEstimadoUsd != null)
        'Gasto estimado: ${formatarUsd(chave.gastoEstimadoUsd!)}',
      if (chave.restanteEstimadoUsd != null)
        'Restante estimado: ${formatarUsd(chave.restanteEstimadoUsd!)}',
      if (chave.limiteEfetivoUsd != null)
        'Aviso abaixo de: ${formatarUsd(chave.limiteEfetivoUsd!)}'
            '${chave.alertaAbaixoDeUsd == null ? ' (automático)' : ''}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final l in linhas) Text(l, style: tema.textTheme.bodyMedium),
        if (fracao != null) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              key: const ValueKey('barra_restante'),
              value: fracao,
              minHeight: 8,
            ),
          ),
        ],
      ],
    );
  }
}
