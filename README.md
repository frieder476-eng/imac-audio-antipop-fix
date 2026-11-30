# iMac Audio Anti-Pop Fix — 1.0 RC

Linux ALSA codec configuration for the Apple iMac12,1 (Mid 2011) with Cirrus Logic CS4206. It addresses speaker pops during user switching. This is a configuration patch, not a replacement driver or Apple firmware.

## Tested configuration
One iMac12,1, codec vendor 0x10134206, subsystem 0x106b0900, address 0; Linux Mint 22.3, kernel 6.14.0-37-generic, PipeWire 1.0.5, WirePlumber 0.4.17. Playback, microphone and pop-free user switching after reboot were confirmed with manual installation. The tested machine already used snd_hda_intel power_save=0 and power_save_controller=N; their necessity is unknown and this package does not change them.

## Debian package (recommended for Linux Mint)

[Download the .deb package](https://github.com/frieder476-eng/imac-audio-antipop-fix/raw/refs/heads/main/imac-audio-antipop-fix_1.0~rc1_all.deb) · [SHA-256 checksum](SHA256SUMS)

Open the downloaded file in your graphical package installer, or run in its download directory:

```bash
sudo apt install ./imac-audio-antipop-fix_1.0~rc1_all.deb
```

Reboot manually after successful installation. The package checks the model, codec, kernel configuration and conflicting files. If you already installed the fix manually, remove that installation using the original uninstall script and reboot before installing the Debian package. Do not mix the two installation methods.

To uninstall the Debian package:

```bash
sudo apt remove imac-audio-antipop-fix
```

Reboot manually after successful removal. Modified configuration files are preserved with a warning and may require manual cleanup. The Debian package format and maintainer-script syntax have been checked; installation and removal on real target hardware have not yet been validated.

## Alternative: manual script installation
Requires git (or download via Code > Download ZIP), initramfs-tools, two HDA controllers, and CONFIG_SND_HDA_PATCH_LOADER=y. Back up your system and retain a recovery boot option. Inspect the scripts before running them as root.

```bash
git clone https://github.com/frieder476-eng/imac-audio-antipop-fix.git
cd imac-audio-antipop-fix
sudo bash install.sh
```

Reboot manually only after successful installation. The installer checks hardware and conflicting files, copies the patch and hook, rebuilds initramfs and verifies inclusion for the running kernel. Future initramfs builds use the installed hook.

## Verify
```bash
cat /sys/class/sound/hwC*D0/hints
```

Look for power_save_node = no and power_down_unused = no on the matching codec. Test playback, microphone and session switching.

## Uninstall the manual script installation
From the same checkout:
```bash
sudo bash uninstall.sh
```
Reboot after successful removal. If installation fails, do not reboot until the problem is resolved or the package has been removed and initramfs rebuilt. The uninstaller refuses to remove differing files.

## Limitations
The two codec hints disable widget-level power saving and unused-widget power down. HDA tracing showed D0/D3 transitions, but the precise electrical cause and necessity of each hint individually remain unproven. Additional power consumption is possible and unmeasured. Other models, distributions and kernels are untested. The automatic scripts have not yet been executed on the target hardware; this is a release candidate.

Kernel reference: https://docs.kernel.org/sound/hd-audio/notes.html

## Deutsch
Dieser Patch verhindert auf dem getesteten iMac12,1 das Lautsprecherknacken beim Benutzerwechsel. Er ersetzt weder den ALSA-Treiber noch PipeWire. Installation mit den obigen Befehlen, danach manuell neu starten. Zur Entfernung im Projektverzeichnis sudo bash uninstall.sh ausführen und neu starten. Bei Fehlern vor dem Neustart die Ursache beheben oder die Installation rückgängig machen. Die manuelle Konfiguration ist getestet; die automatischen Skripte und andere Systeme sind noch nicht auf Zielhardware validiert.

## License
MIT — see LICENSE.
