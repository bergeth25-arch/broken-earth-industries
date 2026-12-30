"""Verify the published mod-source snapshot. No game, SDK or network access."""
from pathlib import Path
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
ALLOWED = {'.uc', '.ini', '.xcommod', '.int', '.fra', '.deu', '.esn', '.ita', '.jpn', '.kor', '.pol', '.rus', '.cht', '.txt', '.md', '.json'}

def verify(root=ROOT):
    catalog = json.loads((root / 'mods/catalog.json').read_text(encoding='utf-8'))
    available = {p.name for p in (root / 'mods').iterdir() if p.is_dir()}
    known = {r['mod'] for r in catalog['mods']}
    if available != known:
        raise ValueError('Mod directory inventory differs from the source catalog')
    count = classes = 0
    for row in catalog['mods']:
        folder = root / 'mods' / row['mod']
        manifest = json.loads((folder / 'source-manifest.json').read_text(encoding='utf-8'))
        if manifest['mod'] != row['mod'] or manifest['workshop_id'] != row['workshop_id']:
            raise ValueError('Mod identity mismatch: ' + row['mod'])
        actual = {p.relative_to(folder).as_posix(): p for p in folder.rglob('*') if p.is_file() and p.name != 'source-manifest.json'}
        if set(actual) != set(manifest['files']):
            raise ValueError('File inventory mismatch: ' + row['mod'])
        class_count = 0
        for name, path in actual.items():
            if path.is_symlink() or path.suffix.lower() not in ALLOWED:
                raise ValueError('Unexpected file type: ' + name)
            data = path.read_bytes()
            expected = manifest['files'][name]
            if len(data) != expected['bytes'] or hashlib.sha256(data).hexdigest() != expected['sha256']:
                raise ValueError('Changed file: ' + str(path.relative_to(root)))
            if path.suffix.lower() == '.uc':
                if not name.startswith('Src/' + row['mod'] + '/Classes/'):
                    raise ValueError('Unexpected source package: ' + name)
                class_count += 1
        if class_count != manifest['classes'] or class_count != row['classes']:
            raise ValueError('Class inventory mismatch: ' + row['mod'])
        classes += class_count
        count += len(actual) + 1
    if not available:
        raise ValueError('No source folders found')
    return dict(mods=len(available), classes=classes, files=count)

if __name__ == '__main__':
    print(json.dumps(verify(), indent=2))
