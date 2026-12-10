# -*- mode: python ; coding: utf-8 -*-
"""Spec PyInstaller du sidecar, en --onedir.

Ce qui suit est charge dynamiquement, donc invisible a l'analyse statique : une
omission ne se voit qu'a l'execution du binaire, jamais au build.
"""

from pathlib import Path

from PyInstaller.utils.hooks import collect_submodules, copy_metadata

# SPEC est fourni par PyInstaller, et build.py compose ce nom de fichier depuis
# `project.name`, qu'un spec ne peut pas relire par import (cf. rules/pyinstaller/build.md).
PACKAGE = Path(SPEC).stem

a = Analysis(
    [f"src/{PACKAGE}/__main__.py"],
    pathex=[],
    binaries=[],
    # Redondant avec le `hook-keyring.py` de PyInstaller, garde volontairement : le hook
    # resout le backend par `collect_submodules`, ceci alimente la decouverte par entry
    # points. Si le hook regresse, l'echec est un NoKeyringError visible du seul binaire.
    datas=copy_metadata("keyring"),
    hiddenimports=[
        # Tires par WinVaultKeyring, jamais par une instruction d'import visible.
        # `hook-win32ctypes.core.py` ne couvre que `win32ctypes.core.*`, pas ceux-ci.
        "win32ctypes.pywin32.win32cred",
        "win32ctypes.pywin32.pywintypes",
        # Aucun hook ne couvre rapidfuzz : son entry point pyinstaller40 s'appelle
        # `tests`, pas `hook-dirs`, et hooks-contrib n'en fournit pas. L'analyse
        # statique prend l'extension C++, pas ses cibles SIMD (issue #391).
        *collect_submodules("rapidfuzz"),
        # Integration par defaut de sentry-sdk 3.0 absente de la liste figee de
        # `hook-sentry_sdk.py` (hooks-contrib 2026.10) : sans elle, `sentry_sdk.init()` leve
        # ModuleNotFoundError dans le binaire fige, que seul un DSN non vide exerce.
        "sentry_sdk.integrations.unraisablehook",
    ],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[
        # Aucune interface graphique dans le sidecar
        "tkinter",
        "PyQt5",
        "PySide2",
        # Le hook pydantic collecte `pydantic.mypy`, qui tire le type checker et sa runtime
        # mypyc dans le binaire ; rien ne l'importe a l'execution.
        "mypy",
    ],
    noarchive=False,
    optimize=0,
)

pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name=PACKAGE,
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    # UPX augmente les faux positifs antivirus, deja un risque sur binaire non signe
    upx=False,
    # --windowed detacherait stdin/stdout sous Windows : sidecar muet, protocole mort
    console=True,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)

coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=False,
    name=PACKAGE,
)
