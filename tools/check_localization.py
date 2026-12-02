#!/usr/bin/env python3
"""Check source coverage and printf contracts in the native gettext catalog."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LITERAL = re.compile(r'"(?:\\.|[^"\\])*"|\#.*')
CJK = re.compile(r'[\u3400-\u9fff]')
PRINTF = re.compile(r'%(?:[-+0 #]*\d*(?:\.\d+)?)[sdifxXoc]')


def catalog():
    messages = {}
    source = None
    for line in (ROOT / 'localization/en.po').read_text().splitlines():
        if line.startswith('msgid '):
            source = json.loads(line[6:])
        elif line.startswith('msgstr ') and source:
            messages[source] = json.loads(line[7:])
    return messages


def inventory():
    found = {}
    for path in sorted((ROOT / 'scripts').rglob('*.gd')):
        for number, line in enumerate(path.read_text().splitlines(), 1):
            for token in LITERAL.finditer(line):
                if token[0].startswith('#'):
                    continue
                value = json.loads(token[0])
                if CJK.search(value):
                    found.setdefault(value, []).append(f'{path.relative_to(ROOT)}:{number}')
    return found


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--inventory', type=Path)
    args = parser.parse_args()
    found = inventory()
    if args.inventory:
        args.inventory.write_text(json.dumps(found, ensure_ascii=False, indent=2) + '\n')
    messages = catalog()
    errors = []
    for source, paths in found.items():
        if source == '中文':  # Endonym deliberately remains readable in either locale.
            continue
        if source not in messages:
            errors.append(f'Missing translation: {source!r} at {paths[0]}')
    for source, english in messages.items():
        if not english or CJK.search(english):
            errors.append(f'Untranslated catalog value: {source!r}: {english!r}')
        if PRINTF.findall(source) != PRINTF.findall(english):
            errors.append(f'Printf contract changed: {source!r}: {english!r}')
    print('\n'.join(errors))
    print(f'{len(found)} source messages; {len(messages)} translations; {len(errors)} errors')
    raise SystemExit(bool(errors))


if __name__ == '__main__':
    main()
