import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/form_lancamento.dart';
import '../../domain/nota_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import '../widgets/escolher_anexo.dart';
import '../widgets/fin_estados.dart';
import '../widgets/form_avisos.dart';
import '../widgets/form_campos_complementares.dart';
import '../widgets/form_campos_principais.dart';
import '../widgets/form_comprovante.dart';
import '../widgets/form_fornecedor.dart';

/// Criar (sem [lancamentoId]) ou editar um lancamento.
class LancamentoFormPage extends ConsumerWidget {
  const LancamentoFormPage({
    super.key,
    this.lancamentoId,
    this.tipo,
    this.competencia,
    this.emendaDestinacaoId,
    this.demandaId,
  });

  final int? lancamentoId;
  final String? tipo;
  final String? competencia;
  final int? emendaDestinacaoId;
  final int? demandaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editando = lancamentoId != null;
    final pode = ref.watch(
      temPermissaoProvider(
        editando ? Permissoes.financasEditar : Permissoes.financasCriar,
      ),
    );
    if (!pode)
      return SemPermissao(
        titulo: editando ? 'Editar lançamento' : 'Novo lançamento',
      );
    if (!editando) {
      return _FormCorpo(
        inicial: FormLancamento.vazio(
          tipo: tipo,
          competencia: competencia,
          emendaDestinacaoId: emendaDestinacaoId,
          demandaId: demandaId,
        ),
      );
    }
    final async = ref.watch(lancamentoProvider(lancamentoId!));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Editar lançamento')),
        body: const Padding(
          padding: EdgeInsets.all(16),
          child: FinCarregando(),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Editar lançamento')),
        body: FinErro(
          erro: e,
          onTentar: () => ref.invalidate(lancamentoProvider(lancamentoId!)),
        ),
      ),
      data: (d) =>
          _FormCorpo(inicial: FormLancamento.deLancamento(d), lancamento: d),
    );
  }
}

class _FormCorpo extends ConsumerStatefulWidget {
  const _FormCorpo({required this.inicial, this.lancamento});
  final FormLancamento inicial;
  final LancamentoDetalhe? lancamento;

  @override
  ConsumerState<_FormCorpo> createState() => _FormCorpoState();
}

class _FormCorpoState extends ConsumerState<_FormCorpo> {
  late FormLancamento _form = widget.inicial;
  String? _arquivo;
  String _tipoDoc = 'nota_fiscal';
  ErroFinanceiro? _erro;
  bool _enviando = false;
  bool _lendoNota = false;

  bool get _editando => widget.lancamento != null;

  void _alterar(FormLancamento f) => setState(() {
    _form = f;
    _erro = null;
  });

  /// "Preencher com a nota": envia o anexo para a IA e aplica o que vier,
  /// sem sobrescrever o que ja foi digitado.
  Future<void> _preencherComNota(OrigemNota origem) async {
    var caminho = _arquivo;
    if (origem != OrigemNota.anexo) {
      // Foto nova ou arquivo de texto: lê a nota; foto vira o comprovante se
      // ainda não há anexo.
      caminho = await escolherAnexo(context, switch (origem) {
        OrigemNota.camera => 'camera',
        OrigemNota.galeria => 'galeria',
        _ => 'arquivo',
      }, extensoes: origem == OrigemNota.texto ? extensoesTextoNota : null);
      if (caminho == null || !mounted) return;
      if (_arquivo == null && ehFotoDeNota(nomeDoCaminho(caminho))) {
        setState(() => _arquivo = caminho);
      }
    }
    if (caminho == null || _lendoNota) return;
    setState(() => _lendoNota = true);
    try {
      final r = await ref.read(notaDataSourceProvider).lerArquivo(caminho);
      if (!mounted) return;
      final aviso = avisoSemSugestao(r);
      if (aviso != null) {
        avisar(context, aviso);
        return;
      }
      _alterar(aplicarSugestaoNota(_form, r.sugestao!));
      avisar(context, mensagemPreenchido(r.sugestao!));
    } catch (e) {
      if (mounted) avisar(context, mensagemLeituraNota(e), erro: true);
    } finally {
      if (mounted) setState(() => _lendoNota = false);
    }
  }

  Future<void> _salvar({bool forcar = false}) async {
    final verbas =
        ref.read(saldoProvider(_form.competencia)).valueOrNull?.verbas ??
        const [];
    final d = derivar(
      form: _form,
      lancamento: widget.lancamento,
      temArquivo: _arquivo != null,
      verbas: verbas,
    );
    if (!d.valido) {
      setState(
        () => _erro = const ErroFinanceiro(
          'Preencha rubrica, descrição, valor e competência.',
        ),
      );
      return;
    }
    if (d.exigeFornecedor && _form.tipo == 'despesa' && !_form.temFornecedor) {
      setState(
        () => _erro = const ErroFinanceiro(
          'Esta rubrica exige fornecedor: escolha um cadastrado ou cadastre agora.',
        ),
      );
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final ds = ref.read(lancamentosDataSourceProvider);
      final LancamentoDetalhe r;
      String? avisoAnexo;
      if (_editando) {
        var f = _form;
        final nova = f.fornecedorNovo;
        if (nova != null && nova.nome.trim().isNotEmpty) {
          final criado = await ref
              .read(financeiroDataSourceProvider)
              .criarFornecedor(
                nome: nova.nome.trim(),
                tipo: nova.tipo,
                documento: nova.documento.isEmpty ? null : nova.documento,
              );
          f = f.copiar(fornecedorId: criado.id, fornecedorNovo: null);
          // Já foi criado no servidor: se o PATCH falhar, uma nova tentativa
          // não pode cadastrar o mesmo fornecedor de novo.
          if (mounted) setState(() => _form = f);
        }
        r = await ds.atualizar(
          widget.lancamento!.id,
          montarPayload(f, forcar: forcar, edicao: true),
        );
        if (_arquivo != null) {
          try {
            await ds.anexar(r.id, _arquivo!, _tipoDoc);
          } catch (e) {
            // O lançamento JÁ foi salvo; só o comprovante falhou. Não é falha
            // total: avisa e segue (o anexo se refaz no detalhe).
            avisoAnexo = mensagemErro(e);
          }
        }
      } else {
        r = await ds.criar(
          montarPayload(_form, forcar: forcar),
          arquivo: _arquivo,
          tipoDocumento: _tipoDoc,
        );
      }
      if (!mounted) return;
      financeiroAtualizado(ref, lancamentoId: r.id);
      avisar(
        context,
        avisoAnexo != null
            ? 'Lançamento atualizado, mas o comprovante não foi anexado: '
                  '$avisoAnexo Anexe de novo pelo detalhe.'
            : (_editando ? 'Lançamento atualizado' : 'Lançamento registrado'),
        erro: avisoAnexo != null,
      );
      if (_editando) {
        context.pop(true);
      } else {
        context.pushReplacement('/home/financeiro/lancamentos/${r.id}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = ErroFinanceiro.de(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final saldo = ref.watch(saldoProvider(_form.competencia));
    final verbas = saldo.valueOrNull?.verbas ?? const [];
    final contas = ref.watch(contasProvider).valueOrNull ?? const [];
    final criar = ref.watch(temPermissaoProvider(Permissoes.financasCriar));
    final d = derivar(
      form: _form,
      lancamento: widget.lancamento,
      temArquivo: _arquivo != null,
      verbas: verbas,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar lançamento' : 'Novo lançamento'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          FormCamposPrincipais(
            form: _form,
            alterar: _alterar,
            verbas: verbas,
            editando: _editando,
            rubricaNomeFallback: widget.lancamento?.resumo.rubricaNome,
          ),
          if (saldo.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Não foi possível carregar as rubricas: ${mensagemErro(saldo.error!)}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (d.previaTeto != null) ...[
            const SizedBox(height: 12),
            PreviaTetoAviso(dados: d.previaTeto!),
          ],
          if (d.comprovantePendente) ...[
            const SizedBox(height: 12),
            const ComprovantePendenteAviso(),
          ],
          if (_form.tipo == 'despesa') ...[
            const SizedBox(height: 14),
            FormFornecedor(
              id: _form.fornecedorId,
              nome: _form.fornecedorNome,
              novo: _form.fornecedorNovo,
              obrigatorio: d.exigeFornecedor,
              podeCadastrar: criar,
              onSelecionar: (id, nome) => _alterar(
                _form.copiar(
                  fornecedorId: id,
                  fornecedorNome: nome,
                  fornecedorNovo: null,
                ),
              ),
              onNovo: (n) => _alterar(
                _form.copiar(
                  fornecedorNovo: n,
                  fornecedorId: n == null ? _form.fornecedorId : null,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          FormCamposComplementares(
            form: _form,
            alterar: _alterar,
            contas: contas,
          ),
          if (_form.tipo == 'despesa') ...[
            const SizedBox(height: 8),
            FormComprovante(
              caminho: _arquivo,
              tipo: _tipoDoc,
              exige: d.exigeComprovante,
              onArquivo: (c) => setState(() => _arquivo = c),
              onTipo: (t) => setState(() => _tipoDoc = t),
              onRemover: () => setState(() => _arquivo = null),
              onPreencherNota: criar ? _preencherComNota : null,
              lendoNota: _lendoNota,
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_erro != null) ...[
                ErroEnvioAviso(
                  erro: _erro!,
                  enviando: _enviando,
                  onForcar: _erro!.ehTetoExcedido
                      ? () => _salvar(forcar: true)
                      : null,
                ),
                const SizedBox(height: 8),
              ],
              FilledButton.icon(
                onPressed: _enviando ? null : _salvar,
                icon: _enviando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _editando ? 'Salvar alterações' : 'Salvar lançamento',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
