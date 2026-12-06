#!/bin/bash
# check-gpt.sh NAME : verify vm/NAME.qcow2 still has a GPT (signature "EFI PART" at LBA1) and no ext4 superblock at disk start
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; D=$H/vm/$1.qcow2; T=$(mktemp)
PATH=$PATH:/usr/sbin qemu-img dd -f qcow2 -O raw bs=512 count=4 if=$D of=$T >/dev/null 2>&1
sig=$(dd if=$T bs=1 skip=512 count=8 2>/dev/null); mag=$(dd if=$T bs=1 skip=1080 count=2 2>/dev/null | od -An -tx1 | tr -d ' ')
if [ "$sig" = "EFI PART" ] && [ "$mag" != "53ef" ]; then echo "GPT-CHECK $1: OK (GPT intact) $(date +%T)"; else echo "GPT-CHECK $1: FAIL sig='$sig' ext4magic=$mag $(date +%T)"; fi
rm -f $T
