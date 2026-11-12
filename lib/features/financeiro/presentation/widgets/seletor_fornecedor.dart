import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/cadastro_models.dart';
import '../../domain/formatos.dart';
import '../providers/financeiro_providers.dart';
import 'escolher_opcao.dart';

/// Busca fornecedor no servidor (com debounce). Devolve [Escolha] com o
/// fornecedor, ou valor nulo para limpar. Com [permitirNovo], o ultimo item
/// "Cadastrar novo fornecedor" devolve [Escolha] com [novoFornecedor].
const novoFornecedor = FornecedorResumo(id: -1, nome: '__novo__');

Future<Escolha<FornecedorResumo>?> escolherFornecedor(
  BuildContext context, {
  bool permitirNovo = false,
  bool permitirLimpar = true,
}) => showModalBottomSheet<Escolha<FornecedorResumo>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _SheetFornecedor(
    permitirNovo: permitirNovo,
    permitirLimpar: permitirLimpar,
  ),
);

class _SheetFornecedor extends ConsumerStatefulWidget {
  const _SheetFornecedor({
    required this.permitirNovo,
    required this.permitirLimpar,
  });
  final bool permitirNovo;
  final bool permitirLimpar;
  @override
  ConsumerState<_SheetFornecedor> createState() => _SheetFornecedorState();
}

class _SheetFornecedorState extends ConsumerState<_SheetFornecedor> {
  Timer? _deb;
  List<FornecedorResumo> _itens = const [];
  bool _carregando = true;
  Object? _erro;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _buscar('');
  }

  @override
  void dispose() {
    _deb?.cancel();
    super.dispose();
  }

  Future<void> _buscar(String q) async {
    final meu = ++_seq;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(financeiroDataSourceProvider)
          .fornecedores(q: q, limit: 20);
      if (mounted && meu == _seq) setState(() => _itens = r);
    } catch (e) {
      if (mounted && meu == _seq) setState(() => _erro = e);
    } finally {
      if (mounted && meu == _seq) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Fornecedor', style: tt.titleMedium),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Buscar por nome ou CNPJ…',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
                onChanged: (v) {
                  _deb?.cancel();
                  _deb = Timer(
                    const Duration(milliseconds: 300),
                    () => _buscar(v),
                  );
                },
              ),
            ),
            if (_carregando) const LinearProgressIndicator(minHeight: 2),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (widget.permitirLimpar)
                    ListTile(
                      leading: const Icon(Icons.clear_rounded),
                      title: const Text('Sem fornecedor'),
                      onTap: () => Navigator.pop(
                        context,
                        const Escolha<FornecedorResumo>(null),
                      ),
                    ),
                  if (widget.permitirNovo)
                    ListTile(
                      leading: const Icon(Icons.add_business_outlined),
                      title: const Text('Cadastrar novo fornecedor'),
                      onTap: () => Navigator.pop(
                        context,
                        const Escolha<FornecedorResumo>(novoFornecedor),
                      ),
                    ),
                  if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(mensagemErro(_erro!), style: tt.bodyMedium),
                    ),
                  for (final f in _itens)
                    ListTile(
                      title: Text(f.nome),
                      subtitle: f.documento == null
                          ? null
                          : Text(formatarDocumento(f.documento)),
                      onTap: () =>
                          Navigator.pop(context, Escolha<FornecedorResumo>(f)),
                    ),
                  if (!_carregando && _erro == null && _itens.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Nenhum fornecedor encontrado',
                          style: tt.bodyMedium,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
