// Resultados de "Publicar" e "Gerar ofício de indicação".

import 'leitura.dart';

class ResultadoPublicar {
  final bool publica;
  final String? slugPublico;
  final String? urlPublica;
  const ResultadoPublicar(this.publica, this.slugPublico, this.urlPublica);

  factory ResultadoPublicar.fromJson(Map<String, dynamic> j) =>
      ResultadoPublicar(
        booleano(j['publica']),
        txtN(j['slugPublico']),
        txtN(j['urlPublica']),
      );
}

class OficioGerado {
  final int documentoId;
  final int? oficioId;
  final String numero;
  const OficioGerado(this.documentoId, this.oficioId, this.numero);

  factory OficioGerado.fromJson(Map<String, dynamic> j) => OficioGerado(
    inteiro(j['documentoId']),
    inteiroN(j['oficioId']),
    txt(j['numero']),
  );
}
