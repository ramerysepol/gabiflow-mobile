import 'package:flutter/material.dart';

import '../../../data/models/casa_config_model.dart';
import '../../../domain/configuracao_logica.dart';
import '../../../domain/vocabulario.dart';
import '../estados_legislativo.dart';

/// Anos de sincronizacao: chips alternaveis + campo para ano antigo.
class SecaoAnos extends StatefulWidget {
  const SecaoAnos({
    super.key,
    required this.anos,
    required this.editavel,
    required this.onChanged,
  });
  final List<int> anos;
  final bool editavel;
  final ValueChanged<List<int>> onChanged;

  @override
  State<SecaoAnos> createState() => _SecaoAnosState();
}

class _SecaoAnosState extends State<SecaoAnos> {
  final _novo = TextEditingController();

  @override
  void dispose() {
    _novo.dispose();
    super.dispose();
  }

  void _incluir() {
    final a = anoManualValido(_novo.text);
    if (a == null) return;
    widget.onChanged(normalizarAnos([...widget.anos, a]));
    _novo.clear();
  }

  @override
  Widget build(BuildContext context) => SecaoCartao(
    titulo: 'Anos sincronizados',
    icone: Icons.date_range_outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A sincronização busca as proposições do parlamentar nesses anos (padrão: ano atual e anterior). Proposições em tramitação são sempre atualizadas.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final a in anosDisponiveis(widget.anos))
              FilterChip(
                label: Text('$a'),
                selected: widget.anos.contains(a),
                onSelected: widget.editavel
                    ? (_) => widget.onChanged(alternarAno(widget.anos, a))
                    : null,
              ),
          ],
        ),
        if (widget.editavel)
          Row(
            children: [
              SizedBox(
                width: 130,
                child: TextField(
                  controller: _novo,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  onSubmitted: (_) => _incluir(),
                  decoration: const InputDecoration(
                    labelText: 'Outro ano',
                    counterText: '',
                  ),
                ),
              ),
              TextButton(onPressed: _incluir, child: const Text('Incluir')),
            ],
          ),
        if (widget.anos.isEmpty)
          Text(
            'Sem anos selecionados a sincronização usa o padrão (ano atual e anterior).',
            style: Theme.of(context).textTheme.labelSmall,
          ),
      ],
    ),
  );
}

/// Alertas: push, tipos ativos e WhatsApp do parlamentar.
class SecaoAlertas extends StatelessWidget {
  const SecaoAlertas({
    super.key,
    required this.config,
    required this.editavel,
    required this.onChanged,
  });
  final ConfigLegislativo config;
  final bool editavel;
  final ValueChanged<ConfigLegislativo> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = config;
    final tema = Theme.of(context).textTheme;
    return SecaoCartao(
      titulo: 'Alertas',
      icone: Icons.notifications_active_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Todo alerta fica na lista do sistema. Aqui você escolhe o que também chega por push no app e no WhatsApp do parlamentar.',
            style: tema.bodySmall,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Push no app GabiFlow'),
            subtitle: const Text(
              'Para os usuários do gabinete com acesso ao Legislativo.',
            ),
            value: c.alertaPush,
            onChanged: editavel
                ? (v) => onChanged(c.copyWith(alertaPush: v))
                : null,
          ),
          Text('Tipos de alerta ativos', style: tema.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final t in tiposAlertaConfiguraveis)
                FilterChip(
                  label: Text(rotuloTipoAlerta(t)),
                  selected: c.tiposAlerta.contains(t),
                  onSelected: editavel
                      ? (_) => onChanged(
                          c.copyWith(
                            tiposAlerta: alternarTipoAlerta(c.tiposAlerta, t),
                          ),
                        )
                      : null,
                ),
            ],
          ),
          Text(
            'Falha de sincronização e projeto vinculado são sempre registrados.',
            style: tema.labelSmall,
          ),
          const Divider(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Resumo por WhatsApp do parlamentar'),
            subtitle: const Text(
              'No máximo 1 mensagem agregada por hora. Fora da janela de 24 h usa o template aprovado (Meta).',
            ),
            value: c.alertaWhatsapp,
            onChanged: editavel
                ? (v) => onChanged(c.copyWith(alertaWhatsapp: v))
                : null,
          ),
          TextFormField(
            initialValue: c.telefone,
            enabled: editavel,
            keyboardType: TextInputType.phone,
            onChanged: (v) => onChanged(c.copyWith(telefone: () => v)),
            decoration: const InputDecoration(
              labelText: 'Telefone do parlamentar',
              hintText: '(71) 99999-9999',
              helperText: 'Vazio: usa o telefone do cadastro do parlamentar.',
            ),
          ),
        ],
      ),
    );
  }
}

/// Briefing de pauta: automatico, antecedencia e envio por WhatsApp.
class SecaoBriefingConfig extends StatelessWidget {
  const SecaoBriefingConfig({
    super.key,
    required this.config,
    required this.editavel,
    required this.onChanged,
  });
  final ConfigLegislativo config;
  final bool editavel;
  final ValueChanged<ConfigLegislativo> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = config;
    return SecaoCartao(
      titulo: 'Briefing de pauta',
      icone: Icons.auto_awesome,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'A IA lê a pauta da próxima sessão e sugere uma posição por item com base nas bandeiras do mandato. Também pode ser gerado à mão em qualquer sessão.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Gerar automaticamente'),
            subtitle: const Text(
              'Gera o briefing das sessões com pauta dentro da antecedência abaixo.',
            ),
            value: c.briefingAutomatico,
            onChanged: editavel
                ? (v) => onChanged(c.copyWith(briefingAutomatico: v))
                : null,
          ),
          TextFormField(
            key: ValueKey('ant-${c.briefingAutomatico}'),
            initialValue: '${c.antecedenciaHoras}',
            enabled: editavel && c.briefingAutomatico,
            keyboardType: TextInputType.number,
            onChanged: (v) => onChanged(
              c.copyWith(antecedenciaHoras: limitarAntecedencia(v)),
            ),
            decoration: const InputDecoration(
              labelText: 'Antecedência (horas antes da sessão, 1 a 168)',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enviar resumo ao WhatsApp do parlamentar'),
            subtitle: const Text(
              'Usa o telefone de Alertas (ou o do cadastro). Fora da janela de 24 h usa o template aprovado.',
            ),
            value: c.briefingWhatsapp,
            onChanged: editavel
                ? (v) => onChanged(c.copyWith(briefingWhatsapp: v))
                : null,
          ),
        ],
      ),
    );
  }
}

/// Bandeiras do mandato: tema / defende-combate / descricao.
class SecaoBandeiras extends StatelessWidget {
  const SecaoBandeiras({
    super.key,
    required this.bandeiras,
    required this.editavel,
    required this.onChanged,
  });
  final List<Bandeira> bandeiras;
  final bool editavel;
  final ValueChanged<List<Bandeira>> onChanged;

  void _alterar(int i, Bandeira b) => onChanged([...bandeiras]..[i] = b);

  @override
  Widget build(BuildContext context) => SecaoCartao(
    titulo: 'Bandeiras do mandato',
    icone: Icons.flag_outlined,
    acao: editavel ? '+ Bandeira' : null,
    onAcao: editavel ? () => onChanged([...bandeiras, const Bandeira()]) : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'O que o mandato defende e o que combate. A IA usa isso no briefing de pauta e o bot do WhatsApp para responder sobre o parlamentar.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (bandeiras.isEmpty)
          Text(
            'Nenhuma bandeira cadastrada. Ex.: "Saúde pública — defende".',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        for (var i = 0; i < bandeiras.length; i++)
          Card(
            key: ValueKey('b$i-${bandeiras.length}'),
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        TextFormField(
                          initialValue: bandeiras[i].tema,
                          enabled: editavel,
                          maxLength: 120,
                          onChanged: (v) =>
                              _alterar(i, bandeiras[i].copyWith(tema: v)),
                          decoration: const InputDecoration(
                            labelText: 'Tema',
                            counterText: '',
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: bandeiras[i].posicao,
                          decoration: const InputDecoration(
                            labelText: 'Posição',
                          ),
                          items: [
                            for (final p in posicoesBandeira)
                              DropdownMenuItem(
                                value: p,
                                child: Text(rotuloPosicaoBandeira(p)),
                              ),
                          ],
                          onChanged: editavel
                              ? (v) => _alterar(
                                  i,
                                  bandeiras[i].copyWith(posicao: v),
                                )
                              : null,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: bandeiras[i].descricao,
                          enabled: editavel,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 1000,
                          onChanged: (v) =>
                              _alterar(i, bandeiras[i].copyWith(descricao: v)),
                          decoration: const InputDecoration(
                            labelText: 'Como o mandato se posiciona',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (editavel)
                    IconButton(
                      tooltip: 'Remover bandeira',
                      onPressed: () => onChanged([...bandeiras]..removeAt(i)),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
