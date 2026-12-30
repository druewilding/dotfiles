#!/bin/bash
# Kept so ./install.sh still works. The real thing is bin/dot.
exec "$(cd "$(dirname "$0")" && pwd)/bin/dot" install
