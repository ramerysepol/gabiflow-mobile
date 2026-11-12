import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_model.dart';
import '../../providers/constituent_provider.dart';

/// Abre a busca de representantes e devolve o escolhido (ou null se fechar).
Future<RepresentanteResumo?> escolherRepresentante(BuildContext context) {
  return showModalBottomSheet<RepresentanteResumo>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _BuscaRepresentanteSheet(),
  );
}

/// Campo que mostra o representante atual; toque abre a busca.
class CampoRepresentante extends StatelessWidget {
  const CampoRepresentante({
    super.key,
    required this.rotulo,
    required this.nome,
    required this.onEscolher,
    required this.onLimpar,
  });

  final String rotulo;
  final String? nome; // nulo = sem representante
  final VoidCallback onEscolher;
  final VoidCallback onLimpar;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEscolher,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: rotulo,
          suffixIcon: nome == null
              ? const Icon(Icons.search_rounded, size: 20)
              : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  tooltip: 'Remover representante',
                  onPressed: onLimpar,
                ),
        ),
        child: Text(
          nome ?? 'Selecione ou busque um representante...',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: nome == null
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : null,
          ),
        ),
      ),
    );
  }
}

class _BuscaRepresentanteSheet extends ConsumerStatefulWidget {
  const _BuscaRepresentanteSheet();

  @override
  ConsumerState<_BuscaRepresentanteSheet> createState() =>
      _BuscaRepresentanteSheetState();
}

class _BuscaRepresentanteSheetState
    extends ConsumerState<_BuscaRepresentanteSheet> {
  Timer? _debounce;
  List<RepresentanteResumo> _itens = const [];
  bool _carregando = true;
  String? _erro;
  int _versao = 0;

  @override
  void initState() {
    super.initState();
    _buscar('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _buscar(String termo) async {
    final minha = ++_versao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(municipeAcoesDataSourceProvider)
          .buscarRepresentantes(termo);
      if (!mounted || minha != _versao) return;
      setState(() {
        _itens = r;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || minha != _versao) return;
      setState(() {
        _erro = mensagemAmigavelMunicipe(e);
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Representante',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Buscar por nome...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (t) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 350),
                () => _buscar(t),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(child: _corpo(tt)),
        ],
      ),
    );
  }

  Widget _corpo(TextTheme tt) {
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_erro != null) {
      return Padding(padding: const EdgeInsets.all(16), child: Text(_erro!));
    }
    if (_itens.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Nenhum representante encontrado'),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      itemCount: _itens.length,
      itemBuilder: (_, i) {
        final r = _itens[i];
        return ListTile(
          dense: true,
          title: Text(r.nome),
          subtitle: r.descricao.isEmpty ? null : Text(r.descricao),
          onTap: () => Navigator.of(context).pop(r),
        );
      },
    );
  }
}
