import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/opcoes_parlamentar.dart';
import '../../domain/parlamentar_modelo.dart';
import '../providers/perfil_providers.dart';

/// "Candidato no TSE": UF/ano/cargo, busca por nome e sequencial — o vínculo
/// que o radar territorial de Emendas usa. Espelha VinculoTse.tsx da web.
class VinculoTseCard extends ConsumerStatefulWidget {
  const VinculoTseCard({
    super.key,
    required this.valor,
    required this.onChange,
    this.cargoPadrao,
  });

  final Parlamentar valor;
  final void Function(Parlamentar Function(Parlamentar)) onChange;
  final String? cargoPadrao;

  @override
  ConsumerState<VinculoTseCard> createState() => _VinculoTseCardState();
}

class _VinculoTseCardState extends ConsumerState<VinculoTseCard> {
  final _nome = TextEditingController();
  late final TextEditingController _seq;
  late final TextEditingController _ibge;
  String? _cargo;
  bool _buscando = false;
  String? _erro;
  List<CandidatoTse>? _resultados;
  CandidatoTse? _escolhido;

  @override
  void initState() {
    super.initState();
    _seq = TextEditingController(text: widget.valor.sequencialTse);
    _ibge = TextEditingController(text: widget.valor.municipioIbge);
    if (cargosBuscaTse.contains(widget.cargoPadrao))
      _cargo = widget.cargoPadrao;
  }

  @override
  void didUpdateWidget(covariant VinculoTseCard old) {
    super.didUpdateWidget(old);
    if (_seq.text != widget.valor.sequencialTse) {
      _seq.text = widget.valor.sequencialTse;
    }
    if (_ibge.text != widget.valor.municipioIbge) {
      _ibge.text = widget.valor.municipioIbge;
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _seq.dispose();
    _ibge.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (_nome.text.trim().length < 3) {
      setState(() => _erro = 'Informe ao menos 3 letras do nome.');
      return;
    }
    setState(() {
      _buscando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(perfilRepositorioProvider)
          .buscarCandidatos(
            nome: _nome.text,
            uf: widget.valor.ufEleicao,
            cargo: _cargo,
            ano: widget.valor.anoEleicao,
          );
      if (!mounted) return;
      setState(() {
        _resultados = r;
        if (r.isEmpty) {
          _erro =
              'Nenhum candidato encontrado. Tente só o primeiro nome ou mude o ano/UF.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _erro = e.toString());
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  void _escolher(CandidatoTse c) {
    setState(() {
      _escolhido = c;
      _resultados = null;
    });
    widget.onChange(
      (p) => p.copyWith(
        sequencialTse: c.sequencial,
        anoEleicao: () => c.ano,
        ufEleicao: c.uf,
        municipioIbge: p.municipioIbge.isNotEmpty
            ? p.municipioIbge
            : (RegExp(r'^\d{7}$').hasMatch(c.idMunicipio ?? '')
                  ? c.idMunicipio
                  : ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final v = widget.valor;
    final ufValor = ufsBrasil.contains(v.ufEleicao) ? v.ufEleicao : null;
    final anoValor = anosEleicao.contains(v.anoEleicao) ? v.anoEleicao : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vincula o mandato aos resultados eleitorais: o radar territorial de Emendas cruza seus votos por município/bairro com demandas e destinações.',
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: ufValor,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'UF da eleição'),
                items: [
                  for (final u in ufsBrasil)
                    DropdownMenuItem(value: u, child: Text(u)),
                ],
                onChanged: (u) =>
                    widget.onChange((p) => p.copyWith(ufEleicao: u ?? '')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: anoValor,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Ano'),
                items: [
                  for (final a in anosEleicao)
                    DropdownMenuItem(value: a, child: Text('$a')),
                ],
                onChanged: (a) =>
                    widget.onChange((p) => p.copyWith(anoEleicao: () => a)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _cargo,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Cargo disputado'),
          items: [
            for (final c in cargosBuscaTse)
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (c) => setState(() => _cargo = c),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nome,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _buscar(),
          decoration: InputDecoration(
            labelText: 'Buscar candidato por nome',
            hintText: 'Nome ou nome de urna',
            suffixIcon: _buscando
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: _buscar,
                  ),
          ),
        ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _erro!,
              style: TextStyle(fontSize: 12, color: cs.error),
            ),
          ),
        if (_resultados != null && _resultados!.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _resultados!.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final c = _resultados![i];
                return ListTile(
                  dense: true,
                  title: Text(
                    '${c.nomeExibicao}${c.numero != null ? ' · nº ${c.numero}' : ''}${c.partido != null ? ' · ${c.partido}' : ''}',
                  ),
                  subtitle: Text(
                    '${c.cargo} · ${c.ano}/${c.uf} · ${c.votos} votos · seq. ${c.sequencial}',
                  ),
                  onTap: () => _escolher(c),
                );
              },
            ),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _seq,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Sequencial TSE',
            helperText: _escolhido == null
                ? 'Preenchido pela busca (ou cole o sequencial)'
                : '${_escolhido!.nomeExibicao} · ${_escolhido!.cargo} ${_escolhido!.ano}',
          ),
          onChanged: (t) {
            _escolhido = null;
            widget.onChange((p) => p.copyWith(sequencialTse: t));
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ibge,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(7),
          ],
          decoration: const InputDecoration(
            labelText: 'Município-base (código IBGE, 7 dígitos)',
            helperText:
                'Obrigatório para vereador (radar por bairros); para deputado é o município de referência.',
            helperMaxLines: 3,
          ),
          onChanged: (t) =>
              widget.onChange((p) => p.copyWith(municipioIbge: t)),
        ),
      ],
    );
  }
}
