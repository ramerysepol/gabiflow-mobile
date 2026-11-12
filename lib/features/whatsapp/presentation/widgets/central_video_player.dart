import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Reprodutor de vídeo (chewie) para o visualizador de mídia.
class CentralVideoPlayer extends StatefulWidget {
  const CentralVideoPlayer({super.key, required this.url});

  final String url;

  @override
  State<CentralVideoPlayer> createState() => _CentralVideoPlayerState();
}

class _CentralVideoPlayerState extends State<CentralVideoPlayer> {
  late final VideoPlayerController _video;
  ChewieController? _chewie;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _video = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _video
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() {
            _chewie = ChewieController(
              videoPlayerController: _video,
              autoPlay: true,
              allowFullScreen: false,
              allowMuting: true,
            );
          });
        })
        .catchError((Object e) {
          if (mounted) setState(() => _erro = e.toString());
        });
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_erro != null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Não foi possível reproduzir o vídeo.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70),
        ),
      );
    }
    if (_chewie == null) {
      return const CircularProgressIndicator(color: Colors.white);
    }
    return Chewie(controller: _chewie!);
  }
}
