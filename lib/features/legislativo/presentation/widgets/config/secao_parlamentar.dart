import 'package:flutter/material.dart';

import '../../../data/datasources/legislativo_http.dart';
import '../../../data/models/casa_config_model.dart';
import '../../../data/models/monitorado_model.dart';
import '../../../domain/configuracao_logica.dart';
import '../estados_legislativo.dart';

/// Parlamentar na fonte: busca por nome, escolha do candidato, entrada manual
/// (SAPL/portal) e "Testar fonte".
class SecaoParlamentar extends StatefulWidget {
  const SecaoParlamentar({
    super.key,
    required this.rascunho,
    required this.editavel,
    required this.alterado,
    required this.onBuscar,
    required this.onTestar,
    required this.onEscolher,
    required this.onInformar,
    required this.onLimpar,
  });

  final RascunhoCasa rascunho;
  final bool editavel;

  /// Ha alteracoes da Casa nao salvas (o teste usa o que esta salvo).
  final bool alterado;
  final Future<List<ParlamentarExterno>> Function(String nome) onBuscar;
  final Future<ResultadoTesteFonte> Function() onTestar;
  final ValueChanged<ParlamentarExterno> onEscolher;
  final void Function(String id, String nome) onInformar;
  final VoidCallback onLimpar;

  @override
  State<SecaoParlamentar> createState() => _SecaoParlamentarState();
}

class _SecaoParlamentarState extends State<SecaoParlamentar> {
  final _nome = TextEditingController();
  List<ParlamentarExterno>? _candidatos;
  ResultadoTesteFonte? _teste;
  bool _buscando = false;
  bool _testando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (_nome.text.trim().length < 2) {
      setState(() => _erro = 'Digite pelo menos 2 letras do nome');
      return;
    }
    setState(() {
      _buscando = true;
      _erro = null;
    });
    try {
      final r = await widget.onBuscar(_nome.text.trim());
      if (mounted) {
        setState(() {
          _candidatos = r;
          if (r.isEmpty) {
            _erro = 'Nenhum parlamentar encontrado com esse nome na fonte';
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _erro = mensagemDeErro(e));
    }
    if (mounted) setState(() => _buscando = false);
  }

  Future<void> _testar() async {
    setState(() {
      _testando = true;
      _erro = null;
    });
    try {
      final r = await widget.onTestar();
      if (mounted) setState(() => _teste = r);
    } catch (e) {
      if (mounted) setState(() => _erro = mensagemDeErro(e));
    }
    if (mounted) setState(() => _testando = false);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rascunho;
    final tema = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final manual = r.fonte == 'manual';
    final permiteManual = r.fonte == 'sapl' || r.fonte == 'portal_html';
    final id = r.idParlamentar ?? '';
    return SecaoCartao(
      titulo: 'Parlamentar na fonte',
      icone: Icons.how_to_reg_outlined,
      child: manual
          ? Text(
              'Com fonte manual não há busca: as proposições são cadastradas à mão.',
              style: tema.bodySmall,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'A sincronização busca as proposições pelo identificador do parlamentar na fonte.',
                  style: tema.bodySmall,
                ),
                if (widget.editavel) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nome,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _buscar(),
                    decoration: InputDecoration(
                      labelText: 'Nome do parlamentar',
                      hintText: 'ex.: Alan Castro',
                      suffixIcon: IconButton(
                        tooltip: 'Buscar na fonte',
                        onPressed: _buscando ? null : _buscar,
                        icon: _buscando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                ],
                if (_candidatos != null && _candidatos!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      border: Border.all(color: cs.outlineVariant),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final c in _candidatos!)
                          ListTile(
                            dense: true,
                            title: Text(c.nome),
                            subtitle: Text(c.legenda),
                            trailing: c.idExterno == id
                                ? const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                  )
                                : null,
                            onTap: () {
                              widget.onEscolher(c);
                              setState(() => _candidatos = null);
                            },
                          ),
                      ],
                    ),
                  ),
                if (r.fonte == 'sapl')
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'No SAPL o identificador é o id de AUTOR (não o de parlamentar). Se a busca não achar, informe o id manualmente.',
                      style: tema.labelSmall,
                    ),
                  ),
                if (r.fonte == 'portal_html')
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Em portais sem API o identificador vem do próprio portal (id do select da ALBA; nome exato do vereador na Câmara de Salvador).',
                      style: tema.labelSmall,
                    ),
                  ),
                if (widget.editavel &&
                    permiteManual &&
                    _candidatos != null &&
                    _candidatos!.isEmpty) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: id,
                    onChanged: (v) =>
                        widget.onInformar(v, r.nomeParlamentar ?? _nome.text),
                    decoration: const InputDecoration(
                      labelText: 'Identificador na fonte (manual)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: r.nomeParlamentar,
                    onChanged: (v) => widget.onInformar(id, v),
                    decoration: const InputDecoration(
                      labelText: 'Nome na fonte',
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    id.isEmpty
                        ? 'Nenhum parlamentar selecionado.'
                        : '${r.nomeParlamentar ?? 'Parlamentar'} · id $id',
                  ),
                ),
                if (widget.editavel)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (id.isNotEmpty)
                        TextButton.icon(
                          onPressed: widget.onLimpar,
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Limpar'),
                        ),
                      TextButton.icon(
                        onPressed: (_testando || widget.alterado)
                            ? null
                            : _testar,
                        icon: const Icon(Icons.power_outlined, size: 16),
                        label: Text(_testando ? 'Testando…' : 'Testar fonte'),
                      ),
                    ],
                  ),
                if (widget.alterado && widget.editavel)
                  Text(
                    'Salve as alterações antes de testar.',
                    style: tema.labelSmall,
                  ),
                if (_erro != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_erro!, style: TextStyle(color: cs.error)),
                  ),
                if (_teste != null) _Teste(teste: _teste!),
              ],
            ),
    );
  }
}

class _Teste extends StatelessWidget {
  const _Teste({required this.teste});
  final ResultadoTesteFonte teste;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cor = teste.ok ? Colors.green : cs.error;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            teste.mensagem.isEmpty
                ? (teste.ok ? 'Fonte OK' : 'Falha na fonte')
                : teste.mensagem,
            style: TextStyle(color: cor, fontWeight: FontWeight.w600),
          ),
          for (final a in teste.amostra.take(5))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${a.identificacao} — ${a.ementa}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}
