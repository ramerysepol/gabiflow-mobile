import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/models/constituent_model.dart';
import '../../data/datasources/busca_endereco_service.dart';
import '../../domain/busca_endereco.dart';
import '../../domain/municipe_form_valores.dart';
import '../../domain/payload_municipe.dart';
import '../widgets/form/form_controladores.dart';
import '../widgets/form/secao_detalhes.dart';
import '../widgets/form/secao_endereco.dart';
import '../widgets/form/secao_pessoal.dart';
import '../providers/constituent_provider.dart';

/// Formulário de munícipe (criar/editar).
///
/// Em modo edição, se o model não vier por parâmetro, os dados são buscados
/// pelo id — o formulário NUNCA abre em branco ao editar.
class ConstituentFormPage extends ConsumerWidget {
  const ConstituentFormPage({super.key, this.constituentId, this.existing});

  final String? constituentId;
  final ConstituentModel? existing;

  bool get isEdit => constituentId != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Criação, ou edição com dados já em mãos → direto pro form
    if (!isEdit || existing != null) {
      return _FormScaffold(existing: existing, constituentId: constituentId);
    }

    // Edição sem dados → busca pelo id antes de montar o form
    final async = ref.watch(constituentDetailProvider(constituentId!));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Editar Munícipe')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Editar Munícipe')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 36,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 12),
                const Text('Não foi possível carregar os dados do munícipe'),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () =>
                      ref.invalidate(constituentDetailProvider(constituentId!)),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (model) =>
          _FormScaffold(existing: model, constituentId: constituentId),
    );
  }
}

class _FormScaffold extends ConsumerStatefulWidget {
  const _FormScaffold({required this.existing, required this.constituentId});

  final ConstituentModel? existing;
  final String? constituentId;

  bool get isEdit => constituentId != null;

  @override
  ConsumerState<_FormScaffold> createState() => _FormScaffoldState();
}

class _FormScaffoldState extends ConsumerState<_FormScaffold> {
  final _formKey = GlobalKey<FormState>();

  /// Como o servidor entregou o cadastro. A edição envia só a diferença entre
  /// isto e o que está na tela (ver payload_municipe.dart).
  late final MunicipeFormValores _inicial;
  late MunicipeFormValores _v;
  late final FormControladores _c;
  RepresentanteResumo? _representante;
  bool _buscandoCep = false;
  final _busca = BuscaEnderecoService();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _inicial = e != null
        ? MunicipeFormValores.deModelo(e)
        : const MunicipeFormValores();
    _v = _inicial;
    _c = FormControladores(_inicial);
    _representante = e?.representante;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  MunicipeFormValores _valoresAtuais() =>
      _c.aplicarEm(_v.copyWith(representanteId: _representante?.id));

  /// Preenche o endereço pelo CEP (como o painel) e tenta achar as
  /// coordenadas para gravar junto.
  Future<void> _buscarCep() async {
    final digitos = _c.cep.text.replaceAll(RegExp(r'\D'), '');
    if (digitos.length != 8) {
      _aviso('Informe um CEP com 8 dígitos.');
      return;
    }
    setState(() => _buscandoCep = true);
    try {
      final end = await _busca.buscarCep(digitos);
      if (!mounted) return;
      if (end == null) {
        _aviso('CEP não encontrado.');
        return;
      }
      if (end.logradouro != null) _c.endereco.text = end.logradouro!;
      if (end.bairro != null) _c.bairro.text = end.bairro!;
      if (end.cidade != null) _c.cidade.text = end.cidade!;
      var novo = _v;
      if (end.uf != null && ufsBrasil.contains(end.uf)) {
        novo = novo.copyWith(estado: end.uf);
      }
      final geo = await _busca.geocodificar(
        consultasGeocodificacao(
          rua: _c.endereco.text,
          numero: _c.numero.text,
          cidade: _c.cidade.text,
          uf: novo.estado,
          cep: digitos,
        ),
      );
      if (!mounted) return;
      if (geo != null) {
        novo = novo.copyWith(latitude: geo.lat, longitude: geo.lng);
      }
      setState(() => _v = novo);
    } catch (_) {
      if (mounted) _aviso('Não foi possível consultar o CEP agora.');
    } finally {
      if (mounted) setState(() => _buscandoCep = false);
    }
  }

  void _aviso(String msg, {Color? cor}) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: cor));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.mediumImpact();

    final atual = _valoresAtuais();
    final Map<String, dynamic> body;
    if (widget.isEdit) {
      body = montarPayloadEdicao(_inicial, atual);
      if (body.isEmpty) {
        // Nada mudou: não há o que enviar (o servidor recusaria corpo vazio).
        _aviso('Nenhuma alteração para salvar.');
        context.pop();
        return;
      }
    } else {
      body = montarPayloadCriacao(atual);
    }

    final result = await ref
        .read(constituentFormProvider.notifier)
        .save(body, widget.constituentId);

    if (!mounted) return;

    if (result != null) {
      ref.invalidate(constituentListProvider);
      if (widget.constituentId != null) {
        ref.invalidate(constituentDetailProvider(widget.constituentId!));
      }
      _aviso(
        widget.isEdit
            ? 'Munícipe atualizado com sucesso!'
            : 'Munícipe cadastrado com sucesso!',
        cor: AppColors.successLight,
      );
      // Devolve o munícipe salvo a quem abriu a tela (ex.: cadastro a partir
      // de uma demanda); chamadores que ignoram o retorno seguem iguais.
      context.pop(result);
    } else {
      final err = ref.read(constituentFormProvider).error;
      _aviso(
        err ?? 'Não foi possível salvar. Tente novamente.',
        cor: AppColors.dangerLight,
      );
    }
  }

  void _mudou(MunicipeFormValores novo) => setState(() => _v = novo);

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(constituentFormProvider);
    const espaco = SizedBox(height: AppSpacing.lg);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Editar Munícipe' : 'Novo Munícipe'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              SecaoPessoalForm(c: _c, v: _v, onChanged: _mudou),
              espaco,
              SecaoEnderecoForm(
                c: _c,
                v: _v,
                onChanged: _mudou,
                onBuscarCep: _buscarCep,
                buscandoCep: _buscandoCep,
              ),
              espaco,
              SecaoDetalhesForm(
                c: _c,
                v: _v,
                existente: widget.existing,
                representanteNome: _representante?.nome,
                onChanged: _mudou,
                onRepresentante: (r) => setState(() => _representante = r),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: widget.isEdit ? 'Atualizar' : 'Salvar',
                isLoading: formState.isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
