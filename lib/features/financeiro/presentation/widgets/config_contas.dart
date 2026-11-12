import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/cadastro_models.dart';
import '../../domain/config_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';
import 'fin_sheet.dart';

/// Secao "Contas" das configuracoes: corrente, cartao, caixa...
class ConfigContas extends ConsumerWidget {
  const ConfigContas({super.key});

  void _mudou(WidgetRef ref) {
    ref.invalidate(contasConfigProvider);
    ref.invalidate(contasProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final contas = ref.watch(contasConfigProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Contas', style: tt.titleMedium)),
            TextButton.icon(
              onPressed: () async {
                if (await _abrirForm(context) == true) _mudou(ref);
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nova conta'),
            ),
          ],
        ),
        Text(
          'De onde o dinheiro sai: conta corrente do gabinete, cartão corporativo, caixa.',
          style: tt.bodySmall,
        ),
        contas.when(
          loading: () => const FinCarregando(blocos: 1, altura: 70),
          error: (e, _) => FinErro(
            erro: e,
            onTentar: () => ref.invalidate(contasConfigProvider),
          ),
          data: (lista) => lista.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Nenhuma conta.'),
                )
              : Column(
                  children: [
                    for (final c in lista)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(c.nome),
                        subtitle: Text(
                          [
                            tiposConta[c.tipo] ?? c.tipo,
                            if (c.banco != null) c.banco!,
                          ].join(' · '),
                        ),
                        trailing: c.ativo
                            ? null
                            : const FinChip('Inativa', corNeutra),
                        onTap: () async {
                          if (await _abrirForm(context, conta: c) == true)
                            _mudou(ref);
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

Future<bool?> _abrirForm(BuildContext context, {ContaFinanceira? conta}) =>
    abrirSheetFin<bool>(context, (_) => _SheetConta(conta: conta));

class _SheetConta extends ConsumerStatefulWidget {
  const _SheetConta({this.conta});
  final ContaFinanceira? conta;

  @override
  ConsumerState<_SheetConta> createState() => _SheetContaState();
}

class _SheetContaState extends ConsumerState<_SheetConta> {
  late final _nome = TextEditingController(text: widget.conta?.nome ?? '');
  late final _banco = TextEditingController(text: widget.conta?.banco ?? '');
  late String _tipo = widget.conta?.tipo ?? 'corrente';
  late bool _ativa = widget.conta?.ativo ?? true;
  bool _salvando = false;
  String? _erro;

  bool get _edicao => widget.conta != null;

  @override
  void dispose() {
    _nome.dispose();
    _banco.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_nome.text.trim().length < 2) {
      setState(() => _erro = 'Informe o nome da conta (mínimo 2 letras).');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final payload = {
      'nome': _nome.text.trim(),
      'tipo': _tipo,
      'banco': _banco.text.trim().isEmpty ? null : _banco.text.trim(),
      if (_edicao) 'ativo': _ativa,
    };
    try {
      final ds = ref.read(cadastrosDataSourceProvider);
      if (_edicao) {
        await ds.atualizarConta(widget.conta!.id, payload);
      } else {
        await ds.criarConta(payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = mensagemErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FinSheetCorpo(
    titulo: _edicao ? 'Editar conta' : 'Nova conta',
    children: [
      TextField(
        controller: _nome,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Nome *',
          hintText: 'Ex.: Cartão corporativo',
        ),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        initialValue: _tipo,
        decoration: const InputDecoration(labelText: 'Tipo'),
        items: [
          for (final e in tiposConta.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: (v) => setState(() => _tipo = v ?? _tipo),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _banco,
        decoration: const InputDecoration(labelText: 'Banco'),
      ),
      if (_edicao)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Conta ativa'),
          value: _ativa,
          onChanged: (v) => setState(() => _ativa = v),
        ),
      if (_erro != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _erro!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 12),
      FinBotaoSheet(
        rotulo: _edicao ? 'Salvar' : 'Criar conta',
        icone: Icons.save_outlined,
        carregando: _salvando,
        onPressed: _salvar,
      ),
    ],
  );
}
