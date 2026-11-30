#!/usr/bin/env python3
"""Export unsigned reviewable Xcode project; IOS_TEAM_ID enables real team export."""
import os
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parent.parent
preset = root / 'export_presets.cfg'
original = preset.read_text()
team = os.environ.get('IOS_TEAM_ID', '')
if team and (len(team) != 10 or not team.isalnum()):
    raise SystemExit('IOS_TEAM_ID must be a 10-character Apple Team ID')
# Godot requires a nonempty team even for project-only exports. This placeholder
# is removed from the resulting project; it is never used to sign or upload.
placeholder = 'UNSIGNED00'
output = root / 'builds/ios'
output.mkdir(parents=True, exist_ok=True)
try:
    preset.write_text(original.replace('application/app_store_team_id=""', f'application/app_store_team_id="{team or placeholder}"'))
    subprocess.run([os.environ.get('GODOT_BIN', '/Applications/Godot.app/Contents/MacOS/Godot'), '--headless', '--path', str(root), '--export-debug', 'iOS', str(output / 'YiyiArcade.xcodeproj')], check=True)
finally:
    preset.write_text(original)
    if not team:
        for p in output.rglob('*'):
            if p.is_file() and p.suffix in ('.pbxproj', '.plist'):
                text = p.read_text()
                if placeholder in text:
                    p.write_text(text.replace(placeholder, '').replace('DEVELOPMENT_TEAM = ;', 'DEVELOPMENT_TEAM = "";').replace('DevelopmentTeam = ;', 'DevelopmentTeam = "";'))
print('Xcode project:', output / 'YiyiArcade.xcodeproj')
print('Signing team:', team or 'not configured — select your team in Xcode before installing')
