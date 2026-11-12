import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/services/app_messenger.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/opcoes_parlamentar.dart';
import '../../domain/parlamentar_modelo.dart';
import '../../domain/permissoes_perfil.dart';
import '../providers/perfil_providers.dart';
import '../widgets/campo_imagem_documento.dart';
import '../widgets/vinculo_tse_card.dart';

/// Dados do Parlamentar — mesmo formulário de settings/parliamentarian.
class ParlamentarPage extends ConsumerWidget {
  const ParlamentarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pode = ref.watch(
      temAlgumaPermissaoProvider([PermissoesPerfil.dadosParlamentar]),
    );
    if (!pode) return const SemPermissao(titulo: 'Dados do Parlamentar');
    return const _Formulario();
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario();

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _numero = TextEditingController();
  final _endereco = TextEditingController();
  final _telefone = TextEditingController();
  final _email = TextEditingController();
  final _slogan = TextEditingController();
  Parlamentar _p = const Parlamentar();
  bool _carregando = true;
  bool _salvando = false;
  String? _erroCarga;

  List<TextEditingController> get _todos => [
    _nome,
    _numero,
    _endereco,
    _telefone,
    _email,
    _slogan,
  ];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    for (final c in _todos) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erroCarga = null;
    });
    try {
      final p = await ref.read(perfilRepositorioProvider).lerParlamentar();
      if (!mounted) return;
      _nome.text = p.nome;
      _numero.text = p.numero;
      _endereco.text = p.endereco;
      _telefone.text = p.telefone;
      _email.text = p.email;
      _slogan.text = p.slogan;
      setState(() {
        _p = p;
        _carregando = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _erroCarga = e.toString();
          _carregando = false;
        });
      }
    }
  }

  Parlamentar _montar() => _p.copyWith(
    nome: _nome.text.trim(),
    numero: _numero.text.trim(),
    endereco: _endereco.text.trim(),
    telefone: _telefone.text.trim(),
    email: _email.text.trim(),
    slogan: _slogan.text.trim(),
  );

  Future<void> _salvar() async {
    final dados = _montar();
    final faltando = dados.camposFaltando();
    if (faltando.isNotEmpty) {
      AppMessenger.mostrar(
        'Por favor, preencha os seguintes campos: ${faltando.join(', ')}',
      );
      _form.currentState?.validate();
      return;
    }
    setState(() => _salvando = true);
    try {
      await ref.read(perfilRepositorioProvider).salvarParlamentar(dados);
      AppMessenger.mostrar('Dados salvos com sucesso');
      if (mounted) context.pop();
    } catch (e) {
      AppMessenger.mostrar(e.toString());
      if (mounted) setState(() => _salvando = false);
    }
  }

  String? _obrig(String? v) =>
      (v ?? '').trim().isEmpty ? 'Campo obrigatório' : null;

  Widget _dropdown(
    String rotulo,
    String valor,
    List<String> opcoes,
    void Function(String) aoMudar,
  ) {
    final itens = {...opcoes, if (valor.isNotEmpty) valor}.toList();
    return DropdownButtonFormField<String>(
      initialValue: valor.isEmpty ? null : valor,
      isExpanded: true,
      decoration: InputDecoration(labelText: '$rotulo *'),
      items: [
        for (final o in itens) DropdownMenuItem(value: o, child: Text(o)),
      ],
      validator: (v) => (v ?? '').isEmpty ? 'Campo obrigatório' : null,
      onChanged: _salvando ? null : (v) => aoMudar(v ?? ''),
    );
  }

  Widget _titulo(String t) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: 8),
    child: Text(
      t,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_carregando) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dados do Parlamentar')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_erroCarga != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dados do Parlamentar')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_erroCarga!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _carregar,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Dados do Parlamentar')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              Text(
                'Informações usadas nos cabeçalhos e rodapés dos documentos. * Campos obrigatórios',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              _titulo('Informações pessoais'),
              TextFormField(
                controller: _nome,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome completo *'),
                validator: _obrig,
              ),
              const SizedBox(height: 12),
              _dropdown(
                'Cargo',
                _p.cargo,
                cargosPoliticos,
                (v) => setState(() => _p = _p.copyWith(cargo: v)),
              ),
              const SizedBox(height: 12),
              _dropdown(
                'Partido',
                _p.partido,
                partidosPoliticos,
                (v) => setState(() => _p = _p.copyWith(partido: v)),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _numero,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Número eleitoral',
                ),
              ),
              _titulo('Dados de contato'),
              TextFormField(
                controller: _endereco,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Endereço de gabinete *',
                ),
                validator: _obrig,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefone'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              _titulo('Visual e identidade'),
              CampoImagemDocumento(
                rotulo: 'Logomarca *',
                valor: _p.logo,
                aoMudar: (v) => setState(() => _p = _p.copyWith(logo: () => v)),
              ),
              const SizedBox(height: 16),
              CampoImagemDocumento(
                rotulo: 'Assinatura',
                valor: _p.assinatura,
                aoMudar: (v) =>
                    setState(() => _p = _p.copyWith(assinatura: () => v)),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _slogan,
                decoration: const InputDecoration(labelText: 'Slogan/Lema'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Exibir texto no cabeçalho do PDF'),
                subtitle: const Text(
                  'Desligado, apenas a logo aparece no cabeçalho dos PDFs',
                ),
                value: _p.mostrarTextoCabecalhoPdf,
                onChanged: (v) => setState(
                  () => _p = _p.copyWith(mostrarTextoCabecalhoPdf: v),
                ),
              ),
              _titulo('Candidato no TSE (dados eleitorais e radar)'),
              VinculoTseCard(
                valor: _p,
                cargoPadrao: _p.cargo,
                onChange: (f) => setState(() => _p = f(_p)),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: _salvando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Salvar configurações'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
