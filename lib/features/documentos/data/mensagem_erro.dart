import '../../../core/network/friendly_error.dart';
import '../../demands/data/datasources/erro_api.dart';

/// Mensagem para a pessoa: usa o texto do servidor (ErroApi) ou a genérica.
String mensagemDoErro(Object e) =>
    e is ErroApi ? e.mensagem : mensagemAmigavel(e);

/// Mensagens da correção de português do texto inteiro, por código do servidor.
String mensagemCorrecao(Object e) {
  if (e is ErroApi) {
    switch (e.codigo) {
      case 'TEXTO_LONGO':
        return 'O texto é longo demais para corrigir de uma vez (máximo de 25.000 caracteres).';
      case 'RATE_LIMITED':
        return 'Muitas correções seguidas. Aguarde um instante e tente de novo.';
      case 'IA_CONFIG':
        return 'A inteligência artificial não está configurada neste gabinete. Procure o administrador.';
      case 'IA_INDISPONIVEL':
        return 'A inteligência artificial está indisponível no momento. Tente de novo em instantes.';
      case 'IA_TEMPO_ESGOTADO':
        return 'A correção demorou demais e foi interrompida. Tente de novo.';
      case 'IA_FALHOU':
        return 'A inteligência artificial falhou ao corrigir o texto. Tente de novo.';
    }
  }
  return mensagemDoErro(e);
}
