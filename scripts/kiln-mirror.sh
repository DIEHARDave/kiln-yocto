#!/bin/bash
# A Kiln commit into the build machine's mirror, as a git bundle of the
# local tree (no credentials in builds):
#   kiln-mirror.sh TREE REF COMMIT
set -euo pipefail
TREE=$1 REF=$2 COMMIT=$3
MIRROR=/mnt/scratch/kiln-yocto/kiln-mirror/kiln-os.git
ssh -n unraid "git --git-dir=$MIRROR cat-file -e $COMMIT^{commit}" 2>/dev/null && exit 0
git -C "$TREE" merge-base --is-ancestor "$COMMIT" "$REF" ||
	{ echo "kiln-mirror: $COMMIT is not on $REF of $TREE" >&2; exit 1; }
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
# shellcheck disable=SC2046
git -C "$TREE" bundle create "$d/kiln.bundle" "$REF" \
	$(git -C "$TREE" tag --merged "$REF" | sed 's#^#refs/tags/#') 2>/dev/null
scp -q "$d/kiln.bundle" unraid:/mnt/scratch/kiln-yocto/kiln.bundle
ssh -n unraid "set -e; [ -d $MIRROR ] || git init -q --bare $MIRROR
	git --git-dir=$MIRROR fetch -q /mnt/scratch/kiln-yocto/kiln.bundle '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*'
	rm /mnt/scratch/kiln-yocto/kiln.bundle; chown -R 1000:100 $MIRROR
	git --git-dir=$MIRROR cat-file -e $COMMIT^{commit}"
