import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/app_messenger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/modo_tema_provider.dart';
import '../../../../core/theme/preferencias_aparencia.dart';
import '../../../../core/theme/preferencias_aparencia_provider.dart';
import '../../../../core/theme/tenant_theme_provider.dart';
import '../../domain/aparencia_modelo.dart';
import '../providers/perfil_providers.dart';

/// Aparência: modo claro/escuro/sistema e cor do tema. Aplica na hora e
/// salva no servidor (PUT /api/settings/appearance), junto com densidade,
/// arredondamento dos cantos e tamanho da fonte (os mesmos da web).
class AparenciaPage extends ConsumerStatefulWidget {
  const AparenciaPage({super.key});

  @override
  ConsumerState<AparenciaPage> createState() => _AparenciaPageState();
}

class _AparenciaPageState extends ConsumerState<AparenciaPage> {
  bool _salvando = false;

  Future<void> _salvar({
    ThemeMode? modo,
    TemaCor? tema,
    DensidadeApp? densidade,
    RaioApp? raio,
    FonteApp? fonte,
  }) async {
    final prefsNotifier = ref.read(preferenciasAparenciaProvider.notifier);
    if (densidade != null || raio != null || fonte != null) {
      await prefsNotifier.definir(
        ref
            .read(preferenciasAparenciaProvider)
            .copiar(densidade: densidade, raio: raio, fonte: fonte),
      );
    }
    // Aplica na hora (e guarda no aparelho) antes de falar com o servidor.
    if (modo != null) await ref.read(modoTemaProvider.notifier).definir(modo);
    if (tema != null) {
      ref.read(tenantSeedProvider.notifier).definir(tema.cor);
      await _guardarCorLocal(tema);
    }
    setState(() => _salvando = true);
    try {
      await ref
          .read(perfilRepositorioProvider)
          .salvarAparencia(
            modo: modo,
            tema: tema,
            densidade: densidade,
            raio: raio,
            fonte: fonte,
          );
    } catch (e) {
      AppMessenger.mostrar(
        'Aplicado neste aparelho, mas não foi possível salvar no servidor: $e',
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _guardarCorLocal(TemaCor tema) async {
    try {
      final config =
          await StorageService.getTenantConfig() ?? <String, dynamic>{};
      config['primary_color'] = tema.hex;
      await StorageService.saveTenantConfig(config);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final modo = ref.watch(modoTemaProvider);
    final seed = ref.watch(tenantSeedProvider);
    final prefs = ref.watch(preferenciasAparenciaProvider);
    final cs = Theme.of(context).colorScheme;
    final temaAtual = temaPorHex(
      '#${(seed.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Aparência')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            Text(
              'MODO',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('Claro'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('Escuro'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined),
                    label: Text('Sistema'),
                  ),
                ],
                selected: {modo},
                onSelectionChanged: _salvando
                    ? null
                    : (s) => _salvar(modo: s.first),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'COR DO TEMA',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final t in temasDeCor)
                  _Bolinha(
                    tema: t,
                    selecionado: temaAtual?.id == t.id,
                    onTap: _salvando ? null : () => _salvar(tema: t),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _Secao('DENSIDADE', cs),
            _Escolha<DensidadeApp>(
              valores: DensidadeApp.values,
              atual: prefs.densidade ?? DensidadeApp.comfortable,
              rotulo: (v) => v.rotulo,
              onMudou: _salvando ? null : (v) => _salvar(densidade: v),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Secao('CANTOS', cs),
            _Escolha<RaioApp>(
              valores: RaioApp.values,
              atual: prefs.raio ?? RaioApp.rounded,
              rotulo: (v) => v.rotulo,
              onMudou: _salvando ? null : (v) => _salvar(raio: v),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Secao('TAMANHO DA FONTE', cs),
            _Escolha<FonteApp>(
              valores: FonteApp.values,
              atual: prefs.fonte ?? FonteApp.medium,
              rotulo: (v) => v.rotulo,
              onMudou: _salvando ? null : (v) => _salvar(fonte: v),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'As mudanças valem na hora e ficam salvas na sua conta.',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bolinha extends StatelessWidget {
  const _Bolinha({
    required this.tema,
    required this.selecionado,
    required this.onTap,
  });

  final TemaCor tema;
  final bool selecionado;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Tema ${tema.nome}',
      selected: selecionado,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tema.cor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selecionado ? cs.onSurface : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: selecionado
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 4),
              Text(tema.nome, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao(this.texto, this.cs);
  final String texto;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      texto,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: cs.onSurfaceVariant,
      ),
    ),
  );
}

class _Escolha<T> extends StatelessWidget {
  const _Escolha({
    required this.valores,
    required this.atual,
    required this.rotulo,
    required this.onMudou,
  });
  final List<T> valores;
  final T atual;
  final String Function(T) rotulo;
  final ValueChanged<T>? onMudou;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final v in valores)
          ButtonSegment(
            value: v,
            label: Text(
              rotulo(v),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      selected: {atual},
      onSelectionChanged: onMudou == null ? null : (s) => onMudou!(s.first),
    ),
  );
}
