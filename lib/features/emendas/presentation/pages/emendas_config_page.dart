import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/config_modelos.dart';
import '../../domain/config_logica.dart';
import '../providers/envelopes_providers.dart';
import '../widgets/config_secao_avisos.dart';
import '../widgets/config_secao_fonte.dart';
import '../widgets/config_secao_prazos.dart';
import '../widgets/config_vinculo_tse.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/importar_acao.dart';

/// Configurações de Emendas. Quem tem emendas:list vê; só emendas:config salva.
class EmendasConfigPage extends ConsumerStatefulWidget {
  const EmendasConfigPage({super.key});

  @override
  ConsumerState<EmendasConfigPage> createState() => _State();
}

class _State extends ConsumerState<EmendasConfigPage> {
  RascunhoConfig? _r;
  ConfigEmendas? _original;
  int _versao = 0;
  bool _salvando = false;

  void _carregar(ConfigEmendas c) {
    _original = c;
    _r = RascunhoConfig(c);
    _versao++;
  }

  Future<void> _salvar() async {
    final r = _r!;
    final erro = validarConfig(r);
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    setState(() => _salvando = true);
    try {
      final nova = await ref
          .read(emendasExtrasDsProvider)
          .salvarConfig(corpoConfig(r));
      ref.invalidate(configEmendasProvider);
      if (mounted) {
        setState(() => _carregar(nova));
        avisar(context, 'Configurações salvas');
      }
    } catch (e) {
      if (mounted) {
        avisar(context, e is ErroApi ? e.mensagem : mensagemAmigavel(e));
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Configurações de Emendas');
    }
    final podeSalvar = ref.watch(
      temPermissaoProvider(Permissoes.emendasConfig),
    );
    final podeImportar = ref.watch(
      temPermissaoProvider(Permissoes.emendasEditar),
    );
    final cfg = ref.watch(configEmendasProvider);
    if (_r == null && cfg.hasValue) _carregar(cfg.value!);

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações de Emendas')),
      body: _corpo(cfg, podeSalvar, podeImportar),
      bottomNavigationBar: _r == null || !podeSalvar ? null : _barra(),
    );
  }

  Widget _corpo(
    AsyncValue<ConfigEmendas> cfg,
    bool podeSalvar,
    bool podeImportar,
  ) {
    final r = _r;
    if (r == null) {
      if (cfg.hasError) {
        final e = cfg.error!;
        return EstadoErroEmenda(
          mensagem: e is ErroApi ? e.mensagem : mensagemAmigavel(e),
          aoTentar: () => ref.invalidate(configEmendasProvider),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    final somenteLeitura = !podeSalvar;
    final alterado = configAlterada(_original!, r);
    void mudou() => setState(() {});
    const gap = SizedBox(height: 12);
    return KeyedSubtree(
      key: ValueKey(_versao),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (somenteLeitura)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Somente leitura: salvar exige a permissão de configurar Emendas.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const ConfigVinculoTse(),
          gap,
          ConfigSecaoFonte(
            r: r,
            chaveConfigurada: _original!.chaveConfigurada,
            somenteLeitura: somenteLeitura,
            podeImportar: podeImportar,
            alterado: alterado,
            aoMudar: mudou,
            aoImportar: () => importarComConfirmacao(
              context,
              ref,
              rotuloBotao: 'Testar e importar',
            ),
          ),
          gap,
          ConfigSecaoAvisos(
            r: r,
            somenteLeitura: somenteLeitura,
            aoMudar: mudou,
          ),
          gap,
          ConfigSecaoPrazos(
            r: r,
            somenteLeitura: somenteLeitura,
            aoMudar: mudou,
          ),
        ],
      ),
    );
  }

  Widget _barra() {
    final alterado = configAlterada(_original!, _r!);
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                alterado ? 'Há alterações não salvas.' : 'Tudo salvo.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: alterado && !_salvando
                  ? () => setState(() => _carregar(_original!))
                  : null,
              child: const Text('Descartar'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: alterado && !_salvando ? _salvar : null,
              icon: _salvando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
