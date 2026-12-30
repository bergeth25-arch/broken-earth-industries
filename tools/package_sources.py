"""Create verified source-only ZIPs. No game, SDK, installs or uploads."""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import argparse
import hashlib
import json
from verify_sources import ROOT, verify

def package(output):
    verify()
    output = Path(output).resolve()
    if output == ROOT or ROOT.is_relative_to(output) or output.is_relative_to(ROOT):
        raise ValueError('Choose a separate output directory outside the source tree')
    output.mkdir(parents=True, exist_ok=False)
    catalog = json.loads((ROOT/'mods/catalog.json').read_text(encoding='utf-8'))
    common = ['SOURCE-NOTICE.md', 'BUILDING.md', 'mods/README.md', 'mods/catalog.json', 'tools/verify_sources.py', 'tools/package_sources.py']
    common = [ROOT/name for name in common]
    def archive(name, folders):
        files = common + [p for folder in folders for p in sorted(folder.rglob('*')) if p.is_file()]
        payload = {path.relative_to(ROOT).as_posix():path.read_bytes() for path in files}
        selected = {p.name for p in folders}
        scoped = dict(catalog, mods=[r for r in catalog['mods'] if r['mod'] in selected])
        payload['mods/catalog.json'] = (json.dumps(scoped,indent=2,ensure_ascii=False)+'\n').encode('utf-8')
        if len(selected) == 1:
            catalog_text = payload['mods/README.md'].decode('utf-8')
            for row in catalog['mods']:
                if row['mod'] not in selected:
                    catalog_text = catalog_text.replace(']('+row['mod']+'/)', '](https://github.com/bergeth25-arch/broken-earth-industries/tree/main/mods/'+row['mod']+')')
            payload['mods/README.md'] = catalog_text.encode('utf-8')
        destination = output/name
        with ZipFile(destination, 'x', compression=ZIP_DEFLATED, compresslevel=9) as z:
            for name, data in payload.items():
                relative = 'broken-earth-industries-source/' + name
                info = ZipInfo(relative, (2026,12,30,0,0,0))
                info.compress_type = ZIP_DEFLATED
                info.external_attr = 0o100644 << 16
                z.writestr(info, data)
        with ZipFile(destination) as z:
            if z.testzip():
                raise ValueError('ZIP integrity error')
            for name,data in payload.items():
                relative = 'broken-earth-industries-source/' + name
                if z.read(relative) != data:
                    raise ValueError('ZIP readback differs: ' + relative)
        return destination
    folders=[]
    for row in catalog['mods']:
        folder=ROOT/'mods'/row['mod']
        if folder.is_dir():
            folders.append(folder)
            archive(row['download'], [folder])
    archive('broken-earth-industries-all-sources.zip', folders)
    sums = {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(output.glob('*.zip'))}
    (output/'SHA256SUMS.txt').write_text(''.join(digest+'  '+name+'\n' for name,digest in sums.items()),encoding='utf-8')
    return dict(archives=len(sums),bytes=sum(p.stat().st_size for p in output.iterdir()),sha256=sums)

if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',required=True)
    args=parser.parse_args()
    print(json.dumps(package(args.out),indent=2))
