// Textos e ordenação do radar territorial completo.

import '../data/models/radar_completo_modelos.dart';
import 'emendas_vocabulario.dart';

/// Máximo de locais na tabela (igual à web: slice(0, 100)).
const limiteLinhasRadar = 100;

/// "Votos × demandas × destinações por bairro de Salvador · eleição 2024/BA".
String subtituloRadar(RadarCompleto r) {
  final por = r.escopo == 'bairros'
      ? 'bairro de ${r.municipioNome ?? 'município-base'}'
      : 'município';
  final eleicao = r.anoEleicao == null
      ? ''
      : ' · eleição ${r.anoEleicao}/${r.uf}';
  return 'Votos × demandas × destinações por $por$eleicao';
}

/// Linhas visíveis: filtro por nome (sem acento/caixa) e corte em 100.
List<LinhaRadar> linhasVisiveis(List<LinhaRadar> todas, {String busca = ''}) {
  final q = _norm(busca);
  final filtradas = q.isEmpty
      ? todas
      : todas.where((l) => _norm(l.nome).contains(q)).toList();
  return filtradas.take(limiteLinhasRadar).toList();
}

String _norm(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  const para = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
  final b = StringBuffer();
  for (final c in s.trim().toLowerCase().split('')) {
    final i = de.indexOf(c);
    b.write(i >= 0 ? para[i].toLowerCase() : c);
  }
  return b.toString();
}

/// "3 (1 saúde)" / "3".
String textoDemandasAbertas(LinhaRadar l) => l.demandasSaude > 0
    ? '${l.demandasAbertas} (${l.demandasSaude} saúde)'
    : '${l.demandasAbertas}';

/// Áreas da linha por extenso.
String textoAreas(LinhaRadar l) => l.areas.isEmpty
    ? '—'
    : l.areas.map((a) => rotulo(rotuloArea, a)).join(', ');

/// Milhares com ponto (pt-BR): 12345 -> "12.345".
String inteiroBr(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}$b';
}
