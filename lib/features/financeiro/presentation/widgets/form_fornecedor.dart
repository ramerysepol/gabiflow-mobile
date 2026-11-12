import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../domain/form_lancamento.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_providers.dart';
import 'campo_toque.dart';
import 'seletor_fornecedor.dart';

/// Fornecedor do lancamento: busca nos cadastrados ou cadastro na hora (CNPJ
/// preenche nome e cidade pela consulta publica).
class FormFornecedor extends ConsumerStatefulWidget {
  const FormFornecedor({
    super.key,
    required this.id,
    required this.nome,
    required this.novo,
    required this.obrigatorio,
    required this.podeCadastrar,
    required this.onSelecionar,
    required this.onNovo,
  });

  final int? id;
  final String nome;
  final FornecedorNovo? novo;
  final bool obrigatorio;
  final bool podeCadastrar;
  final void Function(int? id, String nome) onSelecionar;
  final ValueChanged<FornecedorNovo?> onNovo;

  @override
  ConsumerState<FormFornecedor> createState() => _FormFornecedorState();
}

class _FormFornecedorState extends ConsumerState<FormFornecedor> {
  final _doc = TextEditingController();
  final _nome = TextEditingController();
  bool _consultando = false;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    _sincronizar();
  }

  @override
  void didUpdateWidget(covariant FormFornecedor old) {
    super.didUpdateWidget(old);
    _sincronizar();
  }

  void _sincronizar() {
    final n = widget.novo;
    if (n == null) return;
    if (soDigitos(_doc.text) != n.documento) {
      _doc.text = formatarDocumento(n.documento);
    }
    if (_nome.text != n.nome) _nome.text = n.nome;
  }

  @override
  void dispose() {
    _doc.dispose();
    _nome.dispose();
    super.dispose();
  }

  Future<void> _escolher() async {
    final r = await escolherFornecedor(
      context,
      permitirNovo: widget.podeCadastrar,
    );
    if (r == null) return;
    final f = r.valor;
    if (f == null) {
      widget.onSelecionar(null, '');
    } else if (identical(f, novoFornecedor)) {
      widget.onNovo(const FornecedorNovo());
    } else {
      widget.onSelecionar(f.id, f.nome);
    }
  }

  Future<void> _consultar(String digitos) async {
    final atual = widget.novo;
    if (digitos.length != 14 || atual == null) return;
    setState(() {
      _consultando = true;
      _aviso = null;
    });
    try {
      final r = await ref
          .read(financeiroDataSourceProvider)
          .consultarCnpj(digitos);
      if (!mounted) return;
      if (r.existente != null) {
        widget.onNovo(null);
        widget.onSelecionar(r.existente!.id, r.existente!.nome);
      } else {
        widget.onNovo(
          atual.copiar(
            nome: atual.nome.isEmpty ? (r.nome ?? '') : atual.nome,
            cidade: r.cidade,
            uf: r.uf,
            tipo: 'pj',
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _aviso = mensagemErro(e));
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.novo;
    if (n == null) {
      return CampoToque(
        rotulo: 'Fornecedor${widget.obrigatorio ? ' *' : ''}',
        valor: widget.id == null ? null : widget.nome,
        vazio: 'Buscar por nome ou CNPJ',
        icone: Icons.search_rounded,
        onTap: _escolher,
        onLimpar: widget.id == null
            ? null
            : () => widget.onSelecionar(null, ''),
      );
    }
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Novo fornecedor', style: tt.labelLarge)),
              IconButton(
                tooltip: 'Cancelar cadastro',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => widget.onNovo(null),
              ),
            ],
          ),
          TextField(
            controller: _doc,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9./-]')),
            ],
            decoration: InputDecoration(
              labelText: 'CNPJ / CPF',
              suffixIcon: _consultando
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
            ),
            onChanged: (v) {
              final d = soDigitos(v);
              widget.onNovo(n.copiar(documento: d));
              _consultar(d);
            },
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(n.tipo),
            initialValue: n.tipo,
            decoration: const InputDecoration(labelText: 'Tipo'),
            items: [
              for (final e in labelTipoFornecedor.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) {
              if (v != null) widget.onNovo(n.copiar(tipo: v));
            },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nome,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nome *'),
            onChanged: (v) => widget.onNovo(n.copiar(nome: v)),
          ),
          if (n.cidade != null || n.uf != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text([?n.cidade, ?n.uf].join('/'), style: tt.bodySmall),
            ),
          if (_aviso != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _aviso!,
                style: tt.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
