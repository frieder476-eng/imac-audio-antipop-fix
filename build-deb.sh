#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
root=$(mktemp -d)
chmod 755 "$root"
trap 'rm -rf "$root"' EXIT
pkg=imac-audio-antipop-fix
version='1.0~rc1'
mkdir -p "$root/DEBIAN" "$root/usr/share/$pkg" "$root/usr/share/doc/$pkg"
install -m 644 imac12-1-audio.fw imac12-1-audio.conf initramfs-hook "$root/usr/share/$pkg/"
cat > "$root/DEBIAN/control" <<'CONTROL'
Package: imac-audio-antipop-fix
Version: 1.0~rc1
Architecture: all
Maintainer: iMac Audio Anti-Pop Fix project
Depends: bash, initramfs-tools, kmod
Section: sound
Priority: optional
Description: ALSA codec anti-pop configuration for Apple iMac12,1
 Disables two HDA codec power-management hints on the matching CS4206.
 Release candidate, manually validated on one Linux Mint system.
CONTROL
cat > "$root/DEBIAN/preinst" <<'PREINST'
#!/bin/bash
set -euo pipefail
fail() { echo "$*" >&2; exit 1; }
case "$1" in install|upgrade) ;; *) exit 0;; esac
[[ $(cat /sys/class/dmi/id/product_name) == iMac12,1 ]] || fail 'Unsupported model (requires iMac12,1)'
grep -qx 'CONFIG_SND_HDA_PATCH_LOADER=y' /boot/config-"$(uname -r)" || fail 'Kernel patch loader unavailable'
found=0
for c in /sys/class/sound/hwC*D0; do
  [[ -f $c/vendor_id && -f $c/subsystem_id ]] || continue
  if [[ $(cat "$c/vendor_id") == 0x10134206 && $(cat "$c/subsystem_id") == 0x106b0900 ]]; then found=1; fi
done
[[ $found == 1 ]] || fail 'Matching CS4206 codec not found'
[[ $(find /sys/bus/pci/drivers/snd_hda_intel/ -maxdepth 1 -type l -name '????:??:??.?' | wc -l) == 2 ]] || fail 'Expected two HDA controllers'
state=/var/lib/imac-audio-antipop-fix/manifest
for p in /lib/firmware/imac12-1-audio.fw /etc/modprobe.d/imac12-1-audio.conf /etc/initramfs-tools/hooks/imac12-1-audio; do
  if [[ -e $p || -L $p ]]; then
    [[ -f $state && ! -L $p ]] && grep -Fxq "$(sha256sum "$p")" "$state" || fail "Existing unmanaged or modified file: $p; remove manual installation first"
  fi
done
config=$(modprobe -c)
if grep -E '^options snd_hda_intel .*\bpatch=' <<< "$config" | grep -Fvx 'options snd_hda_intel patch=imac12-1-audio.fw,imac12-1-audio.fw' >/dev/null; then fail 'Conflicting HDA patch option'; fi
PREINST
cat > "$root/DEBIAN/postinst" <<'POSTINST'
#!/bin/bash
set -euo pipefail
[[ $1 == configure ]] || exit 0
src=/usr/share/imac-audio-antipop-fix
state=/var/lib/imac-audio-antipop-fix
mkdir -p "$state" /lib/firmware /etc/modprobe.d /etc/initramfs-tools/hooks
pairs=('imac12-1-audio.fw:/lib/firmware/imac12-1-audio.fw:644' 'imac12-1-audio.conf:/etc/modprobe.d/imac12-1-audio.conf:644' 'initramfs-hook:/etc/initramfs-tools/hooks/imac12-1-audio:755')
for pair in "${pairs[@]}"; do
  name=${pair%%:*}; rest=${pair#*:}; dest=${rest%:*}
  if [[ -e $dest || -L $dest ]]; then
    [[ ! -L $dest ]] && { cmp -s "$src/$name" "$dest" || { [[ -f $state/manifest ]] && grep -Fxq "$(sha256sum "$dest")" "$state/manifest"; }; } || { echo "Conflicting file: $dest" >&2; exit 1; }
  fi
done
# Record intended hashes before copying, so a failed install can be removed.
: > "$state/manifest.new"
for pair in "${pairs[@]}"; do
  name=${pair%%:*}; rest=${pair#*:}; dest=${rest%:*}
  hash=$(sha256sum "$src/$name"); printf '%s  %s\n' "${hash%% *}" "$dest" >> "$state/manifest.new"
done
mv "$state/manifest.new" "$state/manifest"
for pair in "${pairs[@]}"; do
  name=${pair%%:*}; rest=${pair#*:}; dest=${rest%:*}; mode=${rest##*:}
  install -m "$mode" "$src/$name" "$dest"
done
update-initramfs -u -k all
contents=$(lsinitramfs /boot/initrd.img-"$(uname -r)")
grep -q 'firmware/imac12-1-audio.fw$' <<< "$contents"
grep -q 'etc/modprobe.d/imac12-1-audio.conf$' <<< "$contents"
echo 'iMac audio patch installed. Reboot manually.'
POSTINST
cat > "$root/DEBIAN/postrm" <<'POSTRM'
#!/bin/bash
set -euo pipefail
case "$1" in remove|purge|abort-install) ;; *) exit 0;; esac
state=/var/lib/imac-audio-antipop-fix
[[ -f $state/manifest ]] || exit 0
for p in /lib/firmware/imac12-1-audio.fw /etc/modprobe.d/imac12-1-audio.conf /etc/initramfs-tools/hooks/imac12-1-audio; do
  if [[ -e $p || -L $p ]]; then
    if [[ ! -L $p ]] && grep -Fxq "$(sha256sum "$p")" "$state/manifest"; then rm -f -- "$p"; else echo "Keeping modified file: $p" >&2; fi
  fi
done
if command -v update-initramfs >/dev/null; then update-initramfs -u -k all; else echo 'Rebuild initramfs manually before rebooting' >&2; exit 1; fi
rm -f "$state/manifest" "$state/manifest.new"
rmdir "$state" 2>/dev/null || true
echo 'iMac audio patch removed. Reboot manually.'
POSTRM
chmod 755 "$root/DEBIAN/"{preinst,postinst,postrm}
for s in preinst postinst postrm; do bash -n "$root/DEBIAN/$s"; done
if [[ -f LICENSE ]]; then install -m 644 LICENSE "$root/usr/share/doc/$pkg/copyright"; fi
dpkg-deb --root-owner-group --build "$root" "${1:-${pkg}_${version}_all.deb}"
