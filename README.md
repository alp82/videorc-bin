# videorc-bin

[![AUR version](https://shieldcn.dev/badge/dynamic/json.svg?url=https%3A%2F%2Faur.archlinux.org%2Frpc%2Fv5%2Finfo%3Farg%5B%5D%3Dvideorc-bin&query=%24.results%5B0%5D.Version&label=AUR&logo=archlinux)](https://aur.archlinux.org/packages/videorc-bin)
[![Videorc release](https://shieldcn.dev/github/release/TheOrcDev/videorc/stable.svg?label=Videorc)](https://github.com/TheOrcDev/videorc/releases/latest)

Arch Linux packaging for the prebuilt x86_64 release of
[Videorc](https://github.com/TheOrcDev/videorc), a multistream studio and screen
recorder. Maintained by [Alp on AUR](https://aur.archlinux.org/account/Alp).

## Install

Once published to AUR:

```sh
yay -S videorc-bin
# or: paru -S videorc-bin
```

To build the recipe directly:

```sh
makepkg -si
```

The package extracts the official Linux x64 AppImage and installs its files,
unmodified, to `/opt/videorc`, with a `videorc` command, desktop entry (including
`videorc://` links), icon and licenses. FUSE is not needed. FFmpeg and ONNX
Runtime are bundled by upstream. Videorc is AGPL-3.0; this packaging repository
is 0BSD.

Upstream calls its Linux build a Beta, supported on Wayland with GNOME and
Hyprland. Some features need packages or setup of your own:

- **Screen capture:** a running PipeWire session and the `xdg-desktop-portal`
  backend for your desktop.
- **Sign-in and saved folder access:** a Secret Service keyring such as GNOME
  Keyring, KWallet or KeePassXC.
- **Cameras and hardware encoding:** if a device cannot be opened, add yourself
  to its group with `sudo usermod -aG video,render "$USER"` and log in again.
- **Virtual camera:** `v4l2loopback-dkms` and your kernel's headers.

Videorc may announce a new Linux release before this package has it. Update
through pacman or your AUR helper instead of downloading the AppImage.

If you ran the AppImage before, it may have written
`~/.local/share/applications/videorc.desktop`, which hides this package's desktop
entry. Delete that file if the launcher still opens the AppImage. Recordings and
settings are shared with the AppImage and stay when the package is removed.

## Automation

The workflows follow the sibling `localflow-bin` and `ghostex-bin` repositories:

1. **Check upstream releases** runs hourly at minute 51, or manually. It accepts
   newer stable `vX.Y.Z` releases with exactly one
   `Videorc-X.Y.Z-linux-x64.AppImage` asset. Drafts, prereleases, downgrades,
   unexpected versions and download URLs are rejected. Incomplete releases fail
   for retry on the next run.
2. The updater verifies GitHub's SHA-256 asset digest when supplied, pins the
   checksums of the AppImage and the versioned third-party notices, and resets
   `pkgrel` to 1.
3. A clean Arch Docker container builds, checks and installs the package, starts
   the GUI on a virtual display, reinstalls it, removes it, and regenerates
   `.SRCINFO`. Any unexpected namcap error fails validation; warnings are kept in
   `.artifacts/namcap.log`.
4. On success, the workflow opens an update PR, immediately squash-merges it and
   dispatches **Publish to AUR**. No human review precedes release updates.
5. Publishing runs validation again and pushes only `PKGBUILD`, `.SRCINFO` and
   the packaging `LICENSE` to AUR. Unchanged recipes and superseded workflows
   skip publishing. Human PRs run **Check package**.

`GITHUB_TOKEN` pushes do not start another push workflow, so updating dispatches
publishing explicitly. Existing update PRs, including closed ones, are left
intact.

## Repository setup

- Enable **Allow GitHub Actions to create and approve pull requests** in the
  repository's Actions settings, and squash merging.
- Create a GitHub environment named `aur` with the secret `AUR_SSH_PRIVATE_KEY`.
  Its public key must be registered on the AUR maintainer account. The first push
  creates the AUR package.
- `.ci/aur-known-hosts` pins the AUR SSH host key. Verify it against
  [AUR's published fingerprints](https://aur.archlinux.org/) when rotating keys.

## Maintenance and validation

Requires Python 3, Git and Docker:

```sh
python3 -m unittest discover -s tests
python3 scripts/update.py
bash scripts/check.sh --refresh-srcinfo
```

For an unchanged recipe, `bash scripts/check.sh` also checks that the committed
`.SRCINFO` is current. The built package lands in `.artifacts/`:

```sh
sudo pacman -U .artifacts/videorc-bin-*.pkg.tar.zst
```

The checks prove that the app starts and launches its backend. Capture,
recording, streaming, hardware encoding and sign-in need interactive testing.

`pkgver` follows upstream; increment `pkgrel` for a packaging change to the same
version. Commit `PKGBUILD` and the generated `.SRCINFO` together. For a bad
update, revert its commit on `main` to publish the previous recipe; installed
users may need an explicit downgrade with `pacman -U`.
