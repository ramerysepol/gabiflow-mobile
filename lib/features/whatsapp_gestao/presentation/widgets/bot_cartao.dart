import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gestao_http.dart';
import '../providers/aprendizado_providers.dart';
import 'dialogos_gestao.dart';

/// Liga/desliga o bot de atendimento. Le data.ativo (GET /ai/bot) e envia
/// POST /ai/bot {ativo}. A configuracao completa fica em /home/whatsapp-gestao/bot.
class BotCartao extends ConsumerStatefulWidget {
  const BotCartao({super.key});

  @override
  ConsumerState<BotCartao> createState() => _State();
}

class _State extends ConsumerState<BotCartao> {
  bool _salvando = false;

  String _mensagemErro(Object e) =>
      e is GestaoErro && e.codigo == 'FEATURE_DISABLED'
      ? 'O módulo WhatsApp está desativado neste gabinete.'
      : textoErro(e);

  Future<void> _alternar(bool novo) async {
    final ok = await confirmarAcao(
      context,
      titulo: novo ? 'Ligar o bot?' : 'Desligar o bot?',
      texto: novo
          ? 'O bot passará a responder automaticamente as mensagens recebidas.'
          : 'O bot deixa de responder. Novas conversas vão direto para os atendentes '
                '(departamento padrão).',
      rotulo: novo ? 'Ligar' : 'Desligar',
      perigosa: !novo,
    );
    if (!ok || !mounted) return;
    setState(() => _salvando = true);
    try {
      await ref.read(aprendizadoDataSourceProvider).definirBotAtivo(novo);
      ref.invalidate(botAtivoProvider);
      if (mounted) avisar(context, novo ? 'Bot ligado' : 'Bot desligado');
    } catch (e) {
      if (mounted) avisar(context, _mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(botAtivoProvider);
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(Icons.smart_toy_outlined, color: cs.primary),
        title: const Text('Bot de atendimento'),
        subtitle: async.when(
          loading: () => const Text('Carregando...'),
          error: (e, _) => Text(_mensagemErro(e)),
          data: (a) => Text(
            a
                ? 'Ligado. Responde as mensagens recebidas.'
                : 'Desligado. Novas conversas vão direto para os atendentes.',
          ),
        ),
        trailing: async.when(
          loading: () => const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          error: (_, __) => IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(botAtivoProvider),
          ),
          data: (a) =>
              Switch(value: a, onChanged: _salvando ? null : _alternar),
        ),
      ),
    );
  }
}
