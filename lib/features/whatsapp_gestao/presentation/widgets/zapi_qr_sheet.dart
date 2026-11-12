// Conexao da Z-API por QR Code: mostra o QR devolvido pela rota, renova antes
// de vencer e acompanha o status ate conectar. A pessoa le o QR com OUTRO
// aparelho (WhatsApp > Aparelhos conectados).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gestao_http.dart';
import '../../domain/conexao_qr_logica.dart';
import '../providers/integracoes_providers.dart';
import '../providers/numeros_providers.dart';
import 'abrir_painel_web.dart';
import '../../domain/painel_web.dart';

Future<void> abrirQrZapi(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  isDismissible: false,
  showDragHandle: true,
  builder: (_) => const _Qr(),
);

class _Qr extends ConsumerStatefulWidget {
  const _Qr();
  @override
  ConsumerState<_Qr> createState() => _State();
}

class _State extends ConsumerState<_Qr> {
  EstadoQr _e = const EstadoQr(FaseQr.desconhecida);
  DateTime _gerado = DateTime.now();
  Timer? _timer;
  bool _ocupado = false;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _renovar();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _definir(EstadoQr e) {
    if (!mounted) return;
    setState(() => _e = e);
    if (e.conectado) {
      _timer?.cancel();
      ref.invalidate(statusZapiProvider);
      ref.invalidate(numerosGabineteProvider);
    }
  }

  Future<void> _renovar() async {
    if (_ocupado) return;
    _ocupado = true;
    if (mounted) setState(() => _carregando = true);
    try {
      _definir(await ref.read(numerosDataSourceProvider).qrZapi());
      _gerado = DateTime.now();
    } catch (e) {
      _definir(EstadoQr(FaseQr.erro, mensagem: textoErro(e)));
    } finally {
      _ocupado = false;
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _tick() async {
    if (_ocupado || _e.conectado || _e.fase == FaseQr.semCredenciais) return;
    try {
      final st = await ref.read(numerosDataSourceProvider).statusZapi(_e);
      if (st.conectado) return _definir(st);
    } catch (_) {
      // falha de rede no acompanhamento: tenta de novo no proximo ciclo
    }
    if (_e.mostraQr && qrPrecisaRenovar(_gerado, DateTime.now())) _renovar();
  }

  Widget _imagem() {
    final img = decodificarQr(_e.qrcode ?? '');
    if (img.bytes != null) {
      return Image.memory(
        img.bytes!,
        width: 240,
        height: 240,
        gaplessPlayback: true,
      );
    }
    if (img.url != null) {
      return Image.network(img.url!, width: 240, height: 240);
    }
    return const Text('Não foi possível exibir o QR Code. Atualize.');
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    Widget corpo;
    if (_e.conectado) {
      corpo = Column(
        children: [
          const Icon(Icons.check_circle_rounded, size: 64, color: Colors.green),
          const SizedBox(height: 8),
          Text('WhatsApp conectado', style: tt.titleMedium),
          if ((_e.telefone ?? '').isNotEmpty) Text(_e.telefone!),
        ],
      );
    } else if (_e.fase == FaseQr.semCredenciais) {
      corpo = Column(
        children: [
          const Text(
            'As credenciais da Z-API (Instance ID e tokens) ainda não foram configuradas '
            'neste gabinete. Configure no painel web.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () =>
                abrirPainelWeb(context, caminhoCredenciaisWhatsapp),
            child: const Text('Abrir credenciais no navegador'),
          ),
        ],
      );
    } else if (_e.mostraQr) {
      corpo = Column(
        children: [
          _imagem(),
          const SizedBox(height: 12),
          Text(
            'No outro aparelho: WhatsApp > Configurações > Aparelhos conectados > '
            'Conectar um aparelho, e leia este QR Code.',
            textAlign: TextAlign.center,
            style: tt.bodyMedium,
          ),
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
          const SizedBox(height: 4),
          Text(
            'Aguardando a leitura. O QR renova sozinho.',
            style: tt.bodySmall,
          ),
        ],
      );
    } else if (_carregando) {
      corpo = const Padding(
        padding: EdgeInsets.all(40),
        child: CircularProgressIndicator(),
      );
    } else {
      corpo = Text(
        _e.mensagem ?? 'Sem QR Code no momento.',
        textAlign: TextAlign.center,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Conectar WhatsApp (Z-API)', style: tt.titleMedium),
            const SizedBox(height: 12),
            corpo,
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_e.conectado)
                  OutlinedButton.icon(
                    onPressed: _carregando ? null : _renovar,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Atualizar QR'),
                  ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(_e.conectado ? 'Concluir' : 'Fechar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
