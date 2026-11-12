// Secoes do formulario do bot (geral, horarios, IA, transferencia).
import 'package:flutter/material.dart';

import 'bot_campos.dart';
import 'gestao_comuns.dart';

class _Base {
  const _Base(this.valores, this.editando, this.onMudou);
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;
}

CampoTextoBot _t(_Base b, String id, {int linhas = 1, String? dica}) =>
    CampoTextoBot(
      id: id,
      valores: b.valores,
      editando: b.editando,
      onMudou: b.onMudou,
      linhas: linhas,
      dica: dica,
    );

SwitchBot _s(_Base b, String id) => SwitchBot(
  id: id,
  valores: b.valores,
  editando: b.editando,
  onMudou: b.onMudou,
);

class SecaoMensagensBot extends StatelessWidget {
  const SecaoMensagensBot({
    super.key,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  @override
  Widget build(BuildContext context) {
    final b = _Base(valores, editando, onMudou);
    return CartaoSecao(
      titulo: 'Identidade e mensagens',
      child: Column(
        children: [
          const SizedBox(height: 4),
          _t(b, 'nome_bot'),
          _t(b, 'mensagem_boas_vindas', linhas: 2),
          _t(b, 'resposta_padrao', linhas: 2),
          _t(b, 'mensagem_encaminhar_agente', linhas: 2),
          _s(b, 'auto_responder_saudacao'),
          _s(b, 'auto_encaminhar_demanda'),
          _t(b, 'tempo_espera_agente'),
        ],
      ),
    );
  }
}

class SecaoHorariosBot extends StatelessWidget {
  const SecaoHorariosBot({
    super.key,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  @override
  Widget build(BuildContext context) {
    final b = _Base(valores, editando, onMudou);
    return CartaoSecao(
      titulo: 'Horários e encerramento',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HoraBot(
                id: 'horario_inicio',
                valores: valores,
                editando: editando,
                onMudou: onMudou,
              ),
              HoraBot(
                id: 'horario_fim',
                valores: valores,
                editando: editando,
                onMudou: onMudou,
              ),
            ],
          ),
          const SizedBox(height: 10),
          DiasBot(valores: valores, editando: editando, onMudou: onMudou),
          _s(b, 'responder_fora_horario'),
          _t(b, 'mensagem_fora_horario', linhas: 2),
          _t(
            b,
            'auto_close_inactive_minutes',
            dica: 'Vazio ou 0 desliga o encerramento automático.',
          ),
          _t(
            b,
            'auto_close_message',
            linhas: 2,
            dica: 'Use {HORA} para a hora.',
          ),
        ],
      ),
    );
  }
}

class SecaoTransferenciaBot extends StatelessWidget {
  const SecaoTransferenciaBot({
    super.key,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  @override
  Widget build(BuildContext context) {
    final b = _Base(valores, editando, onMudou);
    return CartaoSecao(
      titulo: 'Transferência para humano',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Palavras que transferem',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          PalavrasBot(valores: valores, editando: editando, onMudou: onMudou),
          const SizedBox(height: 12),
          _t(
            b,
            'transfer_after_failures',
            dica: 'Entre 1 e 10 tentativas sem resposta útil.',
          ),
          _t(b, 'transfer_message', linhas: 2),
        ],
      ),
    );
  }
}

class SecaoIaBot extends StatelessWidget {
  const SecaoIaBot({
    super.key,
    required this.valores,
    required this.editando,
    required this.onMudou,
    required this.provedores,
    required this.apiKeyConfigurada,
    required this.onChaveNova,
  });
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;
  final List<({String valor, String rotulo, List<(String, String)> modelos})>
  provedores;
  final bool apiKeyConfigurada;
  final ValueChanged<String> onChaveNova;

  @override
  Widget build(BuildContext context) {
    final b = _Base(valores, editando, onMudou);
    final prov = '${valores['provider'] ?? ''}';
    final modelo = '${valores['model'] ?? ''}';
    final atual = provedores.where((p) => p.valor == prov).firstOrNull;
    final modelos = atual?.modelos ?? const <(String, String)>[];
    final temp = (valores['temperature'] as num?)?.toDouble() ?? 0.7;
    return CartaoSecao(
      titulo: 'Modelo e parâmetros da IA',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: provedores.any((p) => p.valor == prov) ? prov : null,
            decoration: const InputDecoration(
              labelText: 'Provedor',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final p in provedores)
                DropdownMenuItem(value: p.valor, child: Text(p.rotulo)),
            ],
            onChanged: editando
                ? (v) {
                    if (v == null) return;
                    onMudou('provider', v);
                    final ms = provedores
                        .firstWhere((p) => p.valor == v)
                        .modelos;
                    if (ms.isNotEmpty) onMudou('model', ms.first.$1);
                  }
                : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('modelo-$prov'),
            initialValue: modelos.any((m) => m.$1 == modelo) ? modelo : null,
            decoration: const InputDecoration(
              labelText: 'Modelo',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final m in modelos)
                DropdownMenuItem(value: m.$1, child: Text(m.$2)),
            ],
            onChanged: editando
                ? (v) => v == null ? null : onMudou('model', v)
                : null,
          ),
          const SizedBox(height: 12),
          TextField(
            enabled: editando,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Nova chave de API (opcional)',
              helperText: apiKeyConfigurada
                  ? 'Chave já configurada (não é exibida). Deixe em branco para manter.'
                  : 'Nenhuma chave configurada.',
              helperMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
            onChanged: onChaveNova,
          ),
          const SizedBox(height: 12),
          Text('Temperatura: ${temp.toStringAsFixed(1)}'),
          Slider(
            value: temp.clamp(0, 1),
            divisions: 10,
            onChanged: editando
                ? (v) => onMudou('temperature', (v * 10).round() / 10)
                : null,
          ),
          _t(b, 'max_tokens', dica: 'Entre 100 e 4000.'),
          _t(
            b,
            'contexto_mensagens',
            dica: 'Quantas mensagens anteriores a IA lê (1 a 20).',
          ),
          _t(
            b,
            'system_prompt',
            linhas: 6,
            dica: 'Instruções que definem como o bot responde.',
          ),
        ],
      ),
    );
  }
}
