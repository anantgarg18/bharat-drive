#!/usr/bin/env python3
"""Run offline Godot checks with isolated saves and strict diagnostic detection."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import tempfile

ERROR = re.compile(r'SCRIPT ERROR|Parse Error|Failed to load script|SHADER ERROR|Shader compilation failed|^ERROR:', re.M)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default='godot')
    parser.add_argument('--logs', type=Path, default=Path('validation-logs'))
    parser.add_argument('--timeout', type=int, default=300)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    args.logs.mkdir(parents=True, exist_ok=True)
    checks = [('import', ['--editor', '--import'])]
    checks += [(p.stem, ['--script', 'res://scripts/' + p.name]) for p in sorted((root / 'scripts').glob('test_*.gd'))]
    checks += [('smoke', ['--quit-after', '120'])]
    failures = []
    for name, flags in checks:
        with tempfile.TemporaryDirectory(prefix='bharat-test-') as state:
            env = dict(os.environ, XDG_DATA_HOME=state, XDG_CONFIG_HOME=state, XDG_CACHE_HOME=state)
            try:
                result = subprocess.run([args.godot, '--headless', '--path', str(root), *flags], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=args.timeout)
                output = result.stdout.decode('utf-8', errors='replace')
                passed = result.returncode == 0 and not ERROR.search(output)
            except subprocess.TimeoutExpired as exc:
                output = (exc.stdout or b'').decode('utf-8', errors='replace') + '\nTIMEOUT\n'
                passed = False
            (args.logs / (name + '.log')).write_text(output)
            print(('PASS' if passed else 'FAIL') + ': ' + name, flush=True)
            if not passed:
                failures.append(name)
    return bool(failures)

if __name__ == '__main__':
    raise SystemExit(main())
