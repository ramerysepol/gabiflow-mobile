import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../ia_saude/presentation/providers/saldos_ia_provider.dart';
import '../../../ia_saude/presentation/widgets/cartao_creditos_ia.dart';
import '../../data/bot_datasource.dart';
import '../../data/gestao_http.dart';
import '../../domain/bot_logica.dart';
import '../../domain/formatacao_gestao.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/aprendizado_providers.dart';
import '../providers/bot_providers.dart';
import '../widgets/bot_cartao.dart';
import '../widgets/bot_conhecimento.dart';
import '../widgets/bot_confirmacao.dart';
import '../widgets/bot_secoes.dart';
import '../widgets/bot_teste_sheet.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/gestao_comuns.dart';

/// Configuracao completa do bot (web: settings/whatsapp-bot). Abre em LEITURA;
/// "Editar" libera os campos; salvar envia so o que mudou, com confirmacao.
class BotConfigPage extends ConsumerStatefulWidget {
  const BotConfigPage({super.key});

  @override
  ConsumerState<BotConfigPage> createState() => _State();
}

class _State extends ConsumerState<BotConfigPage> {
  bool _editando = false;
  bool _salvando = false;
  int _versao = 0;
  Map<String, dynamic> _ed = {};
  String _chaveNova = '';

  void _editar(Map<String, dynamic> atual) => setState(() {
    _ed = {...atual};
    _chaveNova = '';
    _editando = true;
    _versao++;
  });

  void _cancelar() => setState(() {
    _editando = false;
    _chaveNova = '';
    _versao++;
  });

  Future<void> _salvar(LeituraBot l, Map<String, dynamic> orig) async {
    final mudancas = calcularMudancasBot(orig, _ed);
    final chave = _chaveNova.trim();
    if (chave.isNotEmpty && !chaveApiValida(chave)) {
      return avisar(
        context,
        'Chave de API inválida: deve começar com "sk-".',
        erro: true,
      );
    }
    if (mudancas.isEmpty && chave.isEmpty) {
      avisar(context, 'Nada foi alterado.');
      return _cancelar();
    }
    final erro = validarMudancasBot(mudancas);
    if (erro != null) return avisar(context, erro, erro: true);
    final ok = await confirmarMudancasBot(
      context,
      mudancas,
      trocaChave: chave.isNotEmpty,
    );
    if (!ok || !mounted) return;

    setState(() => _salvando = true);
    final ds = ref.read(botDataSourceProvider);
    final corpoBot = corpoDoGrupoBot(mudancas, GrupoBot.bot);
    final corpoIa = corpoDoGrupoBot(
      mudancas,
      GrupoBot.ia,
      chaveApiNova: chave.isEmpty ? null : chave,
    );
    String etapa = '';
    try {
      if (corpoBot.isNotEmpty) {
        etapa = 'configuração do bot';
        await ds.salvarBot(corpoBot);
      }
      if (corpoIa.isNotEmpty) {
        etapa = 'configuração da IA';
        await ds.salvarIa(corpoIa);
      }
      ref.invalidate(botLeituraProvider);
      ref.invalidate(botAtivoProvider);
      if (mounted) {
        avisar(context, 'Configuração salva');
        _cancelar();
      }
    } catch (e) {
      ref.invalidate(botLeituraProvider);
      if (mounted)
        avisar(
          context,
          'Falha ao salvar a $etapa: ${textoErro(e)}',
          erro: true,
        );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _muda(String id, dynamic v) => setState(() => _ed[id] = v);

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.bot))) {
      return const SemPermissao(titulo: 'Bot de atendimento');
    }
    final async = ref.watch(botLeituraProvider);
    final l = async.valueOrNull;
    final orig = l == null ? <String, dynamic>{} : lerValoresBot(l.bot, l.ia);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bot de atendimento'),
        actions: [
          if (l != null && !_editando)
            TextButton(
              onPressed: () => _editar(orig),
              child: const Text('Editar'),
            ),
          if (_editando) ...[
            TextButton(
              onPressed: _salvando ? null : _cancelar,
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: _salvando || l == null ? null : () => _salvar(l, orig),
              child: _salvando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar'),
            ),
          ],
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErroCarregar(
          erro: e,
          onTentar: () => ref.invalidate(botLeituraProvider),
        ),
        data: (dados) => _corpo(dados, _editando ? _ed : orig),
        skipLoadingOnReload: true,
      ),
    );
  }

  Widget _corpo(LeituraBot l, Map<String, dynamic> v) {
    final extras = {
      ...camposDesconhecidosBot(l.bot),
      ...camposDesconhecidosBot(l.ia),
    };
    final resumo = ref.watch(botResumoProvider).valueOrNull;
    final chave = ValueKey('v$_versao');
    const gap = SizedBox(height: AppSpacing.md);
    return RefreshIndicator(
      onRefresh: () async {
        if (_editando) return;
        ref.invalidate(botLeituraProvider);
        ref.invalidate(botResumoProvider);
        ref.invalidate(saldosIaProvider);
        await ref.read(botLeituraProvider.future).then((_) {}, onError: (_) {});
      },
      child: ListView(
        key: chave,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          if (!_editando)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Modo leitura. Toque em "Editar" para alterar.'),
            )
          else
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Editando. Ao salvar, só os campos alterados são enviados, depois de você confirmar.',
                ),
              ),
            ),
          const BotCartao(),
          const CartaoCreditosIa(origem: 'bot'),
          if (resumo != null) _Resumo(resumo),
          OutlinedButton.icon(
            onPressed: () => abrirTesteBot(context),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Testar o bot'),
          ),
          gap,
          SecaoMensagensBot(valores: v, editando: _editando, onMudou: _muda),
          gap,
          SecaoHorariosBot(valores: v, editando: _editando, onMudou: _muda),
          gap,
          SecaoTransferenciaBot(
            valores: v,
            editando: _editando,
            onMudou: _muda,
          ),
          gap,
          SecaoIaBot(
            valores: v,
            editando: _editando,
            onMudou: _muda,
            provedores: l.provedores,
            apiKeyConfigurada: l.apiKeyConfigurada,
            onChaveNova: (s) => _chaveNova = s,
          ),
          gap,
          BotConhecimento(
            artigos: l.artigos,
            editando: _editando,
            aoAlterar: () => ref.invalidate(botLeituraProvider),
          ),
          if (extras.isNotEmpty) ...[
            gap,
            Text(
              '${extras.length} campo(s) adicionais do servidor são preservados e nunca alterados por esta tela.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo(this.r);
  final ResumoBot r;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      'Hoje: ${inteiroPtBr(r.conversasHoje)} conversas, ${inteiroPtBr(r.tokensHoje)} tokens · '
      'Período: ${inteiroPtBr(r.conversasMes)} conversas, ${inteiroPtBr(r.tokensMes)} tokens',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}
