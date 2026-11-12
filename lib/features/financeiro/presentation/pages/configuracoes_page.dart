import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/config_models.dart';
import '../../domain/config_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../widgets/config_ceap.dart';
import '../widgets/config_contas.dart';
import '../widgets/config_fechamento.dart';
import '../widgets/config_verbas.dart';
import '../widgets/fin_estados.dart';

/// Configuracoes de Finanças (finances:config): verbas e rubricas, contas,
/// esfera/CEAP e fechamento. Verbas e contas salvam na hora; esfera, CEAP e
/// fechamento ficam num rascunho com o botao Salvar.
class ConfiguracoesPage extends ConsumerStatefulWidget {
  const ConfiguracoesPage({super.key});

  @override
  ConsumerState<ConfiguracoesPage> createState() => _ConfiguracoesPageState();
}

class _ConfiguracoesPageState extends ConsumerState<ConfiguracoesPage> {
  FinanceiroConfig? _original;
  FinanceiroConfig? _rascunho;
  bool _salvando = false;
  int _geracao = 0; // recria os campos de texto ao descartar/salvar

  bool get _alterado =>
      _original != null && _rascunho != null && _original != _rascunho;

  Future<void> _salvar() async {
    final r = _rascunho;
    if (r == null) return;
    setState(() => _salvando = true);
    try {
      final nova = await ref
          .read(ceapDataSourceProvider)
          .salvarConfig(payloadConfig(r));
      if (!mounted) return;
      ref.invalidate(financeiroConfigProvider);
      setState(() {
        _original = nova;
        _rascunho = nova;
        _geracao++;
      });
      avisar(context, 'Configurações salvas.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<bool> _descartarSePreciso() async {
    if (!_alterado) return true;
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Descartar alterações?'),
            content: const Text(
              'Esfera, CEAP e fechamento têm alterações não salvas.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Continuar editando'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Descartar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasConfig))) {
      return const SemPermissao(titulo: 'Configurações de Finanças');
    }
    final async = ref.watch(financeiroConfigProvider);
    // Carrega o rascunho uma vez, quando o servidor responde.
    final dados = async.valueOrNull;
    if (dados != null && _original == null) {
      _original = dados;
      _rascunho = dados;
    }
    return PopScope(
      canPop: !_alterado,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _descartarSePreciso() && context.mounted)
          Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Configurações de Finanças')),
        body: _rascunho == null
            ? async.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: FinCarregando(),
                ),
                error: (e, _) => FinErro(
                  erro: e,
                  onTentar: () => ref.invalidate(financeiroConfigProvider),
                ),
                data: (_) => const SizedBox.shrink(),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  ConfigVerbas(config: _rascunho),
                  const Divider(height: 32),
                  const ConfigContas(),
                  const Divider(height: 32),
                  ConfigCeap(
                    key: ValueKey('ceap-$_geracao'),
                    config: _rascunho!,
                    alterado: _alterado,
                    onAlterar: (c) => setState(() => _rascunho = c),
                  ),
                  const Divider(height: 32),
                  ConfigFechamento(
                    key: ValueKey('fech-$_geracao'),
                    config: _rascunho!,
                    onAlterar: (c) => setState(() => _rascunho = c),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
        bottomNavigationBar: _rascunho == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _alterado
                              ? 'Há alterações não salvas (esfera, CEAP, fechamento, textos).'
                              : 'Tudo salvo.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: _alterado && !_salvando
                            ? () => setState(() {
                                _rascunho = _original;
                                _geracao++;
                              })
                            : null,
                        child: const Text('Descartar'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _alterado && !_salvando ? _salvar : null,
                        icon: _salvando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: const Text('Salvar'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
