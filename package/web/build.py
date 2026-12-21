"""Bundle the single-threaded Godot Web export as one offline HTML file."""
import argparse
import base64
import gzip
import html
import json
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile


HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1] / 'MARTIN-EXPRES'


def encode(data):
    return base64.b64encode(data).decode('ascii')


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f'Plantilla web inesperada. Se esperaba una vez {old!r}')
    return text.replace(old, new)


def local_loader(template):
    # The stock loader expects a server. Read WASM and both audio worklets
    # from this document instead. Keep the engine and its FS/audio code intact.
    js = template.read('godot.js').decode()
    js = replace_once(js, 'preloader.loadPromise(`${loadPath}.wasm`, size, true);',
                      "Promise.resolve(inflateAsset('motor'));")
    for suffix in ['audio.worklet.js', 'audio.position.worklet.js']:
        key = 'godot.' + suffix
        blob = json.dumps(template.read(key).decode())
        js = replace_once(js, 'return `${loadPath}.' + suffix + '`;',
                          'return URL.createObjectURL(new Blob([' + blob +
                          '],{type:"text/javascript"}));')
    if '</script' in js.lower():
        raise ValueError('La plantilla requiere escape de HTML')
    return js


def build(template_path, output, private):
    music = PROJECT / 'audio/portada.mp3'
    project = (PROJECT / 'project.godot').read_text(encoding='utf-8')
    personalized = 'pink_name=' in project
    if music.exists() != private or personalized != private:
        raise ValueError('Revisa la edición y la música antes de distribuir')
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        pack = Path(tmp).resolve() / 'martin.pck'
        subprocess.run(['godot', '--headless', '--path', str(PROJECT),
                        '--export-pack', 'Web', str(pack)], check=True)
        data = pack.read_bytes()
    if not data.startswith(b'GDPC') or (b'portada.mp3' in data) != private:
        raise ValueError('El paquete exportado no corresponde a esta edición')
    page = (HERE / 'player.html').read_text(encoding='utf-8')
    for key, name in [('FONT','Fredoka.ttf'), ('ICON','panot.svg'), ('TRAINS','trenes.png')]:
        page = page.replace('@@'+key+'@@', encode((PROJECT / 'art' / name).read_bytes()))
    with zipfile.ZipFile(template_path) as template:
        page = replace_once(page, '@@LOADER@@', local_loader(template))
        wasm = template.read('godot.wasm')
        if not wasm.startswith(b'\x00asm'):
            raise ValueError('Falta el motor para WebAssembly')
        page = replace_once(page, '@@MOTOR@@', encode(gzip.compress(wasm, compresslevel=6, mtime=0)))
    page = replace_once(page, '@@PACK@@', encode(gzip.compress(data, compresslevel=4, mtime=0)))
    credits = '\n\n'.join(p.read_text(encoding='utf-8') for p in sorted(
        (PROJECT / 'licenses').glob('*.txt')) if p.name!='NSIS.txt')
    page = replace_once(page, '@@CREDITS@@', html.escape(credits))
    if re.search(r'@@[A-Z]+@@',page):
        raise ValueError('La página tiene marcadores sin rellenar')
    output.write_text(page, encoding='utf-8', newline='\n')
    print(output, output.stat().st_size)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('template', type=Path, help='web_nothreads_release.zip de Godot 4.7.2')
    parser.add_argument('output', type=Path)
    parser.add_argument('--private', action='store_true', help='Edición local personalizada')
    args = parser.parse_args()
    args.output.parent.mkdir(exist_ok=True, parents=True)
    build(args.template, args.output, args.private)
