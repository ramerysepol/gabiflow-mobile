#!/usr/bin/env python3
"""Gera os mapas das UFs do app a partir de ~/.gabiflow-tse/mapas/<uf>/.

Uso:  python3 tool/gerar_ufs.py [--origem DIR] [UF ...]

Para cada UF encontrada na origem (exceto BA e SP, que ficam nas classes
escritas à mão e já validadas) o script:
  1. copia <uf>-municipios.topo.json para assets/geo/;
  2. gera lib/features/electoral_data/data/ufs/uf_<uf>.dart (nome, total de
     municípios, centro, zoom, nomes/cores e lookup código IBGE -> mesorregião);
  3. regenera ufs/ufs_geradas.dart (índice com todas as UFs geradas).

Só biblioteca padrão. Rode de novo quando surgir uma UF nova ou mudar a malha.

Zoom (flutter_map): o estado inteiro deve caber numa área de referência de
LARGURA_REF x ALTURA_REF pixels (calibrada para reproduzir BA = 5.5 e SP = 5.9):
  zoom = min(log2(LARGURA_REF*360 / (256*dLon)),
             log2(ALTURA_REF*360  / (256*dMerc)))   arredondado a 0.1
onde dLon é a largura do bbox em graus e dMerc a altura em graus de
projeção Mercator. Limitado a [ZOOM_MIN, ZOOM_MAX] (o mapa usa minZoom 4.5).
"""
import json
import math
import os
import re
import shutil
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
ORIGEM_PADRAO = Path.home() / ".gabiflow-tse" / "mapas"
DESTINO_ASSETS = RAIZ / "assets" / "geo"
DESTINO_DART = RAIZ / "lib" / "features" / "electoral_data" / "data" / "ufs"
MANUAIS = {"ba", "sp"}  # classes escritas à mão; não regenerar

# Municípios que existem (total oficial) mas ainda não têm polígono na malha do
# IBGE. UF -> códigos IBGE. Hoje vazio (MT passou a ter os 142 em 01/12/2026).
SEM_POLIGONO = {}

LARGURA_REF = 380.0
ALTURA_REF = 325.0
ZOOM_MIN = 4.5
ZOOM_MAX = 11.0


def merc(lat):
    return math.degrees(math.log(math.tan(math.pi / 4 + math.radians(lat) / 2)))


def calcular_zoom(bbox):
    d_lon = bbox[2] - bbox[0]
    d_merc = merc(bbox[3]) - merc(bbox[1])
    zs = []
    if d_lon > 0:
        zs.append(math.log2(LARGURA_REF * 360 / (256 * d_lon)))
    if d_merc > 0:
        zs.append(math.log2(ALTURA_REF * 360 / (256 * d_merc)))
    z = min(zs) if zs else ZOOM_MAX
    z = round(z * 10) / 10
    return max(ZOOM_MIN, min(ZOOM_MAX, z))


def lit(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def ler_registro(texto):
    def pega(rx):
        m = re.search(rx, texto)
        if not m:
            raise ValueError("campo ausente no registro: " + rx)
        return m
    nome = pega(r'nome:\s*"([^"]+)"').group(1)
    total = int(pega(r"totalMunicipios:\s*(\d+)").group(1))
    c = pega(r"mapCenter:\s*\[\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\]")
    lon, lat = float(c.group(1)), float(c.group(2))
    return nome, total, lat, lon


def ler_mesorregioes(texto):
    meta = re.findall(
        r'"(\d+)":\s*\{\s*nome:\s*"([^"]*)",\s*cor:\s*"#([0-9A-Fa-f]{6})"', texto)
    if not meta:
        raise ValueError("mesorregiões não encontradas")
    listas = {}
    for chave, corpo in re.findall(r"const M(\d+)\s*=\s*\[(.*?)\]", texto, re.S):
        listas[chave] = re.findall(r'"(\d{7})"', corpo)
    fb = re.search(r'return MESORREGIOES_\w+\["(\d+)"\]\s*\n\s*\}\s*$', texto.strip() + "\n", re.M)
    padrao = re.findall(r'return MESORREGIOES_\w+\["(\d+)"\]', texto)
    if not padrao:
        raise ValueError("chave padrão não encontrada")
    return meta, listas, padrao[-1]


def gerar_uf(uf, pasta):
    sigla = uf.upper()
    topo_origem = pasta / f"{uf}-municipios.topo.json"
    topo = json.loads(topo_origem.read_text(encoding="utf-8"))
    objetos = list(topo["objects"])
    if objetos != [uf]:
        raise ValueError(f"objeto TopoJSON esperado '{uf}', veio {objetos}")
    n_geoms = len(topo["objects"][uf]["geometries"])
    bbox = topo["bbox"]

    nome, total, lat, lon = ler_registro((pasta / "registro-ufs.txt").read_text(encoding="utf-8"))
    sem_poligono = SEM_POLIGONO.get(uf, [])
    if n_geoms + len(sem_poligono) != total:
        raise ValueError(
            f"{sigla}: {n_geoms} geometrias + {len(sem_poligono)} sem polígono != totalMunicipios {total}")
    if not (bbox[0] <= lon <= bbox[2] and bbox[1] <= lat <= bbox[3]):
        raise ValueError(f"{sigla}: centro ({lat}, {lon}) fora do bbox {bbox}")
    meta, listas, padrao = ler_mesorregioes((pasta / f"mesorregioes-{uf}.ts").read_text(encoding="utf-8"))
    chaves = {m[0] for m in meta}
    if padrao not in chaves:
        raise ValueError(f"{sigla}: chave padrão {padrao} inexistente")
    todos = {c for lst in listas.values() for c in lst}
    for c in sem_poligono:
        if c not in todos:
            raise ValueError(f"{sigla}: {c} (sem polígono) não está nas mesorregiões")
    zoom = calcular_zoom(bbox)

    shutil.copyfile(topo_origem, DESTINO_ASSETS / f"{uf}-municipios.topo.json")

    L = []
    L.append("// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.")
    L.append("// ignore_for_file: lines_longer_than_80_chars")
    L.append("import 'dart:ui' show Color;")
    L.append("")
    L.append("import 'package:latlong2/latlong.dart';")
    L.append("")
    L.append("import '../uf_config.dart';")
    L.append("")
    L.append(f"/// {nome} ({total} municípios, {len(meta)} mesorregiões).")
    L.append(f"const UFConfig uf{sigla} = UFConfig(")
    L.append(f"  sigla: {lit(sigla)},")
    L.append(f"  nome: {lit(nome)},")
    L.append(f"  totalMunicipios: {total},")
    L.append(f"  assetPath: 'assets/geo/{uf}-municipios.topo.json',")
    L.append(f"  center: LatLng({lat}, {lon}),")
    L.append(f"  zoom: {zoom},")
    L.append(f"  nomes: _nomes{sigla},")
    L.append(f"  cores: _cores{sigla},")
    L.append(f"  keyOf: _chave{sigla},")
    L.append(f"  fallbackKey: {lit(padrao)},")
    L.append(f"  codigos: _codigos{sigla},")
    if sem_poligono:
        L.append("  semPoligono: [" + ", ".join(lit(c) for c in sem_poligono) + "],")
    L.append(");")
    L.append("")
    L.append(f"String _chave{sigla}(String codigoIbge) =>")
    L.append(f"    _codigos{sigla}[codigoIbge] ?? {lit(padrao)};")
    L.append("")
    L.append(f"const Map<String, String> _nomes{sigla} = {{")
    for k, n, _ in meta:
        L.append(f"  {lit(k)}: {lit(n)},")
    L.append("};")
    L.append("")
    L.append(f"const Map<String, Color> _cores{sigla} = {{")
    for k, _, c in meta:
        L.append(f"  {lit(k)}: Color(0xFF{c.upper()}),")
    L.append("};")
    L.append("")
    L.append("/// código IBGE (7 dígitos) -> chave da mesorregião")
    L.append(f"const Map<String, String> _codigos{sigla} = {{")
    pares = [f"{lit(cod)}: {lit(k)}," for k in sorted(listas) for cod in listas[k]]
    for i in range(0, len(pares), 3):
        L.append("  " + " ".join(pares[i:i + 3]))
    L.append("};")
    L.append("")
    (DESTINO_DART / f"uf_{uf}.dart").write_text("\n".join(L), encoding="utf-8")
    return sigla, total, zoom


def gerar_indice(siglas):
    L = ["// GERADO por tool/gerar_ufs.py — não editar à mão.", ""]
    for s in siglas:
        L.append(f"import 'uf_{s.lower()}.dart';")
    L.append("import '../uf_config.dart';")
    L.append("")
    L.append("/// UFs com mapa gerado (todas menos BA e SP, que são escritas à mão).")
    L.append("const Map<String, UFConfig> ufsGeradas = {")
    for s in siglas:
        L.append(f"  '{s}': uf{s},")
    L.append("};")
    L.append("")
    (DESTINO_DART / "ufs_geradas.dart").write_text("\n".join(L), encoding="utf-8")


def main(argv):
    origem = ORIGEM_PADRAO
    filtro = []
    i = 0
    while i < len(argv):
        if argv[i] == "--origem":
            origem = Path(argv[i + 1]).expanduser()
            i += 2
        else:
            filtro.append(argv[i].lower())
            i += 1
    DESTINO_ASSETS.mkdir(parents=True, exist_ok=True)
    DESTINO_DART.mkdir(parents=True, exist_ok=True)

    ufs = sorted(p.name for p in origem.iterdir()
                 if p.is_dir() and len(p.name) == 2 and p.name not in MANUAIS
                 and (p / f"{p.name}-municipios.topo.json").exists()
                 and (p / "registro-ufs.txt").exists())
    if filtro:
        ufs = [u for u in ufs if u in filtro]
    gerados, falhas = [], []
    for uf in ufs:
        try:
            gerados.append(gerar_uf(uf, origem / uf))
        except Exception as e:  # noqa: BLE001
            falhas.append((uf, str(e)))
    # Índice sempre reflete tudo que existe em ufs/ (mesmo em execução parcial).
    existentes = sorted(p.stem[3:].upper() for p in DESTINO_DART.glob("uf_*.dart"))
    gerar_indice(existentes)
    for sigla, total, zoom in gerados:
        print(f"{sigla}: {total} municípios, zoom {zoom}")
    for uf, motivo in falhas:
        print(f"FALHA {uf.upper()}: {motivo}", file=sys.stderr)
    ausentes = sorted({"ac al ap am ce df es go ma mt ms mg pa pb pr pe pi rj rn rs ro rr sc se to".split()[i]
                       for i in range(25)} - set(p.name for p in origem.iterdir() if p.is_dir()))
    if ausentes:
        print("Sem pasta na origem (ainda): " + ", ".join(u.upper() for u in ausentes))
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
