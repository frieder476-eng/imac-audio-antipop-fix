#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
fail() { echo "$*" >&2; exit 1; }
[[ $EUID == 0 ]] || fail 'Run with sudo bash install.sh'
[[ $(cat /sys/class/dmi/id/product_name) == iMac12,1 ]] || fail 'Unsupported model'
grep -qx 'CONFIG_SND_HDA_PATCH_LOADER=y' /boot/config-"$(uname -r)" || fail 'Kernel patch loader unavailable'
for cmd in update-initramfs lsinitramfs modprobe; do
  command -v "$cmd" >/dev/null || fail "Missing command: $cmd"
done
found=0
for c in /sys/class/sound/hwC*D0; do
  [[ -f $c/vendor_id && -f $c/subsystem_id ]] || continue
  if [[ $(cat "$c/vendor_id") == 0x10134206 && $(cat "$c/subsystem_id") == 0x106b0900 ]]; then found=1; fi
done
[[ $found == 1 ]] || fail 'Matching CS4206 codec not found'
[[ $(find /sys/bus/pci/drivers/snd_hda_intel/ -maxdepth 1 -type l -name '????:??:??.?' | wc -l) == 2 ]] || fail 'Expected exactly two HDA controllers'
for pair in 'imac12-1-audio.fw:/lib/firmware/imac12-1-audio.fw' 'imac12-1-audio.conf:/etc/modprobe.d/imac12-1-audio.conf' 'initramfs-hook:/etc/initramfs-tools/hooks/imac12-1-audio'; do
  src=${pair%%:*}; dst=${pair#*:}
  [[ -f $src ]] || fail "Missing source: $src"
  if [[ -e $dst ]] && ! cmp -s "$src" "$dst"; then fail "Existing different file: $dst"; fi
done
config=$(modprobe -c)
if grep -E '^options snd_hda_intel .*\bpatch=' <<< "$config" | grep -Fvx "$(sed 's/snd-hda-intel/snd_hda_intel/' imac12-1-audio.conf)" >/dev/null; then fail 'Existing HDA patch option; merge manually'; fi
install -m 644 imac12-1-audio.fw /lib/firmware/imac12-1-audio.fw
install -m 644 imac12-1-audio.conf /etc/modprobe.d/imac12-1-audio.conf
install -m 755 initramfs-hook /etc/initramfs-tools/hooks/imac12-1-audio
update-initramfs -u -k all
contents=$(lsinitramfs /boot/initrd.img-"$(uname -r)")
grep -q 'firmware/imac12-1-audio.fw$' <<< "$contents" || fail 'Firmware missing from initramfs; do not reboot; investigate or uninstall'
grep -q 'etc/modprobe.d/imac12-1-audio.conf$' <<< "$contents" || fail 'Configuration missing from initramfs'
echo 'Installed. Save your work and reboot manually.'
