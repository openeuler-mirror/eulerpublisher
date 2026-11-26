#!/bin/bash
set -euo pipefail

echo -e "\n[STAGE] Prepare environment"
sudo apt-get -o DPkg::Lock::Timeout=300 update
sudo apt-get -o DPkg::Lock::Timeout=300 install -y \
    tar xz-utils qemu shunit2 python3-venv

VENV="$PWD/.venv-ep"
rm -rf "$VENV"
python3 -m venv "$VENV"
PY="$VENV/bin/python"
"$PY" -m pip install --upgrade pip

echo -e "\n[STAGE] Install eulerpublisher"
rm -rf eulerpublisher
git clone https://gitcode.com/openeuler/eulerpublisher.git
cd eulerpublisher

"$PY" -m pip install -r ./requirements.txt
"$PY" -m pip install .
"$PY" -c 'import click, requests, bs4, eulerpublisher' \
    || { echo "ERROR: venv 内依赖 import 失败" >&2; exit 1; }

export PATH="$VENV/bin:$PATH"
command -v eulerpublisher > /dev/null \
    || { echo "ERROR: venv 内找不到 eulerpublisher CLI" >&2; exit 1; }
eulerpublisher container base --help > /dev/null \
    || { echo "ERROR: venv 内 eulerpublisher CLI 无法加载" >&2; exit 1; }

if ! sudo docker info > /dev/null 2>&1; then
    echo "WARNING: docker 当前不可用，后续由 eulerpublisher 尝试启动" >&2
fi

VERSIONS=(
    "20.03-LTS-SP4"
    "22.03-LTS"
    "22.03-LTS-SP3"
    "22.03-LTS-SP4"
    "24.03-LTS"
    "24.03-LTS-SP1"
    "24.03-LTS-SP2"
    "24.03-LTS-SP3"
    "24.03-LTS-SP4"
    "24.03-LTS-SP5"
)

echo -e "\n[STAGE] Publish images"
sudo -E env "PATH=$VENV/bin:$PATH" \
    "$PY" update/container/base/update.py "${VERSIONS[@]}"

echo -e "\n[STAGE] Clear cache"
rm -rf /tmp/eulerpublisher/
exit 0
