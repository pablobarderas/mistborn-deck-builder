"""Lectura estricta de las tablas de autoría de E3.2, sin interpretar efectos."""

import re

from market_inventory import INVENTORY, SCAN_NAMES

READINGS = INVENTORY.with_name("cotejo-mercado.md")
IDENTITIES = "| ID | Fila y lado | Carta | Tipo | Copias declaradas |"
FIRST_COSTS = "| Fila y lado | Coste | Lectura confirmada |"
OTHER_COSTS = "| ID | Carta | Copias | Coste | Lectura confirmada |"


def table(lines, header):
    if lines.count(header) != 1:
        raise ValueError(f"Se esperaba una tabla {header}")
    start = lines.index(header) + 1
    width = header.count("|") - 1
    if start >= len(lines) or not re.fullmatch(r"\|(?: :?-{3,}:? \|){" + str(width) + "}", lines[start]):
        raise ValueError(f"Separador de tabla inválido en {header}")
    for line in lines[start + 1:]:
        if not line.startswith("|"):
            break
        cells = [part.strip() for part in line.split("|")[1:-1]]
        if not line.endswith("|") or len(cells) != width or not all(cells):
            raise ValueError(f"Fila inválida en {header}")
        yield cells


def cost(text):
    if not re.fullmatch("[1-9][0-9]*", text):
        raise ValueError(f"Coste inválido en E3.2: {text}")
    return int(text)


def read_costs(rows, path=READINGS):
    lines = path.read_text(encoding="utf-8").splitlines()
    sections = [i for i, line in enumerate(lines) if line.startswith("## ")]
    headers = [f"## Lote {i} · {name}" for i, name in enumerate(SCAN_NAMES, 1)]
    if [lines[i] for i in sections if lines[i].startswith("## Lote ")] != headers:
        raise ValueError("Lotes de mercado ausentes, duplicados o desordenados")
    expected = {f"`{row['id']}`": row for row in rows}
    costs = {}
    for number, (name, header) in enumerate(zip(SCAN_NAMES, headers), 1):
        start = lines.index(header)
        end = next((i for i in sections if i > start), len(lines))
        block = lines[start + 1:end]
        first = number == 1
        tables = [line for line in block if line.startswith("|")]
        positions = {}
        if first:
            for position, amount, _ in table(block, FIRST_COSTS):
                if position in positions:
                    raise ValueError(f"Posición duplicada en lote 1: {position}")
                positions[position] = cost(amount)
        count = 0
        for fields in table(block, IDENTITIES if first else OTHER_COSTS):
            key = fields[0]
            row = expected.get(key)
            if not row or row["fuente"] != name or row["id"] in costs:
                raise ValueError(f"ID de mercado duplicado o ajeno a {name}: {key}")
            if first:
                _, position, title, kind, copies = fields
                side = {"izquierda": "izq.", "derecha": "der."}[row["posicion"]]
                if (position != f"{row['fila']} {side}" or position not in positions
                        or kind.lower() != row["clase_auditoria"]):
                    raise ValueError(f"Localizador o clase discordante: {key}")
                amount = positions.pop(position)
            else:
                _, title, copies, value, _ = fields
                amount = cost(value)
            if title != row["nombre_auditoria"] or copies != str(row["copias_declaradas"]):
                raise ValueError(f"Nombre o copias discordantes: {key}")
            costs[row["id"]] = amount
            count += 1
        if positions or len(tables) != (count + 2) * (2 if first else 1):
            raise ValueError(f"Filas de tabla sin asignar en {name}")
    if len(costs) != len(rows):
        raise ValueError("Faltan costes de mercado en E3.2")
    return costs
