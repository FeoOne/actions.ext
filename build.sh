#!/usr/bin/env bash

set -ueo pipefail

PROJECT_ROOT=$(cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd)
printf "project dir: '%s'\n" "$PROJECT_ROOT"
cd "$PROJECT_ROOT"

if [ ! -d ./ambuild ]; then
  git clone https://github.com/alliedmodders/ambuild.git
fi

test -d ./deps || mkdir ./deps

if [ ! -d ./deps/metamod-source ]; then
  git clone --single-branch --depth 1 --recurse-submodules --branch 1.12.0.1230 https://github.com/alliedmodders/metamod-source.git ./deps/metamod-source
fi
if [ ! -d ./deps/sourcemod ]; then
  git clone --single-branch --depth 1 --recurse-submodules --branch 1.12.0.7260 https://github.com/alliedmodders/sourcemod.git ./deps/sourcemod
fi
if [ ! -d ./deps/hl2sdk-l4d2 ]; then
  git clone --single-branch --depth 1 --recurse-submodules --branch l4d2 https://github.com/alliedmodders/hl2sdk.git ./deps/hl2sdk-l4d2
fi

if [ -z "$(docker images -q actions-builder:rocky9 2> /dev/null)" ]; then
  docker build --platform linux/amd64 -f Dockerfile.build -t actions-builder:rocky9 .
fi

if [ -d ./objdir ]; then
  rm -Rf ./objdir
fi

exec docker run --rm \
  --platform linux/amd64 \
  --user "$(id -u):$(id -g)" \
  --env HOME=/tmp \
  --mount "type=bind,source=$PROJECT_ROOT,target=/work" \
  actions-builder:rocky9 \
  bash -euc '
    python3 -m venv /work/.venv
    source /work/.venv/bin/activate
    pip install ./ambuild
    export CC=gcc CXX=g++
    export CXXFLAGS="${CXXFLAGS:+$CXXFLAGS} -D__cdecl= -Wno-error=unused-result -Wno-error=sign-compare -Wno-error=stringop-truncation"
    python configure.py \
      --mms-path=/work/deps/metamod-source \
      --sm-path=/work/deps/sourcemod \
      --hl2sdk-root=/work/deps \
      --sdks=l4d2 \
      --targets=x86 \
      --enable-optimize
    ambuild /work/objdir
  '
