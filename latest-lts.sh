#!/bin/sh
# Print the newest Node.js LTS version (e.g. v26.13.1) from nodejs.org.
set -eu
curl -fsSL https://nodejs.org/dist/index.json | python3 -I -c '
import json, sys
print(next(r["version"] for r in json.load(sys.stdin) if r["lts"]))
'
