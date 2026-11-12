import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/config_http.dart';
import '../../domain/permissoes_config.dart';
import '../../domain/qrcode_modelos.dart';
import '../providers/config_providers.dart';
import '../widgets/comuns.dart';
import 'qrcode_detalhe_page.dart';
import 'qrcode_novo_page.dart';

/// Configurações → QR Code para Eventos (hub: settings:qrcode). As rotas
/// /api/qrcode/* exigem system:config no servidor: sem ela a lista mostra o
/// aviso do servidor.
class QrcodePage extends ConsumerWidget {
  const QrcodePage({super.key});

  Future<void> _novo(BuildContext context, WidgetRef ref) async {
    final criado = await Navigator.of(context).push<QrcodeEvento>(
      MaterialPageRoute(builder: (_) => const QrcodeNovoPage()),
    );
    if (criado == null) return;
    ref.invalidate(qrcodesProvider);
    if (context.mounted) _abrir(context, criado);
  }

  void _abrir(BuildContext context, QrcodeEvento q) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => QrcodeDetalhePage(qrcode: q)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesConfig.qrcode))) {
      return const SemPermissao(titulo: 'QR Code para Eventos');
    }
    final async = ref.watch(qrcodesProvider);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('QR Code para Eventos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _novo(context, ref),
        icon: const Icon(Icons.qr_code_2_rounded),
        label: const Text('Novo QR Code'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErro(
          mensagem: e is ConfigErro
              ? e.mensagem
              : 'Erro ao carregar os QR Codes.',
          aoTentar: () => ref.invalidate(qrcodesProvider),
        ),
        data: (lista) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(qrcodesProvider);
            await ref.read(qrcodesProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              const CaixaAviso(
                'Gere QR Codes seguros para o cadastro automático de constituintes '
                'em eventos. Quem escanear abre o formulário público do gabinete.',
              ),
              const SizedBox(height: 12),
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Nenhum QR Code gerado ainda.')),
                ),
              for (final q in lista)
                Card(
                  elevation: 0,
                  color: cs.surfaceContainerLow,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: cs.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(
                      Icons.qr_code_2_rounded,
                      color: q.ativo ? cs.primary : cs.onSurfaceVariant,
                    ),
                    title: Text(
                      q.evento,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '#${q.tag} · ${q.rotuloStatus}\nUsos: ${q.usoTexto}'
                      '${q.expiraEm == null ? '' : ' · expira ${_data(q.expiraEm!)}'}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _abrir(context, q),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _data(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
