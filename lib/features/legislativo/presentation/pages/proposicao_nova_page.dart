import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../domain/proposicao_form.dart';
import '../../domain/rotas_legislativo.dart';
import '../../domain/vocabulario.dart';
import '../providers/legislativo_providers.dart';
import '../providers/proposicoes_providers.dart';
import '../widgets/campo_data.dart';
import '../widgets/seletor_relacao.dart';

/// Cadastro manual de proposicao (Casas sem fonte automatica ou itens que a
/// sincronizacao nao alcanca).
class ProposicaoNovaPage extends ConsumerStatefulWidget {
  const ProposicaoNovaPage({super.key});

  @override
  ConsumerState<ProposicaoNovaPage> createState() => _ProposicaoNovaPageState();
}

class _ProposicaoNovaPageState extends ConsumerState<ProposicaoNovaPage> {
  final _tipo = TextEditingController(text: 'PL');
  final _numero = TextEditingController();
  final _ano = TextEditingController(text: '${DateTime.now().year}');
  final _ementa = TextEditingController();
  final _autoria = TextEditingController();
  final _situacao = TextEditingController();
  final _url = TextEditingController();
  String? _data;
  String _relacao = 'autor';
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    for (final c in [
      _tipo,
      _numero,
      _ano,
      _ementa,
      _autoria,
      _situacao,
      _url,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _problema => validarCadastroManual(
    tipo: _tipo.text,
    numero: _numero.text,
    ano: _ano.text,
    ementa: _ementa.text,
    url: _url.text,
  );

  Future<void> _salvar() async {
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final criada = await ref
          .read(gestaoDataSourceProvider)
          .criarProposicao(
            montarCorpoManual(
              tipo: _tipo.text,
              numero: _numero.text,
              ano: _ano.text,
              ementa: _ementa.text,
              relacao: _relacao,
              autoria: _autoria.text,
              dataApresentacao: _data,
              situacao: _situacao.text,
              urlExterna: _url.text,
            ),
          );
      ref.invalidate(listaProposicoesProvider);
      ref.invalidate(legislativoPainelProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${criada.identificacao} cadastrada')),
      );
      context.pushReplacement(rotaProposicao(criada.id));
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = mensagemDeErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoGerenciar))) {
      return const SemPermissao(titulo: 'Nova proposição');
    }
    final ident = montarIdentificacao(_tipo.text, _numero.text, _ano.text);
    final problema = _problema;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nova proposição manual')),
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
              'Para Casas sem fonte automática ou proposições que a sincronização não alcança.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _tipo,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: tiposProposicaoMax,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Tipo (sigla)',
                      counterText: '',
                      suffixIcon: PopupMenuButton<String>(
                        tooltip: 'Siglas comuns',
                        icon: const Icon(Icons.arrow_drop_down_rounded),
                        onSelected: (v) => setState(() => _tipo.text = v),
                        itemBuilder: (_) => [
                          for (final t in tiposProposicaoSugeridos)
                            PopupMenuItem(value: t, child: Text(t)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _numero,
                    keyboardType: TextInputType.number,
                    maxLength: 20,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Número',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _ano,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Ano',
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            if (ident.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Identificação: $ident',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            const SizedBox(height: 12),
            SeletorRelacao(
              valor: _relacao,
              onChanged: (v) => setState(() => _relacao = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ementa,
              minLines: 4,
              maxLines: 8,
              maxLength: 5000,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Ementa',
                hintText: 'Dispõe sobre…',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _autoria,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Autoria',
                hintText: 'Nome do(s) autor(es)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            CampoData(
              rotulo: 'Data de apresentação',
              valor: _data,
              onChanged: (v) => setState(() => _data = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _situacao,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Situação (texto da Casa)',
                hintText: 'ex.: Aguardando parecer da CCJ',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Link no portal da Casa',
                hintText: 'https://…',
                errorText: validarUrlOpcional(_url.text),
              ),
            ),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_erro!, style: TextStyle(color: cs.error)),
              ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: (problema == null && !_salvando) ? _salvar : null,
              icon: const Icon(Icons.save_outlined),
              label: Text(_salvando ? 'Cadastrando…' : 'Cadastrar'),
            ),
            if (problema != null && _ementa.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  problema,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
