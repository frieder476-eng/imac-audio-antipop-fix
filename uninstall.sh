#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
[[ $EUID == 0 ]] || { echo 'Run with sudo bash uninstall.sh'; exit 1; }
command -v update-initramfs >/dev/null
for pair in 'imac12-1-audio.fw:/lib/firmware/imac12-1-audio.fw' 'imac12-1-audio.conf:/etc/modprobe.d/imac12-1-audio.conf' 'initramfs-hook:/etc/initramfs-tools/hooks/imac12-1-audio'; do
  src=${pair%%:*}; dst=${pair#*:}
  if [[ -e $dst ]] && ! cmp -s "$src" "$dst"; then echo "Modified file: $dst; remove manually if appropriate" >&2; exit 1; fi
done
rm -f /lib/firmware/imac12-1-audio.fw /etc/modprobe.d/imac12-1-audio.conf /etc/initramfs-tools/hooks/imac12-1-audio
update-initramfs -u -k all
echo 'Removed. Reboot manually.'
