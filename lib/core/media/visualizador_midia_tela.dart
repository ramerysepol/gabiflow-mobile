import 'package:flutter/material.dart';

import '../network/friendly_error.dart';
import 'salvar_midia_service.dart';
import 'salvar_midia_ui.dart';

/// Abre o visualizador como rota de tela cheia no navegador raiz, de modo que
/// o "voltar" feche só o visualizador (com go_router, usar o contexto de fora
/// fecharia a rota errada).
Future<void> abrirVisualizadorMidia(
  BuildContext context, {
  required Widget midia,
  required String titulo,
  String? url,
  String? local,
  String? nome,
  String? mime,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => VisualizadorMidiaTela(
        midia: midia,
        titulo: titulo,
        url: url,
        local: local,
        nome: nome,
        mime: mime,
      ),
    ),
  );
}

/// Tela própria para ver imagem/vídeo: fundo preto opaco, barra de cima com
/// voltar + título, mídia no meio e barra de baixo fixa com "Baixar" e
/// "Compartilhar". Tem Scaffold/ScaffoldMessenger próprios: todo aviso
/// aparece por cima da mídia.
class VisualizadorMidiaTela extends StatefulWidget {
  const VisualizadorMidiaTela({
    super.key,
    required this.midia,
    required this.titulo,
    this.url,
    this.local,
    this.nome,
    this.mime,
    this.servico,
  });

  final Widget midia;
  final String titulo;
  final String? url;
  final String? local;
  final String? nome;
  final String? mime;

  /// Injetável para testes; por padrão usa [SalvarMidiaService].
  final SalvarMidiaService? servico;

  @override
  State<VisualizadorMidiaTela> createState() => _VisualizadorMidiaTelaState();
}

class _VisualizadorMidiaTelaState extends State<VisualizadorMidiaTela> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final SalvarMidiaService _servico =
      widget.servico ?? SalvarMidiaService();
  bool _baixando = false;
  bool _compartilhando = false;

  Future<void> _baixar() async {
    if (_baixando) return;
    setState(() => _baixando = true);
    try {
      await executarSalvar(
        context,
        () => widget.local != null
            ? _servico.salvarCaminho(widget.local!, mime: widget.mime)
            : _servico.salvarUrl(
                widget.url!,
                nome: widget.nome,
                mime: widget.mime,
              ),
        messengerProprio: _messengerKey.currentState,
        mostrarProgresso: false,
      );
    } finally {
      if (mounted) setState(() => _baixando = false);
    }
  }

  Future<void> _compartilhar() async {
    if (_compartilhando) return;
    setState(() => _compartilhando = true);
    try {
      if (widget.local != null) {
        await _servico.compartilharCaminho(widget.local!);
      } else {
        await _servico.compartilharUrl(
          widget.url!,
          nome: widget.nome,
          mime: widget.mime,
        );
      }
    } catch (e) {
      _messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
    } finally {
      if (mounted) setState(() => _compartilhando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: 'Voltar',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            widget.titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(child: widget.midia),
        bottomNavigationBar: Material(
          color: const Color(0xFF1C1C1E),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _BotaoBarra(
                      icone: Icons.download_rounded,
                      rotulo: 'Baixar',
                      rotuloOcupado: 'Baixando…',
                      ocupado: _baixando,
                      onPressed: _baixar,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _BotaoBarra(
                      icone: Icons.share_rounded,
                      rotulo: 'Compartilhar',
                      rotuloOcupado: 'Preparando…',
                      ocupado: _compartilhando,
                      onPressed: _compartilhar,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BotaoBarra extends StatelessWidget {
  const _BotaoBarra({
    required this.icone,
    required this.rotulo,
    required this.rotuloOcupado,
    required this.ocupado,
    required this.onPressed,
  });

  final IconData icone;
  final String rotulo;
  final String rotuloOcupado;
  final bool ocupado;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        disabledBackgroundColor: Colors.white24,
        disabledForegroundColor: Colors.white70,
      ),
      onPressed: ocupado ? null : onPressed,
      icon: ocupado
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icone),
      label: Text(ocupado ? rotuloOcupado : rotulo),
    );
  }
}
