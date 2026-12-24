#!/bin/bash
# A checked stage into the publishing builder's staged folder; runs on the
# build machine. Never replaces a stage there:
#   stage-copy.sh VERSION
set -euo pipefail
S=/mnt/scratch/kiln-yocto/staged/$1
D=/mnt/cache/appdata/kiln-builder/staged/$1
[ ! -e "$D" ] || { echo "stage-copy: $D exists already: not replaced"; exit 1; }
[ -f "$S/manifest.txt" ] || { echo "stage-copy: no $S/manifest.txt"; exit 1; }
need=$(du -sb "$S" | cut -f1) free=$(df -B1 --output=avail /mnt/cache | tail -1)
[ "$need" -lt $((free - 10 * 1024 * 1024 * 1024)) ] || { echo "stage-copy: would leave less than 10 GB free: not copied"; exit 1; }
cp -r --no-preserve=ownership "$S" "$D.new"
chown -R root:root "$D.new"
find "$D.new" -type d -exec chmod 755 {} +
find "$D.new" -type f -exec chmod 644 {} +
mv "$D.new" "$D"
cd "$D"
sha256sum -c --quiet SHA256SUMS
(cd sources && sha256sum -c --quiet SHA256SUMS)
cmp manifest.txt "$S/manifest.txt"
cmp RELEASE_NOTES.md "$S/RELEASE_NOTES.md"
echo "stage-copy: $D, $(du -sh "$D" | cut -f1), checksums OK"
