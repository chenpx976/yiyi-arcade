#!/usr/bin/env python3
import hashlib
import json
from pathlib import Path
from split_web_packs import GAMES, read_pack, write_pack, partition

root = Path('builds/web')
manifest = json.loads((root/'packs.json').read_text())
assert [p['id'] for p in manifest['packs']] == ['common'] + GAMES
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
print('PASS: 20 deterministic packs, valid hashes/format, disjoint resources, imports/remaps preserved, one-game change isolated')
