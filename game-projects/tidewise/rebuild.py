"""Rebuild the self-contained browser game using Godot 4.7.2."""
from pathlib import Path
import os, shutil, subprocess, sys, tempfile
root = Path(__file__).resolve().parent
repo = root.parents[1]
godot = os.environ.get('GODOT') or shutil.which('godot') or '/Users/connorwright/Downloads/Godot.app/Contents/MacOS/Godot'
with tempfile.TemporaryDirectory(prefix='tidewise-build-') as temp:
    work = Path(temp)
    project = work / 'godot'
    shutil.copytree(root / 'godot', project, ignore=shutil.ignore_patterns('.godot'))
    preset = project / 'export_presets.cfg'
    preset.write_text(preset.read_text().replace('../templates/web_nothreads_release.zip', str(root / 'templates/web_nothreads_release.zip')))
    output = work / 'dist'
    output.mkdir()
    subprocess.run([godot, '--headless', '--path', str(project), '--editor', '--import', '--quit'], check=True)
    subprocess.run([godot, '--headless', '--path', str(project), '--', '--smoke-test'], check=True)
    subprocess.run([godot, '--headless', '--path', str(project), '--export-release', 'Web', str(output / 'index.html')], check=True)
    subprocess.run([sys.executable, str(root / 'prepare-web.py'), str(output)], check=True)
    shutil.copytree(output, repo / 'public/games/tidewise', dirs_exist_ok=True)
print('Updated public/games/tidewise. Run pnpm test and pnpm build:pages before publishing.')
