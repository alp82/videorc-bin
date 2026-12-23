#!/usr/bin/env bash
set -euo pipefail
mkdir /build
cp /repo/PKGBUILD /build/
chown builder:builder /build
cd /build
runuser -u builder -- makepkg --syncdeps --noconfirm
runuser -u builder -- makepkg --printsrcinfo > /out/.SRCINFO
mapfile -t packages < <(runuser -u builder -- makepkg --packagelist)
test "${#packages[@]}" -eq 1
package=${packages[0]}
namcap PKGBUILD "$package" | tee /out/namcap.log
# Upstream's self-contained tree belongs in /opt; allow only that diagnostic.
if grep ' E: ' /out/namcap.log | grep -Fvx "videorc-bin E: ELF files outside of a valid path ('opt/')."; then exit 1; fi
pacman -U --noconfirm "$package"
desktop-file-validate /usr/share/applications/videorc.desktop
grep -Fx 'Exec=videorc %U' /usr/share/applications/videorc.desktop
test "$(readlink -f /usr/bin/videorc)" = /opt/videorc/Videorc
test -f /usr/share/icons/hicolor/256x256/apps/videorc.png
for license in /usr/share/licenses/videorc-bin/*; do test -s "$license"; done
: > /out/ldd.txt
for binary in /opt/videorc/{Videorc,videorc-backend,videorc-mcp} \
  /opt/videorc/resources/ffmpeg/bin/{ffmpeg,ffprobe} \
  /opt/videorc/resources/onnxruntime/libonnxruntime.so.*; do
  ldd "$binary" | tee -a /out/ldd.txt
done
if grep -q 'not found' /out/ldd.txt; then exit 1; fi
runuser -u builder -- /opt/videorc/resources/ffmpeg/bin/ffmpeg -version > /out/ffmpeg-version.txt
# Start the GUI as an ordinary user on a virtual display with software Vulkan,
# and check that it finds and launches its packaged backend.
runuser -u builder -- dbus-run-session -- xvfb-run -a \
  timeout -k 5 60 videorc --profile /tmp/videorc-profile > /out/startup.log 2>&1 &
backend=
for _ in $(seq 45); do
  if backend=$(pgrep -u builder -f '^/opt/videorc/videorc-backend' | head -1) && test -n "$backend"; then break; fi
  sleep 1
done
sleep 5
cat /out/startup.log
if grep -q "crash recorded" /out/startup.log; then exit 1; fi
test -n "$backend"
# Both must still be running, not crashed right after launch.
kill -0 "$backend"
pgrep -u builder -x videorc
pkill -u builder -x videorc
wait || true
# The read-only install tree must stay untouched by a run.
pacman -Qkk videorc-bin | tee /out/pacman-qkk.log
pacman -U --noconfirm "$package"
cp "$package" /out/
pacman -R --noconfirm videorc-bin
test ! -L /usr/bin/videorc
test ! -e /opt/videorc
test ! -e /usr/share/applications/videorc.desktop
test ! -e /usr/share/icons/hicolor/256x256/apps/videorc.png
test ! -e /usr/share/licenses/videorc-bin
echo 'Package build, install, GUI startup, dependency, reinstall and removal checks passed.'
