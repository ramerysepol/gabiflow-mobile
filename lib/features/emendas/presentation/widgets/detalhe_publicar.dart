import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/publicacao_logica.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/envelopes_providers.dart';
import 'emendas_comuns.dart';
import 'publicar_qrcode.dart';

/// Página pública da destinação: liga/desliga, texto, QR Code, placa e link.
class DetalhePublicar extends ConsumerStatefulWidget {
  const DetalhePublicar({
    super.key,
    required this.d,
    required this.podeEditar,
    required this.aoAlterar,
  });

  final DestinacaoDetalhe d;
  final bool podeEditar;
  final VoidCallback aoAlterar;

  @override
  ConsumerState<DetalhePublicar> createState() => _State();
}

class _State extends ConsumerState<DetalhePublicar> {
  late final _titulo = TextEditingController(
    text: widget.d.tituloPublico ?? '',
  );
  late final _desc = TextEditingController(
    text: widget.d.descricaoPublica ?? '',
  );
  bool _salvando = false;
  bool _baixandoPdf = false;

  bool get _publica => widget.d.base.publica;

  @override
  void didUpdateWidget(DetalhePublicar old) {
    super.didUpdateWidget(old);
    final d = widget.d;
    if (d.tituloPublico != old.d.tituloPublico) {
      _titulo.text = d.tituloPublico ?? '';
    }
    if (d.descricaoPublica != old.d.descricaoPublica) {
      _desc.text = d.descricaoPublica ?? '';
    }
  }

  @override
  void dispose() {
    _titulo.dispose();
    _desc.dispose();
    super.dispose();
  }

  bool get _textoAlterado => textoPublicoAlterado(
    titulo: _titulo.text,
    descricao: _desc.text,
    tituloSalvo: widget.d.tituloPublico,
    descricaoSalva: widget.d.descricaoPublica,
  );

  Future<bool> _confirmar(bool publicar) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          publicar
              ? 'Publicar esta destinação?'
              : 'Desativar a página pública?',
        ),
        content: Text(
          publicar
              ? 'Qualquer pessoa com o link ou o QR Code verá título, objeto, '
                    'beneficiário, status e as fotos marcadas como públicas. '
                    'Sem dados de pessoa física.'
              : 'O link e o QR Code deixam de funcionar até publicar de novo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(publicar ? 'Publicar' : 'Desativar'),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _aplicar(bool publica) async {
    setState(() => _salvando = true);
    try {
      await ref
          .read(emendasExtrasDsProvider)
          .publicar(
            widget.d.id,
            corpoPublicar(
              publica: publica,
              titulo: _titulo.text,
              descricao: _desc.text,
            ),
          );
      widget.aoAlterar();
      if (mounted) {
        avisar(
          context,
          publica ? 'Página pública publicada' : 'Página pública desativada',
        );
      }
    } catch (e) {
      if (servidorContinuaTrabalhando(e)) {
        // Publicar chama a IA; o proxy desistiu mas o servidor segue. Recarrega
        // agora e de novo depois, em vez de mostrar erro.
        widget.aoAlterar();
        if (mounted) {
          avisar(context, mensagemServidorContinua);
          emendasAtualizadoDepois(context);
        }
      } else if (mounted) {
        avisar(context, mensagemErroEmenda(e));
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _alternar(bool v) async {
    if (!widget.podeEditar || _salvando) return;
    if (await _confirmar(v)) await _aplicar(v);
  }

  Future<void> _copiar(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) avisar(context, 'Link copiado');
  }

  Future<void> _placa() async {
    setState(() => _baixandoPdf = true);
    try {
      final f = await ref
          .read(emendasExtrasDsProvider)
          .baixarQrcode(
            ArquivoRemoto(ref.read(apiClientProvider)),
            widget.d.id,
            'pdf',
            nomeSugerido: 'placa-${widget.d.slugPublico ?? widget.d.id}.pdf',
          );
      await abrirPdf(f);
    } on ArquivoRemotoException catch (e) {
      if (mounted) avisar(context, e.mensagem);
    } finally {
      if (mounted) setState(() => _baixandoPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final url = d.urlPublica;
    return CartaoSecao(
      titulo: 'Página pública e QR Code',
      icone: Icons.public,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Publicar esta destinação'),
            subtitle: const Text(
              'Página com título, objeto, beneficiário, status e fotos públicas. Sem dados de pessoa física.',
            ),
            value: _publica,
            onChanged: widget.podeEditar && !_salvando ? _alternar : null,
          ),
          TextField(
            controller: _titulo,
            enabled: widget.podeEditar,
            maxLength: 160,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Título público',
              hintText: 'Vazio: a IA sugere ao publicar',
              border: OutlineInputBorder(),
            ),
          ),
          TextField(
            controller: _desc,
            enabled: widget.podeEditar,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Descrição em linguagem cidadã',
              hintText: 'Vazio: a IA sugere ao publicar',
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.podeEditar && _publica && _textoAlterado)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton.icon(
                onPressed: _salvando ? null : () => _aplicar(true),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Salvar texto público'),
              ),
            ),
          if (_salvando)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(),
            ),
          if (_publica && url != null) ...[
            const SizedBox(height: 12),
            PublicarQrCode(destinacaoId: d.id, versao: '${d.slugPublico}'),
            const SizedBox(height: 8),
            SelectableText(url, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _copiar(url),
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copiar link'),
                ),
                OutlinedButton.icon(
                  onPressed: () => Share.share(url),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Compartilhar link'),
                ),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Abrir página'),
                ),
                OutlinedButton.icon(
                  onPressed: _baixandoPdf ? null : _placa,
                  icon: _baixandoPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('PDF da placa'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
