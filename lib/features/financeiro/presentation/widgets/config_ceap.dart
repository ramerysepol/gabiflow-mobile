import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/config_models.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/config_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import 'fin_estados.dart';

/// Secao "Esfera e CEAP": esfera do mandato, busca do deputado e sync.
class ConfigCeap extends ConsumerStatefulWidget {
  const ConfigCeap({
    super.key,
    required this.config,
    required this.alterado,
    required this.onAlterar,
  });

  final FinanceiroConfig config;

  /// Ha alteracoes nao salvas (a importacao so roda com a config salva).
  final bool alterado;
  final ValueChanged<FinanceiroConfig> onAlterar;

  @override
  ConsumerState<ConfigCeap> createState() => _ConfigCeapState();
}

class _ConfigCeapState extends ConsumerState<ConfigCeap> {
  final _nome = TextEditingController();
  final _uf = TextEditingController();
  bool _buscando = false;
  bool _importando = false;
  List<DeputadoCamara> _candidatos = const [];
  DeputadoCamara? _escolhido;

  @override
  void dispose() {
    _nome.dispose();
    _uf.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (_nome.text.trim().length < 3) {
      avisar(context, 'Digite pelo menos 3 letras do nome.');
      return;
    }
    setState(() => _buscando = true);
    try {
      final r = await ref
          .read(ceapDataSourceProvider)
          .buscarDeputado(_nome.text, uf: _uf.text);
      if (!mounted) return;
      setState(() => _candidatos = r);
      if (r.isEmpty) avisar(context, 'Nenhum deputado encontrado.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  Future<void> _importar() async {
    final hoje = DateTime.now();
    setState(() => _importando = true);
    // Capturado antes do await: a importação (até 5 min) pode terminar depois
    // de a tela ter sido fechada, e os dados precisam recarregar do mesmo jeito.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final r = await ref
          .read(ceapDataSourceProvider)
          .importar(ano: hoje.year, mes: hoje.month);
      container.invalidate(importacoesCeapProvider);
      financeiroAtualizadoNoContainer(container);
      if (!mounted) return;
      final erro = r.importacao.erro;
      avisar(
        context,
        erro != null
            ? 'Importação com erro: $erro'
            : 'CEAP: ${resumoImportacao(r)}',
        erro: erro != null,
      );
    } catch (e) {
      if (servidorContinuaTrabalhando(e)) {
        // O proxy desistiu, mas a importação segue no servidor.
        container.invalidate(importacoesCeapProvider);
        financeiroAtualizadoNoContainer(container);
        if (mounted) {
          avisar(
            context,
            'A importação continua no servidor. Atualizando em instantes…',
          );
          financeiroAtualizadoDepois(context);
          Timer(
            const Duration(seconds: 8),
            () => container.invalidate(importacoesCeapProvider),
          );
        }
      } else if (mounted) {
        avisar(context, mensagemErro(e), erro: true);
      }
    } finally {
      if (mounted) setState(() => _importando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final c = widget.config;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Esfera e cota parlamentar (CEAP)', style: tt.titleMedium),
        Text(
          'A esfera define as verbas sugeridas. Deputado federal: as despesas da CEAP '
          'entram sozinhas pela API da Câmara e o gabinete só concilia.',
          style: tt.bodySmall,
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String?>(
          key: ValueKey('esfera-${c.esfera}'),
          initialValue: c.esfera,
          decoration: const InputDecoration(labelText: 'Esfera do mandato'),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Não informada'),
            ),
            for (final e in esferas.entries)
              DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => widget.onAlterar(c.copiar(esfera: v)),
        ),
        if (c.federal) ...[
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              text: 'Deputado na API da Câmara: ',
              children: [
                c.ceapIdDeputado == null
                    ? const TextSpan(
                        text: 'não configurado',
                        style: TextStyle(color: Color(0xFFB45309)),
                      )
                    : TextSpan(
                        text:
                            'id ${c.ceapIdDeputado}'
                            '${_escolhido != null ? ' · ${_escolhido!.nome}' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _nome,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _buscar(),
                  decoration: const InputDecoration(
                    labelText: 'Nome do deputado',
                    hintText: 'Ex.: Maria Silva',
                  ),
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
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _buscando ? null : _buscar,
              icon: _buscando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search_rounded, size: 18),
              label: const Text('Buscar'),
            ),
          ),
          for (final d in _candidatos)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: cs.surfaceContainerHighest,
                backgroundImage: d.urlFoto != null
                    ? NetworkImage(d.urlFoto!)
                    : null,
                child: d.urlFoto == null
                    ? const Icon(Icons.person_outline)
                    : null,
              ),
              title: Text(d.nome),
              subtitle: Text([?d.partido, ?d.uf, 'id ${d.id}'].join(' · ')),
              selected: c.ceapIdDeputado == d.id,
              onTap: () {
                widget.onAlterar(c.copiar(ceapIdDeputado: d.id));
                setState(() {
                  _escolhido = d;
                  _candidatos = const [];
                });
              },
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Importar automaticamente todo mês'),
            subtitle: const Text(
              'No dia 2, busca as despesas do mês anterior na API da Câmara',
            ),
            value: c.ceapSyncAutomatico,
            onChanged: (v) => widget.onAlterar(c.copiar(ceapSyncAutomatico: v)),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed:
                  (_importando || c.ceapIdDeputado == null || widget.alterado)
                  ? null
                  : _importar,
              icon: _importando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_download_outlined, size: 18),
              label: const Text('Importar agora (mês atual)'),
            ),
          ),
          if (widget.alterado)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Salve as configurações antes de importar.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          if (_importando)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Importando… pode levar alguns minutos. Mantenha o app aberto.',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ],
    );
  }
}
