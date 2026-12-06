#!/bin/bash
# Show which fragment options are missing/different in a given .config (e.g. the shipped kernel.config)
CFG=${1:?kernel .config}; FRAG=$(dirname $0)/pc_x86_64.fragment.config
grep -E '^CONFIG_' $FRAG | while IFS='=' read -r k v; do
  cur=$(grep -E "^$k=" $CFG | cut -d= -f2); [ -z "$cur" ] && cur=n
  [ "$cur" = "$v" ] || printf "%-36s want=%-3s have=%s\n" "$k" "$v" "$cur"
done
