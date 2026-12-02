#!/usr/bin/env python3
"""Deterministically partition an exported Godot 4.7 PCK, preserving imported bytes.
Format: Godot core/io/file_access_pack.cpp (V4, unencrypted normal bundles).
"""
import hashlib
import json
from pathlib import Path
import re
import struct

GAMES = ['memory', 'watermelon', 'uno', 'gomoku', 'ludo', '2048', 'reversi', 'tap_match', 'snake', 'jigsaw', 'dice', 'tetris', 'bubble', 'mole', 'breakout', 'sokoban', 'link', 'spot', 'mines']

def read_pack(data):
    magic, version, major, minor, patch, flags, base, directory = struct.unpack_from('<6I2Q', data)
    assert (magic, version, major, minor, flags) == (0x43504447, 4, 4, 7, 2), 'Unsupported PCK format; review exporter before upgrading'
    count, = struct.unpack_from('<I', data, directory)
    pos = directory + 4
    entries = {}
    for _ in range(count):
        length, = struct.unpack_from('<I', data, pos); pos += 4
        path = data[pos:pos+length].rstrip(b'\0').decode(); pos += length
        offset, size, md5, entry_flags = struct.unpack_from('<QQ16sI', data, pos); pos += 36
        assert entry_flags == 0 and path not in entries
        content = data[base+offset:base+offset+size]
        assert len(content) == size and hashlib.md5(content).digest() == md5, path
        entries[path] = content
    return entries

def write_pack(entries):
    data = bytearray(112)
    directory = bytearray(struct.pack('<I', len(entries)))
    for path, content in sorted(entries.items()):
        data.extend(b'\0' * (-len(data) % 16))
        offset = len(data) - 112
        data.extend(content)
        name = path.encode(); name += b'\0' * (-len(name) % 4)
        directory.extend(struct.pack('<I', len(name)) + name)
        directory.extend(struct.pack('<QQ16sI', offset, len(content), hashlib.md5(content).digest(), 0))
    data.extend(b'\0' * (-len(data) % 16))
    struct.pack_into('<6I2Q', data, 0, 0x43504447, 4, 4, 7, 2, 2, 112, len(data))
    data.extend(directory)
    return bytes(data)

def owner(path):
    # Shared character atlases serve both Memory and Tap Match. Shared chess UI
    # serves Gomoku/Reversi. These belong to common, never duplicated per game.
    stem = Path(path).name.split('.')[0]
    if path.startswith('assets/'):
        for game in GAMES:
            if path.startswith(('assets/'+game+'/', 'assets/redesign/'+game+'/')) and game != 'memory':
                return game
        if path.startswith('assets/shaders/dice_'): return 'dice'
        # Home covers are small shared navigation assets; available at startup.
        return 'common'
    if path.startswith('scripts/'):
        aliases = {'fruit_': 'watermelon', 'merge2048_': '2048', 'shake_detector': 'dice'}
        for prefix, game in aliases.items():
            if stem.startswith(prefix): return game
        for game in GAMES:
            if stem.startswith((game+'_', 'classic_'+game+'_')): return game
    return 'common'

# Large resources get a stable pack identity derived from their source path,
# never from content or ordinal position: changing/adding one cannot reshuffle others.
LARGE_RESOURCE_BYTES = 512 * 1024
MAX_RESOURCE_PACK_BYTES = 5 * 1024 * 1024


def resource_pack(original, size):
    if size >= LARGE_RESOURCE_BYTES or original.startswith('assets/fonts/'):
        label = re.sub(r'[^a-z0-9-]+', '-', Path(original).stem.lower()).strip('-')[:40]
        suffix = hashlib.sha256(original.encode()).hexdigest()[:12]
        return f'asset-{label}-{suffix}'
    group = owner(original)
    # Fixed buckets keep small shared art bounded without size-based reshuffling.
    bucket = '-' + str(int(hashlib.sha256(original.encode()).hexdigest()[:8], 16) % 4) if group == 'common' else ''
    return 'assets-' + group + bucket


def partition(entries):
    origins = {}
    for path, content in entries.items():
        if path.endswith(('.import', '.remap')):
            original = path.rsplit('.', 1)[0]
            for target in re.findall(r'res://([^"\n]+)', content.decode()):
                if target in entries:
                    assert target not in origins or origins[target] == original
                    origins[target] = original
    # An import descriptor and all of its generated files are indivisible.
    sizes = {}
    for path, content in entries.items():
        original = origins.get(path, path.rsplit('.', 1)[0] if path.endswith(('.import', '.remap')) else path)
        sizes[original] = sizes.get(original, 0) + len(content)
    groups = {name: {} for name in ['common'] + GAMES}
    for path, content in entries.items():
        assert not path.startswith(('.godot/imported/', '.godot/exported/')) or path in origins, 'Missing import/remap: ' + path
        original = origins.get(path, path.rsplit('.', 1)[0] if path.endswith(('.import', '.remap')) else path)
        name = resource_pack(original, sizes[original]) if original.startswith('assets/') else owner(original)
        groups.setdefault(name, {})[path] = content
    assert all(groups.values()), 'Every game must have its own nonempty pack'
    assert sum(map(len, groups.values())) == len(entries)
    return {name: groups[name] for name in ['common'] + GAMES + sorted(set(groups) - {'common', *GAMES})}

def loading_groups(groups):
    code = [name for name, files in groups.items() if not any(path.startswith('assets/') for path in files)]
    resource_groups = {}
    for name, files in groups.items():
        for path in files:
            resource_groups[path.removesuffix('.import')] = name
    sources = {str(path): path.read_text() for path in Path('scripts').rglob('*.gd')}
    classes = {}
    for path, source in sources.items():
        match = re.search(r'^class_name (\w+)', source, re.MULTILINE)
        if match: classes[match[1]] = path
    def resources(roots, eager_only=False):
        seen, found, todo = set(), set(), list(roots)
        while todo:
            path = todo.pop()
            if path in seen or path not in sources: continue
            seen.add(path)
            source = sources[path]
            asset_pattern = r'preload\("res://(assets/[^"\n]+)' if eager_only else r'res://(assets/[^"\n]+)'
            for asset in re.findall(asset_pattern, source):
                if asset in resource_groups: found.add(resource_groups[asset])
            todo += re.findall(r'(?:preload\(|extends\s+)"res://([^"\n]+)', source)
            identifiers = re.sub(r'"[^"\n]*"|#[^\n]*', '', source)
            todo += [classes[token] for token in set(re.findall(r'\b[A-Z]\w*\b', identifiers)) if token in classes]
        return found
    common = {name for name, files in groups.items() if any(path.startswith('assets/') and owner(path.removesuffix('.import')) == 'common' for path in files)}
    boot = set(code) | common | resources(['scripts/core/main.gd', 'scripts/core/web_packs.gd', 'scripts/games/memory_game.gd'], eager_only=True)
    games = {}
    for game in GAMES:
        owned = {name for name, files in groups.items() if any(path.startswith('assets/') and owner(path.removesuffix('.import')) == game for path in files)}
        roots = [path for path in sources if owner(path) == game]
        if game in ['gomoku', 'reversi']: roots += ['scripts/games/chess_game.gd']
        games[game] = [name for name in groups if name in boot | owned | resources(roots)]
    return [name for name in groups if name in boot], games

def main():
    catalog = Path('scripts/core/main.gd').read_text().split('var store', 1)[0]
    assert re.findall(r'^\s*"([^"]+)":', catalog, re.MULTILINE) == GAMES, 'Update pack catalog when adding a game'
    root = Path('builds/web')
    entries = read_pack((root/'index.pck').read_bytes())
    groups = partition(entries)
    packs = []
    for name, group in groups.items():
        path = 'index.pck' if name == 'common' else f'game-{name}.pck' if name in GAMES else f'{name}.pck'
        content = write_pack(group)
        assert read_pack(content) == group
        # Fonts may exceed the budget as a single resource; do not silently grow
        # other packs or redistribute their contents when they become oversized.
        is_font = any(path.endswith('.fontdata') for path in group)
        assert is_font or len(content) <= MAX_RESOURCE_PACK_BYTES, f'{name} exceeds 5 MiB; split or optimize its resources'

        (root/path).write_bytes(content)
        packs.append({'id': name, 'path': path, 'size': len(content), 'sha256': hashlib.sha256(content).hexdigest()})
    boot, games = loading_groups(groups)
    manifest = {'schema': 2, 'engine': '4.7.2', 'packs': packs, 'boot': boot, 'games': games}
    (root/'packs.json').write_text(json.dumps(manifest, ensure_ascii=False, separators=(',', ':'))+'\n')
    html = (root/'index.html').read_text()
    html = html.replace('__YIYI_PACKS__', json.dumps([pack for pack in packs[1:] if pack['id'] in boot], separators=(',', ':')))
    html = html.replace('__YIYI_MANIFEST__', json.dumps(manifest, separators=(',', ':')))
    html = html.replace('__YIYI_MANIFEST_SIZE__', str((root/'packs.json').stat().st_size))
    html = re.sub(r'("index.pck"\s*:\s*)\d+', lambda m: m[1]+str(packs[0]['size']), html)
    (root/'index.html').write_text(html)
    print('Split packs: ' + ', '.join(f"{p['id']}={p['size']}" for p in packs))

if __name__ == '__main__': main()
