"""Prints the conda specs of a pixi.toml ([dependencies] and win-64 target)."""
import sys
import tomllib

with open(sys.argv[1], 'rb') as f:
    data = tomllib.load(f)
deps = dict(data.get('dependencies', {}))
deps.update(data.get('target', {}).get('win-64', {}).get('dependencies', {}))
for name, spec in deps.items():
    version = spec if isinstance(spec, str) else spec.get('version', '*')
    if version == '*':
        print(name)
    elif version[0] in '<>=!~':
        print(f'{name}{version}')
    else:
        print(f'{name}=={version}')
