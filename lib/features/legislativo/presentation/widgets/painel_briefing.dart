import '../../domain/recarregar_apos_espera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/sessao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/sessoes_logica.dart';
import '../providers/legislativo_providers.dart';
import '../providers/sessoes_alertas_providers.dart';
import 'estados_legislativo.dart';
import 'item_briefing_tile.dart';

/// Briefing da IA da sessao: gerar/regerar, resumo geral, itens editaveis,
/// PDF e envio por WhatsApp.
class PainelBriefing extends ConsumerStatefulWidget {
  const PainelBriefing({
    super.key,
    required this.sessaoId,
    required this.briefing,
    required this.temPauta,
    this.chaveDoItem,
  });
  final int sessaoId;
  final Briefing? briefing;
  final bool temPauta;

  /// Chave de rolagem de cada item (id do item da pauta), para "Ver no briefing".
  final GlobalKey Function(int itemPautaId)? chaveDoItem;

  @override
  ConsumerState<PainelBriefing> createState() => _PainelBriefingState();
}

class _PainelBriefingState extends ConsumerState<PainelBriefing> {
  bool _gerando = false;
  bool _enviando = false;
  bool _baixando = false;
  int? _salvandoItem;

  SessaoDetalheNotifier get _n =>
      ref.read(sessaoDetalheProvider(widget.sessaoId).notifier);

  void _aviso(String t) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
    }
  }

  Future<void> _gerar(bool forcar) async {
    setState(() => _gerando = true);
    try {
      await _n.gerar(forcar: forcar);
    } catch (e) {
      if (servidorContinuaTrabalhando(e)) {
        _aviso(
          'A IA está demorando. A geração segue no servidor; esta tela atualiza sozinha.',
        );
        await _n.atualizar();
        recarregarComTentativas(_n.atualizar, ativo: () => mounted);
      } else {
        _aviso(mensagemDeErro(e));
      }
    }
    if (mounted) setState(() => _gerando = false);
  }

  Future<bool> _editar(int itemId, Map<String, dynamic> corpo) async {
    setState(() => _salvandoItem = itemId);
    var ok = false;
    try {
      await _n.editarItem(corpo);
      ok = true;
      _aviso('Item do briefing atualizado');
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
    if (mounted) setState(() => _salvandoItem = null);
    return ok;
  }

  Future<void> _pdf() async {
    setState(() => _baixando = true);
    try {
      final f = await ref
          .read(legislativoDataSourceProvider)
          .baixarPdfBriefing(widget.sessaoId);
      await abrirPdf(f);
    } on ArquivoRemotoException catch (e) {
      _aviso(e.mensagem);
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
    if (mounted) setState(() => _baixando = false);
  }

  Future<void> _enviar() async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Enviar por WhatsApp?'),
        content: const Text(
          'O resumo do briefing será enviado ao WhatsApp do parlamentar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (confirma != true) return;
    setState(() => _enviando = true);
    try {
      final r = await _n.enviar();
      _aviso(
        r.telefone != null
            ? 'Briefing enviado para ${r.telefone}'
            : 'Briefing enviado ao WhatsApp do parlamentar',
      );
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
    if (mounted) setState(() => _enviando = false);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.briefing;
    final podeGerar = ref.watch(
      temPermissaoProvider(Permissoes.legislativoBriefing),
    );
    final cs = Theme.of(context).colorScheme;
    final pequeno = Theme.of(context).textTheme.bodySmall;
    final gerando = _gerando || (b?.emAndamentoEm() ?? false);
    return SecaoCartao(
      titulo: 'Briefing da IA',
      icone: Icons.auto_awesome,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            b != null && b.pronto
                ? 'Gerado em ${dataLegivel(b.criadoEm)}${b.modelo != null ? ' · ${b.modelo}' : ''}'
                      '${b.enviadoWhatsappEm != null ? ' · enviado ao parlamentar em ${dataLegivel(b.enviadoWhatsappEm)}' : ''}'
                : 'Posição sugerida por item a partir das bandeiras do mandato, das demandas abertas e dos votos no território.',
            style: pequeno?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (podeGerar)
                FilledButton.icon(
                  onPressed: (gerando || !widget.temPauta)
                      ? null
                      : () => _gerar(b != null && !b.emAndamentoEm()),
                  icon: gerando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome, size: 18),
                  label: Text(rotuloBotaoBriefing(b, gerando: gerando)),
                ),
              if (b != null && b.pronto)
                OutlinedButton.icon(
                  onPressed: _baixando ? null : _pdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(_baixando ? 'Baixando…' : 'PDF'),
                ),
              if (b != null && b.pronto && podeGerar)
                OutlinedButton.icon(
                  onPressed: _enviando ? null : _enviar,
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: Text(
                    _enviando
                        ? 'Enviando…'
                        : (b.enviadoWhatsappEm != null
                              ? 'Reenviar WhatsApp'
                              : 'Enviar WhatsApp'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (b == null && !gerando)
            Text(
              widget.temPauta
                  ? (podeGerar
                        ? 'Nenhum briefing ainda. Toque em "Gerar briefing".'
                        : 'Nenhum briefing gerado para esta sessão.')
                  : 'O briefing fica disponível quando a pauta for importada.',
              style: pequeno,
            ),
          if (gerando)
            Row(
              children: [
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    'A IA está lendo a pauta e preparando a posição sugerida para cada item. Isso pode levar até 2 minutos; pode sair da tela.',
                    style: pequeno,
                  ),
                ),
              ],
            ),
          if (b != null && b.presoEm() && !_gerando)
            Text(
              'A geração anterior não terminou. Toque em "Tentar de novo".',
              style: pequeno?.copyWith(color: cs.error),
            ),
          if (b != null && b.status == 'erro' && !gerando)
            Text(
              b.erro ?? 'Falha ao gerar o briefing.',
              style: pequeno?.copyWith(color: cs.error),
            ),
          if (b != null && b.pronto) ...[
            if (b.resumoGeral != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RESUMO GERAL',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(b.resumoGeral!),
                  ],
                ),
              ),
            for (final i in b.itens)
              KeyedSubtree(
                key: widget.chaveDoItem?.call(i.pautaItemId),
                child: ItemBriefingTile(
                  key: ValueKey(
                    '${i.pautaItemId}-${i.posicao}-${i.justificativa.hashCode}',
                  ),
                  item: i,
                  podeEditar: podeGerar,
                  salvando: _salvandoItem == i.pautaItemId,
                  onSalvar: (corpo) => _editar(i.pautaItemId, corpo),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
