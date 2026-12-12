"""Cruza los borradores del mercado con E3.1 sin leer ni distribuir originales."""

import json
import re
import sys

import market_inventory as inventory
from market_costs import read_costs

# Lista cerrada de archivos de autoría. No inferir identidad por el título.
DRAFTS = {
    "sobrevivir": "mercado_01_f01_izquierda",
    "lanzamonedas": "mercado_01_f02_derecha",
    "equilibrio": "mercado_01_f03_izquierda",
    "asesinar": "mercado_02_f03_izquierda",
    "conservar": "mercado_02_f03_derecha",
    "brazo_peltre": "mercado_02_f04_derecha",
    "perseguir": "mercado_03_f01_derecha",
    "esconderse": "mercado_03_f02_izquierda",
    "trifulca": "mercado_05_f01_izquierda",
    "soldado": "mercado_05_f01_derecha",
    "nube_cobre": "mercado_06_f01_izquierda",
    "informador": "mercado_06_f04_izquierda",
    "mataneblinos": "mercado_08_f02_derecha",
    "rebelde": "mercado_08_f03_izquierda",
    "ruina": "mercado_08_f03_derecha",
    "infiltrarse": "mercado_08_f04_izquierda",
}


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"Clave JSON duplicada: {key}")
        result[key] = value
    return result


def invalid_constant(value):
    raise ValueError(f"Constante JSON inválida: {value}")


def read_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object,
                          parse_constant=invalid_constant)
    except (OSError, ValueError, RecursionError) as error:
        raise ValueError(f"{path.name}: {error}") from error


def require(condition, field):
    if not condition:
        raise ValueError(f"Valor incorrecto en {field}")


def singleton(value, field):
    require(isinstance(value, list) and len(value) == 1 and isinstance(value[0], dict), field)
    return value[0]


def check_inventory(data):
    rows = inventory.audit_rows()
    require(isinstance(data, dict) and data.get("estado") == "inventario_no_admitido"
            and inventory.same_typed(data.get("version"), 1), "inventario")
    require(len(rows) == len({row["id"] for row in rows}) == 65
            and sum(row["copias_declaradas"] for row in rows) == 82
            and inventory.same_typed(data.get("disenos"), rows), "disenos")
    sources = data.get("fuentes")
    require(isinstance(sources, list) and len(sources) == len(inventory.SCAN_NAMES), "fuentes")
    hashes = {}
    for item, name in zip(sources, inventory.SCAN_NAMES):
        require(isinstance(item, dict) and item.get("archivo") == name
                and isinstance(item.get("sha256"), str)
                and re.fullmatch("[0-9a-f]{64}", item["sha256"]), name)
        hashes[name] = item["sha256"]
    return rows, hashes


def check_draft(stem, data, row, digest, cost):
    require(isinstance(data, dict) and data.get("idioma") == "es"
            and data.get("id_catalogo") == f"mistborn_es_{stem}_perfil_aislado", "catálogo")
    card = singleton(data.get("cartas"), "cartas")
    card_id = "perseguir" if stem == "perseguir" else row["id"]
    require(row["clase_auditoria"] in ("aliado", "rojo", "azul", "naranja", "amarillo", "atium"), "clase")
    kind = "aliado" if row["clase_auditoria"] == "aliado" else "accion"
    for key, expected in (("id", card_id), ("nombre", row["nombre_auditoria"]),
                          ("coste_compra", cost), ("tipo", kind), ("cantidad", row["copias_declaradas"])):
        require(inventory.same_typed(card.get(key), expected), key)
    if row["clase_auditoria"] == "atium":
        require(card.get("metales") == ["atium"], "símbolo de Atium")
    revision = card.get("revision")
    require(isinstance(revision, dict) and revision.get("estado") == "borrador", "revision")
    source = singleton(data.get("fuentes"), "fuentes")
    ref = singleton(card.get("fuentes"), "cartas.fuentes")
    name = row["fuente"]
    number = inventory.SCAN_NAMES.index(name) + 1
    source_id = f"src_005_mercado_{number}"
    require(source.get("id") in (source_id, source_id + "_local")
            and ref.get("id") == source["id"], "referencia de fuente")
    require(source.get("tipo") == "carta_fisica" and source.get("url") is None
            and source.get("sha256") == digest, "fuente física o huella")
    require(source.get("ruta") in [f"res://evidencia_local/src_005/{folder}{name}"
                                  for folder in ("", "actual/", "e32/")], "ruta")
    prefix = f"{name}, fila {row['fila']} {row['posicion']}"
    locator = ref.get("localizador")
    require(isinstance(locator, str) and re.fullmatch(re.escape(prefix) + r"(?:[;,] .+)?", locator),
            "localizador")
    return card_id


def report(folder=inventory.ROOT / "data", manifest=inventory.INVENTORY):
    rows, hashes = check_inventory(read_json(manifest))
    costs = read_costs(rows)
    by_id = {value: key for key, value in DRAFTS.items()}
    require(len(by_id) == len(DRAFTS) and by_id.keys() <= {row["id"] for row in rows},
            "asignación de diseños")
    linked, missing = [], []
    for row in rows:
        key = row["id"]
        entry = {"id": key, "copias": row["copias_declaradas"]}
        if key not in by_id:
            missing.append(entry)
            continue
        stem = by_id[key]
        path = folder / f"{stem}.json"
        data = read_json(path)
        try:
            card_id = check_draft(stem, data, row, hashes[row["fuente"]], costs[key])
        except ValueError as error:
            raise ValueError(f"{path.name}: {error}") from error
        linked.append(dict(entry, archivo=path.name, id_carta=card_id, coste_compra=costs[key]))

    def group(items):
        return {"disenos": len(items), "copias": sum(item["copias"] for item in items),
                "detalle": items}

    return {"estado": "inventario_no_admitido", "borradores": group(linked),
            "sin_vinculo": group(missing)}


if __name__ == "__main__":
    try:
        print(json.dumps(report(), indent=2))
    except (OSError, ValueError) as error:
        sys.exit(f"Cruce rechazado: {error}")
