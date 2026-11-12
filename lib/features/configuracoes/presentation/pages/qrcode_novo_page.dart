import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/qrcode_modelos.dart';
import '../providers/config_providers.dart';
import '../widgets/comuns.dart';

/// Formulário de novo QR Code: evento, tag, validade (0 = ilimitado, até 30
/// dias), limite de usos e, se o gabinete usa a Meta, o template de boas-vindas.
/// Devolve o [QrcodeEvento] criado.
class QrcodeNovoPage extends ConsumerStatefulWidget {
  const QrcodeNovoPage({super.key});

  @override
  ConsumerState<QrcodeNovoPage> createState() => _State();
}

class _State extends ConsumerState<QrcodeNovoPage> {
  final _evento = TextEditingController();
  final _tag = TextEditingController();
  final _dias = TextEditingController(text: '7');
  final _maxUso = TextEditingController();
  TemplateMeta? _template;
  bool _gerando = false;

  @override
  void dispose() {
    _evento.dispose();
    _tag.dispose();
    _dias.dispose();
    _maxUso.dispose();
    super.dispose();
  }

  Future<void> _gerar() async {
    final dias = int.tryParse(_dias.text.trim());
    final uso = lerMaxUso(_maxUso.text);
    final erro =
        validarEvento(nome: _evento.text, tag: _tag.text) ??
        validarValidadeDias(dias) ??
        uso.erro;
    if (erro != null) {
      avisar(context, erro, erro: true);
      return;
    }
    setState(() => _gerando = true);
    try {
      final q = await ref
          .read(qrcodeRepositorioProvider)
          .gerar(
            evento: _evento.text,
            tag: _tag.text,
            validadeDias: dias!,
            maxUso: uso.valor,
            template: _template,
          );
      if (!mounted) return;
      avisar(context, 'QR Code gerado');
      Navigator.of(context).pop(q);
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final templates =
        ref.watch(templatesMetaProvider).valueOrNull ?? const <TemplateMeta>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Novo QR Code')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _evento,
            enabled: !_gerando,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome do evento',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tag,
            enabled: !_gerando,
            autocorrect: false,
            inputFormatters: [
              TextInputFormatter.withFunction(
                (a, n) => n.copyWith(text: formatarTagEvento(n.text)),
              ),
            ],
            decoration: const InputDecoration(
              labelText: 'Tag do evento',
              helperText: 'Letras minúsculas, números, hífen e sublinhado',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dias,
                  enabled: !_gerando,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Validade (dias)',
                    helperText: '0 = ilimitado; máx. 30',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxUso,
                  enabled: !_gerando,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Limite de usos',
                    helperText: 'Vazio = sem limite',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (templates.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<TemplateMeta?>(
              initialValue: _template,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Template de boas-vindas (WhatsApp Meta)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Não enviar template'),
                ),
                for (final t in templates)
                  DropdownMenuItem(
                    value: t,
                    child: Text('${t.nome} (${t.idioma})'),
                  ),
              ],
              onChanged: _gerando ? null : (v) => setState(() => _template = v),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _gerando ? null : _gerar,
            icon: _gerando
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.qr_code_2_rounded),
            label: const Text('Gerar QR Code'),
          ),
        ],
      ),
    );
  }
}
