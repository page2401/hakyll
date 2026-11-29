#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

if [ ! -x .bin/site ] || [ site.hs -nt .bin/site ]; then
  mkdir -p .bin/obj
  ghc -O2 -threaded -rtsopts -with-rtsopts=-N -outputdir .bin/obj site.hs -o .bin/site
fi

./.bin/site rebuild
touch _site/.nojekyll
