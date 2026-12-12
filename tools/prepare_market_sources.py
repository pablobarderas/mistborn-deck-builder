"""Comprueba o prepara las fuentes físicas de los borradores sin sustituir archivos."""

import argparse
import hashlib
import os
from pathlib import Path
import shutil
import stat
import sys
import tempfile

import market_drafts
import market_inventory

ROOT = market_inventory.ROOT
PREFIX = "res://evidencia_local/src_005/"


def requirements():
    result = {}
    _, hashes = market_drafts.check_inventory(market_drafts.read_json(market_inventory.INVENTORY))
    for entry in market_drafts.report()["borradores"]["detalle"]:
        doc = market_drafts.read_json(ROOT / "data" / entry["archivo"])
        source = doc["fuentes"][0]
        path = source["ruta"]
        # No usar directamente una ruta de autoría como destino de escritura.
        name = path.split("/")[-1]
        if name not in market_inventory.SCAN_NAMES:
            raise ValueError("Nombre de hoja fuera del inventario")
        for folder in ("", "actual/", "e32/"):
            if path == PREFIX + folder + name:
                break
        else:
            raise ValueError(f"Destino no permitido para {name}")
        relative = Path("src_005") / folder / name
        if hashes[name] != source["sha256"]:
            raise ValueError(f"Huella distinta del inventario para {name}")
        result[relative] = hashes[name]
    return result


def exists(path, directory=False):
    """No recorrer enlaces ni otros puntos de reanálisis de Windows."""
    try:
        info = path.lstat()
    except FileNotFoundError:
        return False
    reparse = getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT
    expected = stat.S_ISDIR if directory else stat.S_ISREG
    if reparse or not expected(info.st_mode):
        raise ValueError(f"Enlace o tipo no permitido: {path.name}")
    return True


def check_folder(path):
    if ".." in path.parts:
        raise ValueError("Indique una carpeta sin segmentos ascendentes")
    path = path.absolute()
    for parent in reversed(path.parents):
        exists(parent, directory=True)
    return exists(path, directory=True)


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            checksum.update(chunk)
    return checksum.hexdigest()


def plan(root, folders, sheets):
    marker = root / ".gdignore"
    check_folder(root)
    marked = exists(marker)
    for folder in folders:
        if not check_folder(folder):
            raise ValueError("Carpeta de origen inexistente")
    pending = []
    missing = []
    for relative, expected in sheets.items():
        if relative.is_absolute() or relative.drive or relative.root or ".." in relative.parts:
            raise ValueError("Destino fuera del directorio de evidencia")
        dest = root / relative
        check_folder(dest.parent)
        if exists(dest):
            if digest(dest) != expected:
                raise ValueError(f"Destino distinto, se conserva: {dest.name}")
            continue
        for folder in folders:
            candidate = folder / dest.name
            if exists(candidate) and digest(candidate) == expected:
                pending.append((candidate, dest, expected))
                break
        else:
            missing.append(dest.name)
    if missing:
        raise ValueError("Faltan copias coincidentes: " + ", ".join(missing))
    return marked, pending


def install(source, dest, expected):
    check_folder(dest.parent)
    dest.parent.mkdir(parents=True, exist_ok=True)
    check_folder(source.parent)
    if not exists(source):
        raise ValueError(f"Ya no está disponible: {dest.name}")
    with tempfile.TemporaryDirectory(dir=dest.parent) as stage:
        temporary = Path(stage) / "copy.tmp"
        shutil.copyfile(source, temporary)
        if digest(temporary) != expected:
            raise ValueError(f"El origen cambió durante la copia: {dest.name}")
        # El enlace se crea sobre la copia temporal, nunca sobre el original.
        # Falla si otro proceso ya ha creado el destino.
        os.link(temporary, dest)


def prepare(root, folders, sheets, apply):
    marked, pending = plan(root, folders, sheets)
    if apply:
        root.mkdir(parents=True, exist_ok=True)
        if not marked:
            (root / ".gdignore").touch(exist_ok=False)
        for source, dest, expected in pending:
            install(source, dest, expected)
        if not plan(root, [], sheets)[0]:
            raise ValueError("Falta el marcador de exclusión de Godot")
    return len(pending), not marked


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-root", action="append", type=Path, default=[],
                        help="Carpeta con PNG extraídos, repetible")
    parser.add_argument("--apply", action="store_true", help="Crear solo los archivos ausentes")
    args = parser.parse_args()
    sheets = requirements()
    count, marker = prepare(ROOT / "evidencia_local", args.source_root, sheets, args.apply)
    print(f"Hojas: {len(sheets)}. Ya presentes: {len(sheets) - count}. "
          f"{'Preparadas' if args.apply else 'Por preparar'}: {count}. "
          f"Marcador pendiente: {'sí' if marker and not args.apply else 'no'}.")


if __name__ == "__main__":
    try:
        main()
    except ValueError as error:
        sys.exit(f"Preparación rechazada: {error}")
    except OSError as error:
        sys.exit(f"Error local de lectura o escritura ({error.errno}). Revise los permisos y NTFS.")
