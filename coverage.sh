#!/bin/bash

# based on https://crystal-lang.org/reference/1.20/guides/testing/code_coverage.html

rm -rf ./coverage/

echo 'require "./spec/**"' > './all_specs.cr'
mkdir -p ./bin
crystal build './all_specs.cr' -o './bin/all_specs'
kcov --clean --include-path="./src" ./coverage ./bin/all_specs --order=random
crystal tool unreachable --format=codecov ./all_specs.cr > ./coverage/unreachable.codecov.json
crystal tool macro_code_coverage ./all_specs.cr > ./coverage/macro_coverage.root.codecov.json

# cleanup
rm './all_specs.cr'