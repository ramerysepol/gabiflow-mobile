import 'package:flutter/material.dart';

import '../../domain/config_logica.dart';
import 'emendas_comuns.dart';

/// Fonte pública: autor no Portal, chave da API (nunca exibida), sincronização
/// automática e "Testar conexão / Importar agora".
class ConfigSecaoFonte extends StatefulWidget {
  const ConfigSecaoFonte({
    super.key,
    required this.r,
    required this.chaveConfigurada,
    required this.somenteLeitura,
    required this.podeImportar,
    required this.alterado,
    required this.aoMudar,
    required this.aoImportar,
  });

  final RascunhoConfig r;
  final bool chaveConfigurada;
  final bool somenteLeitura;
  final bool podeImportar;
  final bool alterado;
  final VoidCallback aoMudar;
  final VoidCallback aoImportar;

  @override
  State<ConfigSecaoFonte> createState() => _State();
}

class _State extends State<ConfigSecaoFonte> {
  bool _mostrar = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mutado = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final testar =
        widget.podeImportar && widget.chaveConfigurada && !widget.alterado;
    return CartaoSecao(
      titulo: 'Portal da Transparência (emendas federais)',
      icone: Icons.cloud_download_outlined,
      subtitulo:
          'A execução (empenhado, liquidado, pago) das emendas federais é importada sozinha. Cadastre a chave em portaldatransparencia.gov.br/api-de-dados/cadastrar-email com o e-mail do gabinete.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: r.autor,
            enabled: !widget.somenteLeitura,
            onChanged: (v) {
              r.autor = v;
              widget.aoMudar();
            },
            decoration: const InputDecoration(
              labelText: 'Nome do autor como consta no Portal',
              hintText: 'ex.: FULANO DE TAL',
              helperText:
                  'A grafia pode divergir do nome de urna; use a do Portal.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            enabled: !widget.somenteLeitura,
            obscureText: !_mostrar,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (v) {
              r.novaChave = v;
              widget.aoMudar();
            },
            decoration: InputDecoration(
              labelText: 'Chave da API (chave-api-dados)',
              hintText: widget.chaveConfigurada
                  ? '•••••••• (deixe vazio para manter)'
                  : 'Cole a chave recebida por e-mail',
              helperText: widget.chaveConfigurada
                  ? 'Chave já configurada. Guardada criptografada; nunca é exibida de novo.'
                  : 'Guardada criptografada; nunca é exibida de novo.',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _mostrar ? 'Ocultar chave' : 'Mostrar chave digitada',
                icon: Icon(_mostrar ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _mostrar = !_mostrar),
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sincronização automática diária'),
            subtitle: const Text(
              'Às 6h, importa a execução das emendas do autor acima e avança o status das destinações (nunca retrocede).',
            ),
            value: r.syncAutomatico,
            onChanged: widget.somenteLeitura
                ? null
                : (v) {
                    r.syncAutomatico = v;
                    widget.aoMudar();
                  },
          ),
          OutlinedButton.icon(
            onPressed: testar ? widget.aoImportar : null,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Testar conexão / Importar agora'),
          ),
          if (widget.alterado)
            Text('Salve as alterações antes de testar.', style: mutado)
          else if (!widget.chaveConfigurada)
            Text('Informe a chave e salve para testar.', style: mutado),
        ],
      ),
    );
  }
}
