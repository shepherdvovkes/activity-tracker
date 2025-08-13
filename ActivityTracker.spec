# -*- mode: python ; coding: utf-8 -*-


a = Analysis(
    ['simple_tracker.py'],
    pathex=[],
    binaries=[],
    datas=[('config', 'config'), ('requirements.txt', '.')],
    hiddenimports=['pynput.keyboard._darwin', 'pynput.mouse._darwin', 'psycopg2', 'dotenv', 'AppKit', 'Cocoa'],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='ActivityTracker',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon=['assets/icon.icns'],
)
app = BUNDLE(
    exe,
    name='ActivityTracker.app',
    icon='assets/icon.icns',
    bundle_identifier=None,
)
