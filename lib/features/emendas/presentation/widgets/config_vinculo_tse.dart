import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/config_modelos.dart';
import '../../domain/config_logica.dart';
import '../../domain/radar_logica.dart';
import '../providers/emendas_providers.dart';
import '../providers/envelopes_providers.dart';
import 'emendas_comuns.dart';

/// Vínculo com o TSE: situação do radar e busca assistida de candidato.
/// O vínculo em si (sequencial/ano/UF) é gravado em "Dados do Parlamentar"
/// (`/home/perfil/parlamentar`); aqui o app consulta e entrega o sequencial.
class ConfigVinculoTse extends ConsumerStatefulWidget {
  const ConfigVinculoTse({super.key});

  @override
  ConsumerState<ConfigVinculoTse> createState() => _State();
}

class _State extends ConsumerState<ConfigVinculoTse> {
  final _nome = TextEditingController();
  String _uf = 'BA';
  int? _ano = anosEleicao.first;
  String? _cargo;
  bool _buscando = false;
  String? _erro;
  List<CandidatoTse>? _resultados;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final e = validarBuscaCandidato(_nome.text);
    if (e != null) {
      setState(() => _erro = e);
      return;
    }
    setState(() {
      _buscando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(emendasExtrasDsProvider)
          .buscarCandidatos(
            nome: _nome.text.trim(),
            uf: _uf,
            cargo: _cargo,
            ano: _ano,
          );
      if (mounted) {
        setState(() {
          _resultados = r;
          if (r.isEmpty) {
            _erro =
                'Nenhum candidato encontrado. Tente só o primeiro nome ou mude o ano/UF.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _erro = e is ErroApi ? e.mensagem : mensagemAmigavel(e));
      }
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  Future<void> _copiar(CandidatoTse c) async {
    await Clipboard.setData(ClipboardData(text: c.sequencial));
    if (!mounted) return;
    avisar(
      context,
      'Sequencial ${c.sequencial} copiado. Informe em Dados do Parlamentar.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mutado = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final radar = ref.watch(radarEmendasProvider);
    final naoConfigurado =
        radar.hasError &&
        radar.error is ErroApi &&
        (radar.error as ErroApi).codigo == 'RADAR_NAO_CONFIGURADO';
    final pronto = radar.hasValue;
    final podeVincular = ref.watch(
      temPermissaoProvider(permissaoDadosParlamentar),
    );
    return CartaoSecao(
      titulo: 'Vínculo com o TSE (radar territorial)',
      icone: Icons.how_to_vote_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                pronto ? Icons.check_circle : Icons.info_outline,
                color: pronto
                    ? const Color(0xFF059669)
                    : const Color(0xFFD97706),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pronto
                      ? 'Radar territorial pronto: candidato vinculado.'
                      : naoConfigurado
                      ? 'Radar territorial ainda não configurado. Informe o sequencial do TSE, o ano e a UF da eleição (e o município-base, para vereadores) em Dados do Parlamentar.'
                      : 'Situação do radar indisponível agora.',
                  style: tt.bodySmall,
                ),
              ),
            ],
          ),
          if (podeVincular) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () => context.push(rotaDadosParlamentar),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Informar em Dados do Parlamentar'),
              ),
            ),
          ],
          const Divider(height: 24),
          Text(
            'Buscar candidato para achar o sequencial',
            style: tt.titleSmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _uf,
                  decoration: const InputDecoration(
                    labelText: 'UF',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final u in ufsBrasil)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) => setState(() => _uf = v ?? _uf),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _ano,
                  decoration: const InputDecoration(
                    labelText: 'Ano',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final a in anosEleicao)
                      DropdownMenuItem(value: a, child: Text('$a')),
                  ],
                  onChanged: (v) => setState(() => _ano = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: _cargo,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Cargo disputado',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Qualquer')),
              for (final c in cargosTse)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) => setState(() => _cargo = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nome,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _buscar(),
            decoration: InputDecoration(
              labelText: 'Nome ou nome de urna',
              isDense: true,
              border: const OutlineInputBorder(),
              suffixIcon: _buscando
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Buscar',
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
                style: tt.bodySmall?.copyWith(color: cs.error),
              ),
            ),
          if (_resultados != null)
            for (final c in _resultados!)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${c.nomeUrna ?? c.nome}'
                  '${c.numero != null ? ' · nº ${c.numero}' : ''}'
                  '${c.partido != null ? ' · ${c.partido}' : ''}',
                ),
                subtitle: Text(
                  '${c.cargo} · ${c.ano}/${c.uf} · ${inteiroBr(c.votos)} votos · seq. ${c.sequencial}',
                  style: mutado,
                ),
                trailing: const Icon(Icons.copy, size: 18),
                onTap: () => _copiar(c),
              ),
        ],
      ),
    );
  }
}
