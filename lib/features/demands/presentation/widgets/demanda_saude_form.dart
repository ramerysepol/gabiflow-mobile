import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import 'seletores/campo_seletor.dart';
import 'seletores/seletor_busca_sheet.dart';
import 'seletores/seletor_especialidade.dart';

/// Estado dos campos da seção Saúde (teal) do formulário.
class SaudeFormController {
  bool outraPessoa = false;
  final paciente = TextEditingController();
  final parentesco = TextEditingController();
  final especialidade = TextEditingController();

  /// Valor (chave) do tipo de unidade — é o que a API aceita.
  String? unidade;
  final sus = TextEditingController();
  String tipoPedido = 'consulta';
  String urgencia = 'eletiva';

  void preencher(DemandaSaude s) {
    tipoPedido = DemandaVocab.tipoPedidoLista.contains(s.tipoPedido)
        ? s.tipoPedido
        : 'outro';
    urgencia = DemandaVocab.urgenciaLista.contains(s.urgenciaClinica)
        ? s.urgenciaClinica
        : 'eletiva';
    especialidade.text = s.especialidade ?? '';
    if (DemandaVocab.unidadeSaudeRotulos.containsKey(s.unidadeSaude)) {
      unidade = s.unidadeSaude;
    }
    sus.text = s.cartaoSus ?? '';
    if ((s.pacienteNome ?? '').isNotEmpty) {
      outraPessoa = true;
      paciente.text = s.pacienteNome!;
      parentesco.text = s.pacienteParentesco ?? '';
    }
  }

  Map<String, dynamic> toJson() => {
    'tipoPedido': tipoPedido,
    'urgenciaClinica': urgencia,
    if (especialidade.text.trim().isNotEmpty)
      'especialidade': especialidade.text.trim(),
    if (unidade != null) 'unidadeSaude': unidade,
    if (sus.text.trim().isNotEmpty) 'cartaoSus': sus.text.trim(),
    if (outraPessoa && paciente.text.trim().isNotEmpty)
      'pacienteNome': paciente.text.trim(),
    if (outraPessoa && parentesco.text.trim().isNotEmpty)
      'pacienteParentesco': parentesco.text.trim(),
  };

  /// Corpo do PATCH `saude`: campos vazios vão como null para limpar o valor.
  Map<String, dynamic> toPatch() {
    String? t(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    return {
      'tipoPedido': tipoPedido,
      'urgenciaClinica': urgencia,
      'especialidade': t(especialidade),
      'unidadeSaude': unidade,
      'cartaoSus': t(sus),
      'pacienteNome': outraPessoa ? t(paciente) : null,
      'pacienteParentesco': outraPessoa ? t(parentesco) : null,
    };
  }

  void dispose() {
    paciente.dispose();
    parentesco.dispose();
    especialidade.dispose();
    sus.dispose();
  }
}

/// Selo "IA" para campos preenchidos pelo assistente.
class IaBadge extends StatelessWidget {
  const IaBadge({super.key, this.texto = 'IA'});

  /// "IA" nos campos de saúde; "sugerido pela IA" no título.
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: cs.onTertiaryContainer,
        ),
      ),
    );
  }
}

class DemandaSaudeForm extends StatefulWidget {
  const DemandaSaudeForm({
    super.key,
    required this.controller,
    required this.especialidades,
    this.unidadesSaude = const [],
    required this.nomeMunicipe,
    this.iaCampos = const {},
    this.aoAlterar,
  });

  final SaudeFormController controller;
  final List<String> especialidades;
  final List<UnidadeSaudeOpcao> unidadesSaude;
  final String? nomeMunicipe;
  final Set<String> iaCampos;
  final VoidCallback? aoAlterar;

  @override
  State<DemandaSaudeForm> createState() => _DemandaSaudeFormState();
}

class _DemandaSaudeFormState extends State<DemandaSaudeForm> {
  SaudeFormController get c => widget.controller;
  void _mudou(VoidCallback f) {
    setState(f);
    widget.aoAlterar?.call();
  }

  Future<void> _escolherUnidade() async {
    final lista = widget.unidadesSaude.isNotEmpty
        ? widget.unidadesSaude
        : [
            for (final e in DemandaVocab.unidadeSaudeRotulos.entries)
              UnidadeSaudeOpcao(e.key, e.value),
          ];
    final r = await abrirSeletorBusca<String>(
      context,
      titulo: 'Unidade de saúde',
      tipoRecentes: 'unidade_saude',
      hint: 'Buscar tipo de unidade',
      opcoes: [
        for (final u in lista)
          OpcaoBusca(valor: u.valor, chave: u.valor, titulo: u.label),
      ],
      chaveSelecionada: c.unidade,
      rotuloNenhum: 'Nenhuma',
    );
    if (r != null) _mudou(() => c.unidade = r.valor);
  }

  Widget _rotulo(String t, {String? campo}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(t),
      if (campo != null && widget.iaCampos.contains(campo)) const IaBadge(),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final teal = DemandaVocab.corSaude(context);
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: teal.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: teal.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.monitor_heart_rounded, color: teal, size: 20),
              const SizedBox(width: 8),
              Text(
                'Dados de saúde',
                style: tt.titleSmall?.copyWith(
                  color: teal,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              c.outraPessoa
                  ? 'O paciente é outra pessoa'
                  : 'Paciente: ${widget.nomeMunicipe ?? 'o próprio munícipe'}',
            ),
            subtitle: const Text('Ative se o pedido for para outra pessoa'),
            value: c.outraPessoa,
            onChanged: (v) => _mudou(() => c.outraPessoa = v),
          ),
          if (c.outraPessoa) ...[
            TextField(
              controller: c.paciente,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nome do paciente',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: c.parentesco,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Parentesco (ex.: mãe, filho)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
          ],
          DropdownButtonFormField<String>(
            key: ValueKey(c.tipoPedido),
            initialValue: c.tipoPedido,
            decoration: InputDecoration(
              label: _rotulo('Tipo de pedido', campo: 'tipoPedido'),
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final t in DemandaVocab.tipoPedidoLista)
                DropdownMenuItem(
                  value: t,
                  child: Text(DemandaVocab.tipoPedido(t)),
                ),
            ],
            onChanged: (v) => _mudou(() => c.tipoPedido = v ?? c.tipoPedido),
          ),
          const SizedBox(height: 10),
          SeletorEspecialidade(
            especialidades: widget.especialidades,
            valor: c.especialidade.text.trim().isEmpty
                ? null
                : c.especialidade.text.trim(),
            badge: widget.iaCampos.contains('especialidade')
                ? const IaBadge()
                : null,
            aoAlterar: (v) => _mudou(() => c.especialidade.text = v ?? ''),
          ),
          const SizedBox(height: 10),
          CampoSeletor(
            rotulo: 'Unidade de saúde',
            placeholder: 'Toque para escolher o tipo de unidade',
            valor: c.unidade == null
                ? null
                : DemandaVocab.unidadeSaude(c.unidade!, widget.unidadesSaude),
            icone: Icons.local_hospital_outlined,
            aoTocar: _escolherUnidade,
            aoLimpar: () => _mudou(() => c.unidade = null),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Urgência clínica', style: tt.labelLarge),
              if (widget.iaCampos.contains('urgenciaClinica')) const IaBadge(),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final u in DemandaVocab.urgenciaLista)
                  ButtonSegment(
                    value: u,
                    label: Text(DemandaVocab.urgencia(u)),
                  ),
              ],
              selected: {c.urgencia},
              onSelectionChanged: (s) => _mudou(() => c.urgencia = s.first),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: c.sus,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Cartão SUS',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
