#!/usr/bin/env python3
import hashlib
import json
from pathlib import Path
from split_web_packs import GAMES, read_pack, write_pack, partition, MAX_RESOURCE_PACK_BYTES

root = Path('builds/web')
manifest = json.loads((root/'packs.json').read_text())
assert [p['id'] for p in manifest['packs'][:20]] == ['common'] + GAMES
assert len(manifest['packs']) > 20
merged = {}
original = {}
for pack in manifest['packs']:
    data = (root/pack['path']).read_bytes()
    assert len(data) == pack['size']
    assert hashlib.sha256(data).hexdigest() == pack['sha256']
    files = read_pack(data)
    assert files and not (set(files) & set(merged)), 'No duplicate resources across packs'
    merged.update(files)
    assert write_pack(dict(reversed(list(files.items())))) == data, 'Stable ordering and padding'
    assert any(p.endswith('.fontdata') for p in files) or len(data) <= MAX_RESOURCE_PACK_BYTES
    original[pack['id']] = data
assert 'project.binary' in read_pack(original['common'])
assert 'scripts/core/web_packs.gd.remap' in read_pack(original['common'])
assert all('project.binary' not in read_pack(original[g]) for g in GAMES)
# Every resource, including exporter-generated imports and remaps, has exactly one owner.
groups = partition(merged)
assert all(write_pack(files) == original[name] for name,files in groups.items())
changed = dict(merged)
key = next(p for p in groups['bubble'] if p.endswith('bubble_arcade_game.gdc'))
changed[key] += b'change-probe'
changed_groups = partition(changed)
assert [name for name,files in changed_groups.items() if write_pack(files) != original[name]] == ['bubble'], 'Changing one game changes only its pack'
assert all('res://' not in p for p in merged)
# Code edits in formerly large game/common packs must never pull in textures/fonts.
for name in ['common', 'spot', 'ludo', 'uno', 'jigsaw']:
    assert not any(p.startswith('assets/') or p.endswith(('.ctex', '.fontdata')) for p in groups[name])
    changed = dict(merged)
    key = next(p for p in groups[name] if p.endswith('.gdc'))
    changed[key] += b'code-change-probe'
    assert [n for n, files in partition(changed).items() if write_pack(files) != original[n]] == [name]
# Changing a large texture changes only its pack; adding one leaves every existing
# pack byte-identical. Import metadata follows the texture into the same pack.
name = next(n for n, files in groups.items() if any('tea_house_base' in p and p.endswith('.ctex') for p in files))
key = next(p for p in groups[name] if p.endswith('.ctex'))
changed = dict(merged)
changed[key] += b'image-change-probe'
assert [n for n, files in partition(changed).items() if write_pack(files) != original[n]] == [name]
changed = dict(merged)
changed['assets/redesign/spot/new-picture.png'] = b'x' * (600 * 1024)
added = partition(changed)
assert all(write_pack(added[n]) == data for n, data in original.items())
assert len(added) == len(groups) + 1
print(f'PASS: {len(groups)} deterministic packs, size budgets, hashes, disjoint resources, code/image change isolation, stable pack identities on resource addition')

assert manifest['schema'] == 2
assert manifest['games']['memory'] == manifest['boot']
assert set(manifest['boot']) < set(original), 'Optional resources must not gate startup'
for dependencies in manifest['games'].values():
    assert set(manifest['boot']) <= set(dependencies) <= set(original)
for name, files in groups.items():
    for path, content in files.items():
        if path.endswith(('.import', '.remap')):
            import re
            for target in re.findall(r'res://([^"\n]+)', content.decode()):
                if target in merged:
                    assert target in files, f'{path} and generated {target} must mount together'
print('PASS: boot/game dependency closure and indivisible import descriptors')
