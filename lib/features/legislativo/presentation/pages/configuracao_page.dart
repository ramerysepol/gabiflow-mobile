import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/gestao_datasource.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/casa_config_model.dart';
import '../../domain/configuracao_logica.dart';
import '../providers/configuracao_providers.dart';
import '../providers/legislativo_providers.dart';
import '../widgets/config/secao_casa.dart';
import '../widgets/config/secao_parlamentar.dart';
import '../widgets/config/secoes_config.dart';
import '../widgets/estados_legislativo.dart';

/// Configuracao do Legislativo. Quem so tem `legislativo:view` ve em modo
/// leitura (a web exige `manage` para abrir; aqui a leitura e' permitida).
class ConfiguracaoPage extends ConsumerStatefulWidget {
  const ConfiguracaoPage({super.key});

  @override
  ConsumerState<ConfiguracaoPage> createState() => _ConfiguracaoPageState();
}

class _ConfiguracaoPageState extends ConsumerState<ConfiguracaoPage> {
  RascunhoCasa? _rCasa;
  ConfigLegislativo? _rConfig;
  bool _salvando = false;
  bool _detectando = false;
  String? _motivoSugestao;

  GestaoDataSource get _ds => ref.read(gestaoDataSourceProvider);

  void _aviso(String t) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
    }
  }

  void _mudar(VoidCallback f) => setState(f);

  bool _casaAlterada(Casa c) => _rCasa != null && _rCasa!.diferenteDe(c);
  bool _configAlterada(ConfigLegislativo c) =>
      _rConfig != null && _rConfig != c;

  Future<void> _salvar(Casa casa, ConfigLegislativo config) async {
    final erro = _rCasa == null ? null : validarRascunhoCasa(_rCasa!);
    if (erro != null) {
      _aviso(erro);
      return;
    }
    setState(() => _salvando = true);
    try {
      if (_casaAlterada(casa)) {
        final nova = await _ds.salvarCasa(_rCasa!.toCorpo());
        _rCasa = RascunhoCasa.de(nova);
        ref.invalidate(casaProvider);
      }
      if (_configAlterada(config)) {
        final nova = await _ds.salvarConfig(corpoConfig(_rConfig!));
        _rConfig = nova;
        ref.invalidate(configLegislativoProvider);
      }
      ref.invalidate(legislativoPainelProvider);
      _aviso('Configuração salva');
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
    if (mounted) setState(() => _salvando = false);
  }

  Future<void> _detectar(Casa casa) async {
    final r = _rCasa!;
    setState(() => _detectando = true);
    try {
      final s = await _ds.sugerirFonte(
        r.esfera,
        uf: casa.uf,
        municipio: casa.municipio,
      );
      if (!mounted) return;
      setState(() {
        _rCasa = r.comSugestao(r.esfera, s);
        _motivoSugestao =
            '${s.motivo}${s.tentativas.isNotEmpty ? ' (testado: ${s.tentativas.join(', ')})' : ''}.';
      });
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
    if (mounted) setState(() => _detectando = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Configuração');
    }
    final editavel = ref.watch(
      temPermissaoProvider(Permissoes.legislativoGerenciar),
    );
    final casaAsync = ref.watch(casaProvider);
    final configAsync = ref.watch(configLegislativoProvider);
    final erro = casaAsync.error ?? configAsync.error;
    Widget corpo;
    if (erro != null) {
      corpo = ErroLegislativoView(
        mensagem: mensagemDeErro(erro),
        onTentar: () {
          ref.invalidate(casaProvider);
          ref.invalidate(configLegislativoProvider);
        },
      );
    } else if (!casaAsync.hasValue || !configAsync.hasValue) {
      corpo = const CarregandoLegislativo(linhas: 4, altura: 160);
    } else {
      final casa = casaAsync.requireValue;
      final config = configAsync.requireValue;
      _rCasa ??= RascunhoCasa.de(casa);
      _rConfig ??= config;
      corpo = _Formulario(
        estado: this,
        casa: casa,
        config: config,
        editavel: editavel,
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Configuração do Legislativo')),
      body: corpo,
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({
    required this.estado,
    required this.casa,
    required this.config,
    required this.editavel,
  });
  final _ConfiguracaoPageState estado;
  final Casa casa;
  final ConfigLegislativo config;
  final bool editavel;

  @override
  Widget build(BuildContext context) {
    final e = estado;
    final r = e._rCasa!;
    final c = e._rConfig!;
    final casaAlt = e._casaAlterada(casa);
    final alterado = casaAlt || e._configAlterada(config);
    void atualizar(VoidCallback f) => e._mudar(f);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (!editavel)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Modo leitura: salvar exige a permissão de gerenciar o Legislativo.',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              SecaoCasa(
                casa: casa,
                rascunho: r,
                editavel: editavel,
                detectando: e._detectando,
                sugestaoMotivo: e._motivoSugestao,
                onEsfera: (v) => atualizar(() => e._rCasa = r.comEsfera(v)),
                onFonte: (v) => atualizar(() => e._rCasa = r.comFonte(v)),
                onReceita: (v) => atualizar(
                  () => e._rCasa = r.copyWith(receitaHtml: () => v),
                ),
                onUrl: (v) =>
                    atualizar(() => e._rCasa = r.copyWith(urlBase: () => v)),
                onDetectar: () => e._detectar(casa),
              ),
              const SizedBox(height: 12),
              SecaoParlamentar(
                rascunho: r,
                editavel: editavel,
                alterado: casaAlt,
                onBuscar: e._ds.buscarParlamentarCasa,
                onTestar: e._ds.testarFonte,
                onEscolher: (p) => atualizar(
                  () => e._rCasa = r.copyWith(
                    idParlamentar: () => p.idExterno,
                    nomeParlamentar: () => p.nome,
                    extraParlamentar: () => p.extra,
                  ),
                ),
                onInformar: (id, nome) => atualizar(
                  () => e._rCasa = r.copyWith(
                    idParlamentar: () => id.isEmpty ? null : id,
                    nomeParlamentar: () => nome.isEmpty ? null : nome,
                  ),
                ),
                onLimpar: () => atualizar(
                  () => e._rCasa = r.copyWith(
                    idParlamentar: () => null,
                    nomeParlamentar: () => null,
                    extraParlamentar: () => null,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SecaoAnos(
                anos: c.anos,
                editavel: editavel,
                onChanged: (v) =>
                    atualizar(() => e._rConfig = c.copyWith(anos: v)),
              ),
              const SizedBox(height: 12),
              SecaoAlertas(
                config: c,
                editavel: editavel,
                onChanged: (v) => atualizar(() => e._rConfig = v),
              ),
              const SizedBox(height: 12),
              SecaoBandeiras(
                bandeiras: c.bandeiras,
                editavel: editavel,
                onChanged: (v) =>
                    atualizar(() => e._rConfig = c.copyWith(bandeiras: v)),
              ),
              const SizedBox(height: 12),
              SecaoBriefingConfig(
                config: c,
                editavel: editavel,
                onChanged: (v) => atualizar(() => e._rConfig = v),
              ),
            ],
          ),
        ),
        if (editavel)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      alterado ? 'Há alterações não salvas.' : 'Tudo salvo.',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: (!alterado || e._salvando)
                        ? null
                        : () => atualizar(() {
                            e._rCasa = RascunhoCasa.de(casa);
                            e._rConfig = config;
                            e._motivoSugestao = null;
                          }),
                    child: const Text('Descartar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (!alterado || e._salvando)
                        ? null
                        : () => e._salvar(casa, config),
                    child: Text(e._salvando ? 'Salvando…' : 'Salvar'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
