import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/importacao_model.dart';
import '../../domain/proposicao_form.dart';
import '../../domain/rotas_legislativo.dart';
import '../providers/legislativo_providers.dart';
import '../providers/proposicoes_providers.dart';
import '../widgets/previa_importacao.dart';

/// Importar pelo link: cola a URL do portal, a IA extrai a proposicao,
/// o usuario confere a previa e confirma.
class ImportarLinkPage extends ConsumerStatefulWidget {
  const ImportarLinkPage({super.key});

  @override
  ConsumerState<ImportarLinkPage> createState() => _ImportarLinkPageState();
}

class _ImportarLinkPageState extends ConsumerState<ImportarLinkPage> {
  final _url = TextEditingController();
  bool _extraindo = false;
  bool _confirmando = false;
  PreviaImportacao? _previa;
  String? _erro;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _ler() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _extraindo = true;
      _previa = null;
      _erro = null;
    });
    try {
      final p = await ref
          .read(gestaoDataSourceProvider)
          .previaImportacao(_url.text.trim());
      if (mounted) setState(() => _previa = p);
    } catch (e) {
      if (mounted) {
        setState(
          () => _erro = servidorContinuaTrabalhando(e)
              ? 'A leitura demorou demais. Tente de novo ou cadastre a proposição à mão.'
              : mensagemDeErro(e),
        );
      }
    }
    if (mounted) setState(() => _extraindo = false);
  }

  Future<void> _confirmar(DadosImportacao dados, String relacao) async {
    final previa = _previa;
    if (previa == null) return;
    setState(() => _confirmando = true);
    try {
      final d = await ref
          .read(gestaoDataSourceProvider)
          .confirmarImportacao(
            montarCorpoConfirmacao(
              url: previa.url,
              dados: dados,
              relacao: relacao,
            ),
          );
      ref.invalidate(listaProposicoesProvider);
      ref.invalidate(legislativoPainelProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${d.proposicao.identificacao} salva')),
      );
      context.pushReplacement(rotaProposicao(d.proposicao.id));
    } catch (e) {
      if (mounted) {
        setState(() => _confirmando = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagemDeErro(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoGerenciar))) {
      return const SemPermissao(titulo: 'Importar pelo link');
    }
    final cs = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final urlErro = validarUrlImportacao(_url.text);
    final previa = _previa;
    return Scaffold(
      appBar: AppBar(title: const Text('Importar pelo link')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          children: [
            Text(
              'Cole o endereço da proposição no portal da Casa. A IA lê a página e preenche os campos; você confere antes de salvar.',
              style: tema.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _url,
              enabled: !_extraindo && !_confirmando,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (urlErro == null && !_extraindo) _ler();
              },
              decoration: InputDecoration(
                labelText: 'Endereço da proposição',
                hintText: 'https://…',
                helperText:
                    'Só páginas públicas (http/https). Páginas que exigem login podem não ser lidas.',
                helperMaxLines: 2,
                errorText: _url.text.isEmpty ? null : urlErro,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: (urlErro == null && !_extraindo && !_confirmando)
                  ? _ler
                  : null,
              icon: const Icon(Icons.auto_awesome),
              label: Text(_extraindo ? 'Lendo a página…' : 'Ler com a IA'),
            ),
            if (_extraindo) ...[
              const SizedBox(height: 16),
              _Espera(cor: cs.primary),
            ],
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_erro!, style: TextStyle(color: cs.error)),
              ),
            if (previa != null) ...[
              const SizedBox(height: 20),
              if (previa.dados == null)
                _NaoReconhecida(url: previa.url)
              else
                PreviaImportacaoView(
                  key: ValueKey(previa.url),
                  previa: previa,
                  confirmando: _confirmando,
                  onConfirmar: _confirmar,
                  onCancelar: () => setState(() => _previa = null),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Espera extends StatelessWidget {
  const _Espera({required this.cor});
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(),
        const SizedBox(height: 10),
        Text(
          'A IA está lendo a página e extraindo a proposição e as tramitações. Isso pode levar até 2 minutos; mantenha esta tela aberta.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _NaoReconhecida extends StatelessWidget {
  const _NaoReconhecida({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'A IA não reconheceu uma proposição em $url. Verifique se o link abre a página da proposição (não a lista) ou cadastre à mão.',
          ),
          TextButton(
            onPressed: () => context.pushReplacement(rotaNovaProposicao),
            child: const Text('Cadastrar à mão'),
          ),
        ],
      ),
    );
  }
}
