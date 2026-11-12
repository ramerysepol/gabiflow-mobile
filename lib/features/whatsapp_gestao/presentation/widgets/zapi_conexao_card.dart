import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gestao_http.dart';
import '../../domain/integracoes_logica.dart';
import '../../domain/painel_web.dart';
import '../providers/integracoes_providers.dart';
import '../providers/numeros_providers.dart';
import 'abrir_painel_web.dart';
import 'dialogos_gestao.dart';
import 'gestao_comuns.dart';
import 'zapi_qr_sheet.dart';

/// Z-API: status, conectar por QR Code e desconectar (com confirmacao).
class ZapiConexaoCard extends ConsumerWidget {
  const ZapiConexaoCard({super.key});

  Future<void> _desconectar(BuildContext context, WidgetRef ref) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Desconectar o WhatsApp?',
      texto:
          'O número da Z-API deixa de receber e enviar mensagens até ser conectado '
          'de novo por QR Code. Conversas em andamento ficam sem resposta.',
      rotulo: 'Desconectar',
      perigosa: true,
    );
    if (!ok || !context.mounted) return;
    final feito = await executarComAviso(
      context,
      () => ref.read(numerosDataSourceProvider).desconectarZapi(),
      sucesso: 'WhatsApp desconectado',
    );
    if (feito) {
      ref.invalidate(statusZapiProvider);
      ref.invalidate(numerosGabineteProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(statusZapiProvider);
    return CartaoSecao(
      titulo: 'Z-API (QR Code)',
      acao: IconButton(
        tooltip: 'Verificar status',
        icon: const Icon(Icons.refresh_rounded),
        onPressed: () => ref.invalidate(statusZapiProvider),
      ),
      child: st.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => SemDados(textoErro(e)),
        data: (z) => !z.configurada
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SemDados('Z-API não configurada neste gabinete.'),
                  OutlinedButton(
                    onPressed: () =>
                        abrirPainelWeb(context, caminhoCredenciaisWhatsapp),
                    child: const Text('Configurar credenciais no navegador'),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.phone_android_rounded,
                      color: z.conectada
                          ? Colors.green
                          : Theme.of(context).colorScheme.error,
                    ),
                    title: Text(formatarTelefoneNumero(z.telefone ?? '')),
                    subtitle: Text(z.conectada ? 'Conectado' : 'Desconectado'),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (!z.conectada)
                        FilledButton.icon(
                          onPressed: () async {
                            await abrirQrZapi(context);
                            ref.invalidate(statusZapiProvider);
                          },
                          icon: const Icon(Icons.qr_code_2_rounded),
                          label: const Text('Conectar por QR Code'),
                        ),
                      if (z.conectada)
                        OutlinedButton.icon(
                          onPressed: () => _desconectar(context, ref),
                          icon: const Icon(Icons.link_off_rounded),
                          label: const Text('Desconectar'),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
