import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/fornecedor_models.dart';
import '../../domain/formatos.dart';
import '../../domain/fornecedor_logica.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import 'fin_sheet.dart';

/// Cadastro/edicao de fornecedor. O CNPJ completo preenche os dados publicos.
/// Devolve true quando salvou.
Future<bool?> abrirFormFornecedor(
  BuildContext context, {
  Fornecedor? fornecedor,
}) => abrirSheetFin<bool>(
  context,
  (_) => _SheetFornecedor(fornecedor: fornecedor),
);

class _SheetFornecedor extends ConsumerStatefulWidget {
  const _SheetFornecedor({this.fornecedor});
  final Fornecedor? fornecedor;

  @override
  ConsumerState<_SheetFornecedor> createState() => _SheetFornecedorState();
}

class _SheetFornecedorState extends ConsumerState<_SheetFornecedor> {
  late RascunhoFornecedor _r = widget.fornecedor == null
      ? const RascunhoFornecedor()
      : RascunhoFornecedor.de(widget.fornecedor!);
  late final _doc = TextEditingController(
    text: formatarDocumento(_r.documento),
  );
  late final _nome = TextEditingController(text: _r.nome);
  late final _email = TextEditingController(text: _r.email);
  late final _tel = TextEditingController(text: _r.telefone);
  late final _cidade = TextEditingController(text: _r.cidade);
  late final _uf = TextEditingController(text: _r.uf);
  late final _pix = TextEditingController(text: _r.pixChave);
  late final _obs = TextEditingController(text: _r.observacoes);
  bool _consultando = false;
  bool _salvando = false;
  String? _aviso;
  String? _erro;

  bool get _edicao => widget.fornecedor != null;

  @override
  void dispose() {
    for (final c in [_doc, _nome, _email, _tel, _cidade, _uf, _pix, _obs]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _consultar(String digitos) async {
    if (digitos.length != 14) return;
    setState(() {
      _consultando = true;
      _aviso = null;
    });
    try {
      final c = await ref
          .read(financeiroDataSourceProvider)
          .consultarCnpj(digitos);
      if (!mounted) return;
      final existente = c.existente;
      if (existente != null && existente.id != widget.fornecedor?.id) {
        setState(
          () => _aviso =
              'Já existe o fornecedor “${existente.nome}” com este CNPJ.',
        );
        return;
      }
      if (c.nome == null && c.cidade == null) {
        setState(
          () => _aviso =
              'CNPJ não encontrado na base pública; preencha manualmente.',
        );
        return;
      }
      final novo = mesclarDadosCnpj(
        _r,
        nome: c.nome,
        cidade: c.cidade,
        uf: c.uf,
        email: c.email,
        telefone: c.telefone,
      );
      setState(() {
        _r = novo;
        _nome.text = novo.nome;
        _email.text = novo.email;
        _tel.text = novo.telefone;
        _cidade.text = novo.cidade;
        _uf.text = novo.uf;
      });
    } catch (e) {
      if (mounted) setState(() => _aviso = mensagemErro(e));
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  Future<void> _salvar() async {
    final invalido = validarFornecedor(_r);
    if (invalido != null) {
      setState(() => _erro = invalido);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final ds = ref.read(fornecedoresDataSourceProvider);
      final payload = payloadFornecedor(_r, edicao: _edicao);
      if (_edicao) {
        await ds.atualizar(widget.fornecedor!.id, payload);
      } else {
        await ds.criar(payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = mensagemErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FinSheetCorpo(
      titulo: _edicao ? 'Editar fornecedor' : 'Novo fornecedor',
      children: [
        TextField(
          controller: _doc,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9./-]')),
          ],
          decoration: InputDecoration(
            labelText: 'CNPJ / CPF',
            helperText: 'O CNPJ completo preenche os dados',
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
            setState(() => _r = _r.copiar(documento: d));
            _consultar(d);
          },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          key: ValueKey(_r.tipo),
          initialValue: _r.tipo,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: [
            for (final e in labelTipoFornecedor.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _r = _r.copiar(tipo: v)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _nome,
          textCapitalization: TextCapitalization.words,
          maxLength: 200,
          decoration: const InputDecoration(
            labelText: 'Nome *',
            counterText: '',
          ),
          onChanged: (v) => _r = _r.copiar(nome: v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'E-mail'),
          onChanged: (v) => _r = _r.copiar(email: v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _tel,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Telefone'),
          onChanged: (v) => _r = _r.copiar(telefone: v),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _cidade,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Cidade'),
                onChanged: (v) => _r = _r.copiar(cidade: v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _uf,
                maxLength: 2,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'UF',
                  counterText: '',
                ),
                onChanged: (v) => _r = _r.copiar(uf: v.toUpperCase()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _pix,
          decoration: const InputDecoration(labelText: 'Chave PIX'),
          onChanged: (v) => _r = _r.copiar(pixChave: v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Observações'),
          onChanged: (v) => _r = _r.copiar(observacoes: v),
        ),
        if (_edicao)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ativo'),
            subtitle: const Text(
              'Inativos não aparecem na busca do lançamento',
            ),
            value: _r.ativo,
            onChanged: (v) => setState(() => _r = _r.copiar(ativo: v)),
          ),
        if (_aviso != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _aviso!,
              style: const TextStyle(color: Color(0xFFB45309)),
            ),
          ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_erro!, style: TextStyle(color: cs.error)),
          ),
        const SizedBox(height: 12),
        FinBotaoSheet(
          rotulo: 'Salvar',
          icone: Icons.save_outlined,
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
