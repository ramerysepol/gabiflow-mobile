import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../ia_saude/presentation/providers/saldos_ia_provider.dart';
import '../../../ia_saude/presentation/widgets/cartao_creditos_ia.dart';
import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/ia_modelos.dart';
import '../../domain/permissoes_config.dart';
import '../widgets/comuns.dart';
import '../widgets/ia_modulos_card.dart';
import '../widgets/ia_provedor_card.dart';

/// Configurações → Inteligência Artificial: chaves do gabinete por provedor e
/// modelo de cada módulo. O Bot do WhatsApp tem configuração própria e fica de fora.
/// Ver: settings:identity (ou settings:edit). Alterar: settings:edit.
class IaPage extends ConsumerStatefulWidget {
  const IaPage({super.key});

  @override
  ConsumerState<IaPage> createState() => _State();
}

class _State extends ConsumerState<IaPage> {
  ConfigIa? _config;
  String? _erro;
  bool _carregando = true;
  String? _salvandoModulo;
  String? _ocupadoProvedor;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    ref.invalidate(saldosIaProvider);
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final c = await ref.read(iaRepositorioProvider).carregar();
      if (mounted) setState(() => _config = c);
    } on ConfigErro catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _escolher(String modulo, String modelo) async {
    final c = _config!;
    if (c.escolhas[modulo] == modelo) return;
    final anterior = c.escolhas;
    setState(() {
      _salvandoModulo = modulo;
      _config = c.comEscolhas({...anterior, modulo: modelo});
    });
    try {
      final novas = await ref
          .read(iaRepositorioProvider)
          .escolherModelo(modulo, modelo);
      if (!mounted) return;
      setState(() => _config = _config!.comEscolhas({...anterior, ...novas}));
      final rm = c.modulos.firstWhere((m) => m.id == modulo).rotulo;
      final rd = c.modelos.firstWhere((m) => m.id == modelo).rotulo;
      avisar(context, '$rm agora usa $rd');
    } on ConfigErro catch (e) {
      if (!mounted) return;
      setState(() => _config = _config!.comEscolhas(anterior));
      avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _salvandoModulo = null);
    }
  }

  Future<bool> _salvarChave(String provider, String chave) async {
    setState(() => _ocupadoProvedor = provider);
    try {
      final r = await ref
          .read(iaRepositorioProvider)
          .salvarChave(provider, chave);
      if (!mounted) return true;
      setState(() => _config = _config!.comChaves(r.chaves));
      avisar(context, r.mensagem ?? 'Chave salva e validada');
      return true;
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
      return false;
    } finally {
      if (mounted) setState(() => _ocupadoProvedor = null);
    }
  }

  Future<void> _remover(StatusProvedor st) async {
    final ok = await confirmar(
      context,
      titulo: 'Remover a chave?',
      conteudo: Text('Remover a chave ${st.rotulo} do gabinete?'),
      rotuloConfirmar: 'Remover',
      destrutivo: true,
    );
    if (!ok || !mounted) return;
    setState(() => _ocupadoProvedor = st.provider);
    try {
      final chaves = await ref
          .read(iaRepositorioProvider)
          .removerChave(st.provider);
      if (!mounted) return;
      setState(() => _config = _config!.comChaves(chaves));
      avisar(context, 'Chave removida');
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _ocupadoProvedor = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pode = ref.watch(
      temAlgumaPermissaoProvider([
        PermissoesConfig.identidade,
        PermissoesConfig.configEditar,
      ]),
    );
    if (!pode) return const SemPermissao(titulo: 'Inteligência Artificial');
    final podeEditar = ref.watch(
      temPermissaoProvider(PermissoesConfig.configEditar),
    );
    final c = _config;
    return Scaffold(
      appBar: AppBar(title: const Text('Inteligência Artificial')),
      body: _carregando && c == null
          ? const Center(child: CircularProgressIndicator())
          : c == null
          ? EstadoErro(
              mensagem: _erro ?? 'Erro ao carregar.',
              aoTentar: _carregar,
            )
          : RefreshIndicator(
              onRefresh: _carregar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const CaixaAviso(
                    'Modelos Opus e GPT-5.1 têm o raciocínio mais profundo (e maior '
                    'custo). Sonnet e GPT-5 equilibram qualidade e custo. Haiku e os '
                    'modelos mini são os mais rápidos e baratos. Vale na próxima '
                    'consulta. O Bot do WhatsApp tem configuração própria.',
                  ),
                  if (!podeEditar) ...[
                    const SizedBox(height: 8),
                    const CaixaAviso(
                      'Somente quem tem permissão de editar configurações altera '
                      'chaves e modelos. Você está em modo leitura.',
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'PROVEDORES E CHAVES DE API',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c.chaves.politica == 'bloquear'
                        ? 'Sem a chave do gabinete, o provedor fica bloqueado.'
                        : 'Sem a chave do gabinete, o sistema usa a chave do GabiFlow.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  for (final st in c.chaves.provedores)
                    IaProvedorCard(
                      key: ValueKey(st.provider),
                      status: st,
                      podeEditar: podeEditar,
                      ocupado: _ocupadoProvedor != null,
                      aoSalvar: (k) => _salvarChave(st.provider, k),
                      aoRemover: () => _remover(st),
                    ),
                  const CartaoCreditosIa(origem: 'hub'),
                  const SizedBox(height: 8),
                  Text(
                    'MODELO POR MÓDULO',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 8),
                  IaModulosLista(
                    config: c,
                    salvando: _salvandoModulo,
                    podeEditar: podeEditar,
                    aoEscolher: _escolher,
                  ),
                ],
              ),
            ),
    );
  }
}
