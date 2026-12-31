#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Updates must be signed with Stiloria's key
# Bazzite requires signatures only for its own ghcr.io/ublue-os images and takes
# anything else unsigned, Stiloria included. These rules make bootc (and podman)
# reject a Stiloria image unless cosign.key signed it; cosign.pub in this repo
# is its public half. Each edition is named exactly, so other images under the
# same GitHub account are not affected.
install -Dm644 /ctx/cosign.pub /etc/pki/containers/stiloria.pub
rule='[{"type": "sigstoreSigned", "keyPath": "/etc/pki/containers/stiloria.pub", "signedIdentity": {"type": "matchRepository"}}]'
jq --argjson rule "$rule" \
    '.transports.docker += {"ghcr.io/mslanden/stiloria": $rule, "ghcr.io/mslanden/stiloria-nvidia": $rule}' \
    /etc/containers/policy.json > /tmp/policy.json
install -m644 /tmp/policy.json /etc/containers/policy.json
printf '%s\n' 'docker:' \
    '  ghcr.io/mslanden/stiloria:' '    use-sigstore-attachments: true' \
    '  ghcr.io/mslanden/stiloria-nvidia:' '    use-sigstore-attachments: true' \
    > /etc/containers/registries.d/stiloria.yaml

### Branding
# The name shown in the boot menu, fastfetch and system info. Bazzite's NAME and
# ID stay, as does /usr/share/ublue-os/image-info.json: Bazzite's updater,
# hardware setup and other tools read those. The About page is
# system_files/etc/xdg/kcm-about-distrorc.
sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="Stiloria"/' /usr/lib/os-release
# The computer's name until someone sets one (shown in the terminal prompt as
# user@stiloria). A system that already has a name keeps it.
sed -i 's/^DEFAULT_HOSTNAME=.*/DEFAULT_HOSTNAME="stiloria"/' /usr/lib/os-release
grep -qx 'DEFAULT_HOSTNAME="stiloria"' /usr/lib/os-release

# New accounts get Stiloria's wallpaper, the bronze helmet, through the
# Steam-style Plasma themes Bazzite uses, and the lock and login screens show
# it too; existing accounts get it once from stiloria-user-setup. If Bazzite
# moves these, fail the build rather than quietly keep its wallpaper.
wallpaper=/usr/share/wallpapers/Stiloria-Helmet/contents/images/3840x2160.jpg
test -f "$wallpaper"
for file in /usr/share/plasma/look-and-feel/com.valve.{vapor,vgui}.desktop/contents/plasmoidsetupscripts/org.kde.plasma.folder.js \
    /etc/xdg/kscreenlockerrc; do
    sed -i "s|/usr/share/wallpapers/convergence.jxl|$wallpaper|g" "$file"
    grep -q "$wallpaper" "$file"
done

### Recommended apps: system_files/usr/share/stiloria/flatpaks
systemctl enable stiloria-flatpak-manager.service

### Signed tracking: after the first switch from Bazzite, move to verified updates
systemctl enable stiloria-signed-tracking.service

### fastfetch: Stiloria's helmet and image line in Bazzite's layout. The logo is
# true-color half blocks, so it is printed raw and its size given explicitly.
fastfetch_config=/usr/share/ublue-os/bazzite/fastfetch.jsonc
sed -i \
    -e 's|"type": "file",|"type": "file-raw",|' \
    -e 's|"source": "/usr/share/ublue-os/bazzite/logo.txt",|"source": "/usr/share/stiloria/fastfetch-logo.txt", "width": 33, "height": 18,|' \
    -e 's|/usr/libexec/bazzite-fetch-image|/usr/libexec/stiloria-fetch-image|' \
    "$fastfetch_config"
grep -q '"file-raw"' "$fastfetch_config"
grep -q stiloria/fastfetch-logo.txt "$fastfetch_config"
grep -q stiloria-fetch-image "$fastfetch_config"

### From boot to desktop: the Plasma themes Bazzite uses for new accounts
for theme in /usr/share/plasma/look-and-feel/com.valve.{vapor,vgui}.desktop/contents; do
    # The loading screen after login: the helmet on its black background.
    gzip -9 -n -c /usr/share/stiloria/stiloria-logo-light.svg > "$theme/splash/images/bazzite_logo.svgz"
    # The start-menu button; existing accounts get it from stiloria-user-setup.
    sed -i 's|"distributor-logo-steamdeck"|"stiloria-start"|' "$theme/plasmoidsetupscripts/org.kde.plasma.kickoff.js"
    grep -q stiloria-start "$theme/plasmoidsetupscripts/org.kde.plasma.kickoff.js"
done
# The login screen's background.
sed -i "s|file:///usr/share/backgrounds/default.jxl|file://$wallpaper|g" /usr/lib/plasmalogin/defaults.conf
grep -q "$wallpaper" /usr/lib/plasmalogin/defaults.conf

### Colors: Stiloria's scheme for Bazzite's own global themes (Stiloria.colors)
# A new account gets the colors its global theme, Bazzite's Vapor, names: at
# the first login startplasma copies the theme's defaults into
# ~/.config/kdedefaults, which overrides /etc/xdg/kdeglobals, and applies that
# ColorScheme. Window title bars follow the scheme's Header colors. Vapor's
# Plasma style has fixed colors of its own, so the panel and menus get Breeze's
# ("default"), which is otherwise the same and follows the scheme. Existing
# accounts get both once from stiloria-user-setup. VGUI, Valve's retro theme,
# keeps its own colors.
lnf_defaults=/usr/share/plasma/look-and-feel/com.valve.vapor.desktop/contents/defaults
test -f /usr/share/color-schemes/Stiloria.colors
test -f /usr/share/plasma/desktoptheme/default/metadata.json
sed -i -e 's/^ColorScheme=Vapor$/ColorScheme=Stiloria/' -e 's/^name=Vapor$/name=default/' "$lnf_defaults"
grep -qx ColorScheme=Stiloria "$lnf_defaults"
grep -qx name=default "$lnf_defaults"
# Konsole's matching profile. Bazzite names the default profile in
# /etc/xdg/kdeglobals, which konsolerc falls back to, so it applies to every
# account that hasn't picked one; a DefaultProfile in /etc/xdg/konsolerc would
# hide it.
test -f /usr/share/konsole/Stiloria.profile
sed -i 's/^DefaultProfile=Vapor.profile$/DefaultProfile=Stiloria.profile/' /etc/xdg/kdeglobals
grep -qx DefaultProfile=Stiloria.profile /etc/xdg/kdeglobals
test -z "$(grep -s '^DefaultProfile=' /etc/xdg/konsolerc)"

### Stiloria Day and Night: the Porcelain look, following the time of day
# Two global themes (look-and-feel/com.stiloria.{day,night}.desktop) in the
# Porcelain design: ivory and stone with ink text by day, warm black with ivory
# text at night, one slate accent. Both use the Stiloria Plasma style (solid
# panel and menus, sunk hovers, ink focus rings) with the color schemes
# StiloriaDay and Stiloria; tools/make_plasma_style.py and tools/make_colors.py
# generate them. Plasma's own switcher (the
# lookandfeelautoswitcher kded module) changes between them at sunrise and
# sunset. Their wallpaper is the Stiloria Helmet, dark by day and night alike,
# so their layout sets the desktop greeting to ivory text at all hours. (The
# Stiloria sky city in the picker has a night image, contents/images_dark,
# that Plasma shows with the night colors.) New accounts start in Stiloria Day
# with a floating panel and the switcher on; existing accounts move over once
# in stiloria-user-setup.
for file in /usr/share/color-schemes/StiloriaDay.colors /usr/share/color-schemes/Stiloria.colors \
    /usr/share/plasma/desktoptheme/stiloria/metadata.json \
    /usr/share/plasma/look-and-feel/com.stiloria.{day,night}.desktop/metadata.json \
    /usr/share/plasma/look-and-feel/com.stiloria.{day,night}.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
    /usr/share/wallpapers/Stiloria/contents/images{,_dark}/3840x2160.jpg; do
    test -f "$file"
done
sed -i 's/^LookAndFeelPackage=com.valve.vapor.desktop$/LookAndFeelPackage=com.stiloria.day.desktop/' /etc/xdg/kdeglobals
sed -i '/^LookAndFeelPackage=com.stiloria.day.desktop$/a AutomaticLookAndFeel=true\nDefaultLightLookAndFeel=com.stiloria.day.desktop\nDefaultDarkLookAndFeel=com.stiloria.night.desktop' /etc/xdg/kdeglobals
for line in LookAndFeelPackage=com.stiloria.day.desktop AutomaticLookAndFeel=true \
    DefaultLightLookAndFeel=com.stiloria.day.desktop DefaultDarkLookAndFeel=com.stiloria.night.desktop; do
    test "$(grep -cx "$line" /etc/xdg/kdeglobals)" = 1
done
# The lock screen names the wallpaper package, as the desktop does, rather
# than its image file.
sed -i "s|=$wallpaper\$|=/usr/share/wallpapers/Stiloria-Helmet/|" /etc/xdg/kscreenlockerrc
test "$(grep -c '=/usr/share/wallpapers/Stiloria-Helmet/$' /etc/xdg/kscreenlockerrc)" = 2
# Folders in Porcelain's stone instead of the slate accent: two icon themes,
# Stiloria and Stiloria-Dark, that inherit Breeze and Breeze Dark and replace
# only the accent-filled folder icons, made here from the image's own Breeze
# (make_folder_icons.py). Stiloria Day and Night name them.
python3 /ctx/make_folder_icons.py
for theme in Stiloria Stiloria-Dark; do
    for size in 32 48 64 96; do
        grep -q 'style="fill:#' "/usr/share/icons/$theme/places/$size/folder.svg"
        test -z "$(grep -l 'class="ColorScheme-Accent"' "/usr/share/icons/$theme/places/$size/folder.svg")"
    done
    test -L "/usr/share/icons/$theme/mimetypes/64/inode-directory.svg"
    test -f "/usr/share/icons/$theme/icon-theme.cache"
done
grep -qx Theme=Stiloria /usr/share/plasma/look-and-feel/com.stiloria.day.desktop/contents/defaults
grep -qx Theme=Stiloria-Dark /usr/share/plasma/look-and-feel/com.stiloria.night.desktop/contents/defaults
# The loading screen after login, the helmet and wordmark on warm black, for
# day and night alike (Splash.qml says why); without one Plasma showed its
# own. The packages name themselves as the splash, so accounts already on
# Stiloria Day or Night get it at their next login.
install -Dm644 /usr/share/plasma/look-and-feel/com.stiloria.night.desktop/contents/splash/Splash.qml \
    /usr/share/plasma/look-and-feel/com.stiloria.day.desktop/contents/splash/Splash.qml
for look in day night; do
    splash=/usr/share/plasma/look-and-feel/com.stiloria.$look.desktop/contents/splash
    test -f "$splash/Splash.qml"
    install -d "$splash/images"
    gzip -9 -n -c /usr/share/stiloria/stiloria-logo-light.svg > "$splash/images/stiloria.svgz"
    grep -qx "Theme=com.stiloria.$look.desktop" "$splash/../defaults"
done
# Porcelain's typefaces, Instrument Sans for the interface and Instrument Serif
# for display text (the greeting, the boot wordmark). Fedora doesn't package
# them, so they ship in system_files/usr/share/fonts (from github.com/google/fonts,
# SIL Open Font License, OFL.txt beside each). Instrument Sans replaces Noto Sans
# in Bazzite's default fonts; Fira Code stays the fixed-width font.
fc-cache -f /usr/share/fonts/instrument-sans /usr/share/fonts/instrument-serif
test "$(fc-match -f '%{family}' 'Instrument Sans')" = "Instrument Sans"
test "$(fc-match -f '%{family}' 'Instrument Serif')" = "Instrument Serif"
sed -i 's/^\(font\|menuFont\|smallestReadableFont\|toolBarFont\)=Noto Sans,/\1=Instrument Sans,/' /etc/xdg/kdeglobals
test "$(grep -c '^\(font\|menuFont\|smallestReadableFont\|toolBarFont\)=Instrument Sans,' /etc/xdg/kdeglobals)" = 4
# At Porcelain's sizes, a point larger than Bazzite's: 11pt is 14.7px at 96 dpi,
# near Porcelain's 15px body text; toolbars 10pt (its 14px labels) and the
# smallest text 9pt (its 12px captions). They stay out of the global themes'
# defaults, which Plasma applies at every sunrise and sunset and would reset a
# font someone picked. An account that set its own fonts keeps them.
sed -i -e 's/^\(font\|menuFont\)=Instrument Sans,10,/\1=Instrument Sans,11,/' \
    -e 's/^toolBarFont=Instrument Sans,9,/toolBarFont=Instrument Sans,10,/' \
    -e 's/^smallestReadableFont=Instrument Sans,8,/smallestReadableFont=Instrument Sans,9,/' /etc/xdg/kdeglobals
for line in 'font=Instrument Sans,11,' 'menuFont=Instrument Sans,11,' 'toolBarFont=Instrument Sans,10,' \
    'smallestReadableFont=Instrument Sans,9,'; do
    test "$(grep -c "^$line" /etc/xdg/kdeglobals)" = 1
done
# Window titles are headings: the sans at semibold (Qt's legacy weight 63),
# kept at 10pt so title bars don't grow. Without this KWin draws them in Noto
# Sans, the one piece of interface text left in Bazzite's font. Bazzite's file
# has no [WM] group of its own.
test -z "$(grep -x '\[WM\]' /etc/xdg/kdeglobals)"
printf '\n[WM]\nactiveFont=Instrument Sans,10,-1,5,63,0,0,0,0,0\n' >> /etc/xdg/kdeglobals
test "$(grep -cx 'activeFont=Instrument Sans,10,-1,5,63,0,0,0,0,0' /etc/xdg/kdeglobals)" = 1
# The generic families are Porcelain's too: sans-serif is Instrument Sans and
# monospace Fira Code (55-stiloria-generics.conf, which has to come before
# Noto's 56 and 57: the first preference wins, and theirs would beat Fira
# Code's own 60). This reaches host apps and the boot screen's text, which
# dracut takes from fc-match below; Flatpaks read their runtime's fonts.conf.
# Emoji come in color: fontconfig picked the black-and-white Symbola and Noto
# Emoji for them first, so they go (rpm -e fails if anything needs them).
ln -s /usr/share/fontconfig/conf.avail/55-stiloria-generics.conf /etc/fonts/conf.d/55-stiloria-generics.conf
rpm -e gdouros-symbola-fonts google-noto-emoji-fonts
fc-cache -f
test "$(fc-match -f '%{family[0]}' sans-serif)" = "Instrument Sans"
test "$(fc-match -f '%{family[0]}' monospace)" = "Fira Code"
test "$(fc-match -f '%{family[0]}' 'Instrument Sans:charset=1f600')" = "Noto Color Emoji"

### Motion and windows: Porcelain's pace and quiet
# Porcelain moves in 150-180ms; Plasma's effects take 200-300ms. One factor
# scales them all (KWin's, Plasma's and the Breeze style's): maximize goes from
# 250 to 180ms, the overview from 300 to 216. The Animation speed slider in
# System Settings still overrides it per account. kwinrc makes windows open
# from 92% rather than 80% and drops the window menu, the on-all-desktops pin
# and the help button from title bars (the capture indicator stays); klaunchrc
# stops the icon beside the pointer bouncing while an app starts; breezerc
# softens window and menu shadows from Breeze's solid black to about half, in
# warm ink. None of these files is in Bazzite's image, so Stiloria's stand
# alone; an account's own settings still win over them.
sed -i '/^DefaultDarkLookAndFeel=com.stiloria.night.desktop$/a AnimationDurationFactor=0.72' /etc/xdg/kdeglobals
test "$(grep -cx AnimationDurationFactor=0.72 /etc/xdg/kdeglobals)" = 1
for file in kwinrc klaunchrc breezerc; do
    test -f "/etc/xdg/$file"
    if rpm -qf --quiet "/etc/xdg/$file"; then exit 1; fi
done

### GTK apps in Stiloria's colors
# Plasma writes each color scheme for GTK as colors.css, which only the Breeze
# GTK theme reads; GTK was left on Adwaita, so GTK apps kept its gray and blue.
# The schema override names Breeze for every account that hasn't picked a
# theme (and, through the settings portal, for Flatpaks); Bazzite's GTK 3
# settings.ini named Vapor. libadwaita apps keep their own look.
test -f /usr/share/themes/Breeze/gtk-3.0/gtk.css
test -f /usr/share/themes/Breeze/gtk-4.0/gtk.css
glib-compile-schemas --strict /usr/share/glib-2.0/schemas
sed -i 's/^gtk-theme-name=Vapor$/gtk-theme-name=Breeze/' /etc/xdg/gtk-3.0/settings.ini
grep -qx gtk-theme-name=Breeze /etc/xdg/gtk-3.0/settings.ini

### Boot screen: Stiloria's watermark under the firmware logo (Plymouth's bgrt
# theme draws spinner/watermark.png). Plymouth runs from the initramfs, so
# rebuild it with Bazzite's own dracut settings (/usr/lib/dracut/dracut.conf.d:
# generic, reproducible, zstd) and fail the build unless it still carries
# exactly the same dracut modules, ostree among them.
install -m644 /usr/share/stiloria/plymouth-watermark.png /usr/share/plymouth/themes/spinner/watermark.png
# Stiloria Ring's boot screen goes in beside it (dracut.conf.d/60-stiloria-ring.conf)
# and shows only with plymouth.splash=stiloria-ring on the kernel command line.
# Its keyboard pictures are Plymouth's own, copied from this version of it
# since Plymouth expects their exact layout.
ring_boot=/usr/share/plymouth/themes/stiloria-ring
install -m644 /usr/share/plymouth/themes/spinner/{capslock,keyboard,keymap-render}.png "$ring_boot/"
test "$(plymouth-set-default-theme)" = bgrt
kernel=$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f\n')
test "$(wc -l <<< "$kernel")" = 1
initramfs=/usr/lib/modules/$kernel/initramfs.img
modules() { lsinitrd -m "$1" | sed -n '/dracut modules:/,$p' | tail -n +2 | sort; }
modules "$initramfs" > /tmp/initramfs-modules.before
# /root links to /var/roothome, which only exists once booted; the original
# initramfs has it, so give dracut something to copy, then remove it again.
mkdir -p /var/roothome
dracut --no-hostonly --kver "$kernel" --add ostree --force "$initramfs"
rmdir /var/roothome
chmod 0600 "$initramfs"
modules "$initramfs" | diff /tmp/initramfs-modules.before -
lsinitrd -f usr/share/plymouth/themes/spinner/watermark.png "$initramfs" | cmp - /usr/share/stiloria/plymouth-watermark.png
# The text Plymouth draws (the disk password prompt) is in whatever font plain
# fc-match names, Instrument Sans since the fonts above, and the monospace in
# Fira Code: make sure both made it in.
lsinitrd "$initramfs" > /tmp/initramfs-files
# Every file of Ring's boot screen made it in too.
test "$(grep -c " ${ring_boot#/}/." /tmp/initramfs-files)" = "$(find "$ring_boot" -type f | wc -l)"
grep -qF 'usr/share/fonts/Plymouth.ttf -> /usr/share/fonts/instrument-sans/InstrumentSans[wdth,wght].ttf' /tmp/initramfs-files
grep -qE ' usr/share/fonts/instrument-sans/InstrumentSans\[wdth,wght\]\.ttf$' /tmp/initramfs-files
grep -qF 'usr/share/fonts/Plymouth-monospace.ttf -> /usr/share/fonts/fira-code/FiraCode-Regular.ttf' /tmp/initramfs-files

# The splash stays up until the login screen is about to start
# (systemd/system/plasmalogin.service.d), and no kernel message is printed over
# it (bootc/kargs.d/20-stiloria-console.toml, which also gives the text
# console Porcelain Night's colors, as etc/kmscon/kmscon.conf does for the
# consoles on Ctrl+Alt+F2 to F6).
test -f /usr/lib/systemd/system/plasmalogin.service
grep -q '^kargs = \[' /usr/lib/bootc/kargs.d/20-stiloria-console.toml
rpm -q kmscon

### Local AI services
# Achilles, the voice assistant, talks to these over HTTP on 127.0.0.1 and
# starts them on demand with `systemctl --user start` (the units are in
# system_files/usr/lib/systemd/user and none is enabled, so nothing runs at
# login). The programs are part of the image; the models are gigabytes, so each
# user downloads them into their home with `stiloria-models install`.
#
# Both language models run on llama-server from PrismML's llama.cpp fork, since
# upstream llama.cpp can't load their PQ2_0 format. The Vulkan build runs on
# AMD (Mesa) and NVIDIA cards alike. Use prism-b10772 or newer: in the Vulkan
# build of prism-b10683, PQ2_0 weights stay on the CPU (fixed by PrismML's
# PR #238), at a few tokens a second.
llama_release=prism-b10772-e8fd209
llama_sha256=bf0849e2ad6ca39aed5338ab6072ea10f83c9ab28e30e1f34b553b87550af16e
curl -fsSL --retry 3 -o /tmp/llama.tar.gz \
    "https://github.com/PrismML-Eng/llama.cpp/releases/download/$llama_release/llama-$llama_release-bin-ubuntu-vulkan-x64.tar.gz"
echo "$llama_sha256  /tmp/llama.tar.gz" | sha256sum -c -
install -d -m755 /usr/lib/stiloria/llama.cpp
tar -xzf /tmp/llama.tar.gz -C /usr/lib/stiloria/llama.cpp --strip-components=1 --no-same-owner
rm /tmp/llama.tar.gz
# The programs run as the user: check them as nobody, not root.
as_user() { setpriv --reuid=nobody --regid=nobody --clear-groups "$@"; }
# It is built for Ubuntu: fail here if Fedora lacks a library it needs.
test -z "$(ldd /usr/lib/stiloria/llama.cpp/llama-server /usr/lib/stiloria/llama.cpp/lib*.so | grep 'not found')"
llama_version=$(as_user /usr/lib/stiloria/llama.cpp/llama-server --version 2>&1)
grep -q "commit ${llama_release##*-}" <<< "$llama_version"

# Speech to text: voxtype's release builds for x86-64 CPUs with AVX2, and a
# baseline build for older ones; /usr/bin/voxtype picks one. (Its RPM bundles
# every GPU variant as well and is 375 MB.)
voxtype_version=1.1.0
install -d -m755 /usr/lib/voxtype
for build in avx2:e7d5de68cc8fc610c3c961c47f879451db9bee4a2df152e9a66f1078072e7f28 \
    baseline:1c9d78b4f6805e4f12ba3670949d3c22788269bdbc54215afffa42cafd0b4a7a; do
    binary=/usr/lib/voxtype/voxtype-${build%%:*}
    curl -fsSL --retry 3 -o "$binary" \
        "https://github.com/peteonrails/voxtype/releases/download/v$voxtype_version/voxtype-$voxtype_version-linux-x86_64-${build%%:*}"
    echo "${build#*:}  $binary" | sha256sum -c -
    chmod 755 "$binary"
    test -z "$(ldd "$binary" | grep 'not found')"
    test "$(as_user "$binary" --version)" = "voxtype $voxtype_version"
done
test "$(as_user voxtype --version)" = "voxtype $voxtype_version"

# Text to speech, on the CPU, so the GPU stays with games and the language
# models. Kokoro's server (system_files/usr/lib/stiloria/kokoro) turns text
# into phonemes with espeak-ng; Piper's (system_files/usr/lib/stiloria/piper),
# for a voice of the user's own, uses the espeak-ng bundled in its wheel.
# stiloria-models installs the wheels pinned in each one's requirements.txt.
# Each wheel is built for one Python, so install them here the way
# stiloria-models does, and import them: when Bazzite moves to a new Python,
# the build fails until requirements.txt has its wheels, rather than shipping
# text to speech that can't install.
rpm -q espeak-ng || dnf5 install -y espeak-ng
test -e /usr/lib64/libespeak-ng.so.1
# Both run on the Python stiloria-models names, which can trail the system's
# when onnxruntime has no wheels for a new one yet.
runtime_python=$(sed -n 's/^runtime_python=//p' /usr/bin/stiloria-models)
rpm -qf "$runtime_python" || dnf5 install -y "$(basename "$runtime_python")"
for tts in "kokoro:numpy, onnxruntime" "piper:piper"; do
    name=${tts%%:*}
    tts_check=$(mktemp -d)
    chown nobody: "$tts_check"
    as_user env HOME="$tts_check" "$runtime_python" -m venv "$tts_check/venv"
    if ! as_user env HOME="$tts_check" "$tts_check/venv/bin/pip" install --disable-pip-version-check --no-input --no-cache-dir \
        --no-deps --only-binary=:all: --require-hashes -r "/usr/lib/stiloria/$name/requirements.txt"; then
        echo "pip couldn't install $name's requirements.txt (above). If it lacks wheels for $("$runtime_python" --version), add them (see the file)." >&2
        exit 1
    fi
    as_user env ORT_DISABLE_TELEMETRY=1 "$tts_check/venv/bin/python" -c "import ${tts#*:}"
    # Piper's server imports more than piper itself; its --help stops after them.
    if [[ $name == piper ]]; then
        as_user env HOME="$tts_check" "$tts_check/venv/bin/python" /usr/lib/stiloria/piper/server.py --help > /dev/null
    fi
    rm -rf "$tts_check"
done
as_user stiloria-models --help > /dev/null

### Vivaldi, from Vivaldi's own RPM repository
# Each build installs the latest Vivaldi, so it updates with the image: the
# repository goes again afterwards, with the daily cron job that would add it
# back. The RPM installs into /opt/vivaldi, but /opt links to /var/opt, which
# bootc fills from the image only once, at the first deployment, so newer
# Vivaldis would never arrive. It moves to /usr/lib/opt/vivaldi instead, and a
# tmpfiles link at each boot keeps /opt/vivaldi working for the paths that name
# it (/usr/bin/vivaldi-stable, Vivaldi's own scripts). Its proprietary media
# codecs aren't in the RPM: Vivaldi fetches them into each user's home on its
# first start.
test -L /opt
mkdir -p /var/opt
cat > /etc/yum.repos.d/vivaldi.repo <<'EOF'
[vivaldi]
name=vivaldi
baseurl=https://repo.vivaldi.com/archive/rpm/$basearch
enabled=1
gpgcheck=1
gpgkey=https://repo.vivaldi.com/archive/linux_signing_key.pub
EOF
dnf5 install -y vivaldi-stable
rm /etc/yum.repos.d/vivaldi.repo /etc/cron.daily/vivaldi
install -d -m755 /usr/lib/opt
mv /var/opt/vivaldi /usr/lib/opt/vivaldi
echo 'L+ /var/opt/vivaldi - - - - /usr/lib/opt/vivaldi' > /usr/lib/tmpfiles.d/stiloria-vivaldi.conf
test "$(readlink /usr/bin/vivaldi-stable)" = /opt/vivaldi/vivaldi
test -z "$(ldd /usr/lib/opt/vivaldi/vivaldi-bin | grep 'not found')"
grep -qx "Vivaldi $(rpm -q --qf '%{VERSION}' vivaldi-stable) *" <<< "$(as_user /usr/lib/opt/vivaldi/vivaldi-bin --version)"
desktop-file-validate /usr/share/applications/vivaldi-stable.desktop

### Virtual machines: QEMU/KVM with the system's libvirt
# Bazzite leaves VMs to `ujust setup-virtualization`, which installs
# virt-manager as a Flatpak with its own QEMU: VMs then run in the Flatpak's
# user session (qemu:///session), on slow user-mode networking, and can't be
# given host devices. Stiloria ships QEMU and libvirt's daemons in the image
# instead (about 210 MB on top of Bazzite), so virt-manager, the Flatpak from
# the recommended apps, finds qemu:///system: virtio networking on libvirt's
# NAT network "default", UEFI with Secure Boot and a software TPM for Windows
# 11 (edk2-ovmf, swtpm), shared folders (virtiofsd), and USB and PCI devices
# passed through. Fedora's modular daemons are socket-activated, so nothing
# runs until virt-manager or virsh connects.
dnf5 install -y --setopt=install_weak_deps=False \
    qemu-kvm libvirt-daemon-kvm libvirt-daemon-config-network libvirt-client \
    swtpm-tools virtiofsd edk2-ovmf
virt_daemons=(virtqemud virtnetworkd virtstoraged virtnodedevd virtsecretd virtinterfaced virtnwfilterd virtproxyd)
for daemon in "${virt_daemons[@]}"; do
    systemctl enable "$daemon.socket" "$daemon-ro.socket" "$daemon-admin.socket"
    test "$(systemctl is-enabled "$daemon.socket")" = enabled
done
test -L /etc/libvirt/qemu/networks/autostart/default.xml
# ujust setup-virtualization enables the older, all-in-one libvirtd when it is
# installed, and it would then fight these daemons over the same VMs. It isn't:
# keep it that way.
test ! -e /usr/lib/systemd/system/libvirtd.service
# libvirt and swtpm keep their state in /var, which bootc fills from the image
# only at the first deployment, so on a machine updating to this image the
# folders would be missing, swtpm's certificate authority among them, without
# which no VM gets a TPM. A tmpfiles entry for each folder these packages own
# makes it at boot, with the package's owner and mode.
rpm -q --qf '[%{FILEMODES:octal} %{FILEUSERNAME} %{FILEGROUPNAME} %{FILENAMES}\n]' \
    $(rpm -qa --qf '%{NAME}\n' | grep -E '^(libvirt|qemu|swtpm)') |
    awk '$1 ~ /^40/ && $4 ~ /^\/var\// { printf "d %s %s %s %s -\n", $4, substr($1, length($1) - 3), $2, $3 }' |
    sort -u -k2,2 > /usr/lib/tmpfiles.d/stiloria-libvirt.conf
grep -qx 'd /var/lib/swtpm-localca 0750 tss root -' /usr/lib/tmpfiles.d/stiloria-libvirt.conf
grep -qx 'd /var/lib/libvirt/qemu 0751 qemu qemu -' /usr/lib/tmpfiles.d/stiloria-libvirt.conf
# Windows' firmware for Secure Boot, with Microsoft's keys enrolled, and its TPM.
test -f /usr/share/edk2/ovmf/OVMF_CODE_4M.secboot.qcow2
test -f /usr/share/edk2/ovmf/OVMF_VARS_4M.secboot.qcow2
command -v swtpm_setup
as_user virsh --version > /dev/null
as_user /usr/sbin/virtqemud --version > /dev/null

### Desktop greeting
# The greeting sets the date in Instrument Sans and "Good evening, Marcelino."
# in Instrument Serif, which ship with the Porcelain look above; fail if
# fontconfig picks another font for a face it uses.
test "$(fc-match -f '%{file}' 'Instrument Serif')" = /usr/share/fonts/instrument-serif/InstrumentSerif-Regular.ttf
test "$(fc-match -f '%{file}' 'Instrument Serif:italic')" = /usr/share/fonts/instrument-serif/InstrumentSerif-Italic.ttf
test "$(fc-match -f '%{family}' 'Instrument Sans:semibold')" = "Instrument Sans"

# The greeting at the top left of the desktop is a Plasma widget, Stiloria
# Greeting (system_files/usr/share/plasma/plasmoids/com.stiloria.greeting).
# Stiloria Day and Night's desktop layout adds it, and stiloria-user-setup adds
# it once to existing desktops.
applet=/usr/share/plasma/plasmoids/com.stiloria.greeting
jq -e '.KPlugin.Id == "com.stiloria.greeting"' "$applet/metadata.json" > /dev/null
out=$(kpackagetool6 --type Plasma/Applet --show com.stiloria.greeting)
grep -q "Path *: $applet/" <<< "$out"
# And Plasma must load it. plasmawindowed runs it off screen, as nobody, for 10
# seconds: any message about its files (an import Plasma dropped, a property
# it renamed) fails the build, as does plasmawindowed quitting early.
check_widget() {
    local id=$1 log=/tmp/$1.log home status=0
    home=$(mktemp -d)
    chown nobody: "$home"
    as_user env HOME="$home" XDG_RUNTIME_DIR="$home" LANG=C.UTF-8 QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 \
        dbus-run-session -- timeout 10 plasmawindowed "$id" > "$log" 2>&1 || status=$?
    # Services D-Bus started for it outlive the session.
    pkill -u nobody || true
    if [[ $status != 124 ]] || grep -E "plasmoids/$id|error when loading applet" "$log"; then
        cat "$log"
        echo "$id didn't load (plasmawindowed: $status, 124 means it ran)" >&2
        exit 1
    fi
}
check_widget com.stiloria.greeting

### Stiloria Ring: a second look beside Porcelain
# Near-black, cool gray text, no accent, and one thin ring. Nothing uses it
# until someone picks it: `stiloria-look ring` for an account's desktop and
# lock screen, `sudo stiloria-look system ring` for the login and boot screens
# (added above). It is the global theme com.stiloria.ring.desktop, with the
# color scheme StiloriaRing (tools/make_colors.py), Porcelain's Plasma style,
# which draws from the scheme, and its icons for now, plus three wallpapers
# (tools/make_ring_art.py), the ring on the desktop (the widget
# com.stiloria.ring) and Konsole colors.
ring=/usr/share/plasma/look-and-feel/com.stiloria.ring.desktop
jq -e '.KPlugin.Id == "com.stiloria.ring.desktop"' "$ring/metadata.json" > /dev/null
for file in "$ring"/contents/{defaults,splash/Splash.qml,layouts/org.kde.plasma.desktop-layout.js,previews/preview.png} \
    /usr/share/color-schemes/StiloriaRing.colors /usr/share/konsole/StiloriaRing.{profile,colorscheme} \
    /usr/share/icons/hicolor/scalable/apps/stiloria-ring.svg \
    /usr/share/wallpapers/Stiloria-{Void,Ring}/contents/images/3840x2160.png \
    /usr/share/wallpapers/Stiloria-Eclipse/contents/images/3840x2160.jpg; do
    test -f "$file"
done
for line in ColorScheme=StiloriaRing name=stiloria Theme=Stiloria-Dark Theme=com.stiloria.ring.desktop; do
    grep -qx "$line" "$ring/contents/defaults"
done
jq -e '.KPlugin.Id == "com.stiloria.ring"' /usr/share/plasma/plasmoids/com.stiloria.ring/metadata.json > /dev/null
check_widget com.stiloria.ring
# What the switch calls; the login screen it changes is plasmalogin's.
for command in stiloria-look plasma-apply-lookandfeel kreadconfig6 kwriteconfig6 rpm-ostree; do
    command -v "$command" > /dev/null
done
bash -n /usr/bin/stiloria-look
test -f /usr/lib/plasmalogin/defaults.conf

### Existing accounts: stiloria-user-setup
# It talks to Plasma with Qt 6's qdbus-qt6. Plain qdbus is Qt 4's (Fedora's
# qt package), which Bazzite could drop at any time; fail if a step uses it.
command -v qdbus-qt6
test -z "$(grep -nE '(^|[[:space:]])qdbus[[:space:]]' /usr/libexec/stiloria-user-setup)"
# Each account remembers only the last step it ran, so a missing number would
# be skipped for good by every account past it: the steps must be 1, 2, 3, …
steps=$(grep -oP '^if \(\(done_steps < \K[0-9]+(?=\)\); then$)' /usr/libexec/stiloria-user-setup)
if [[ $steps != "$(seq "$(wc -l <<< "$steps")")" ]]; then
    echo "stiloria-user-setup's steps aren't numbered 1, 2, 3, … with none missing: ${steps//$'\n'/, }" >&2
    exit 1
fi

### Achilles, Stiloria's desktop assistant (see "Achilles" in the README)
# The workflow's achilles job builds it from the private mslanden/achilles, at
# the commit in achilles.ref, on the Fedora release Bazzite is built on, and
# hands over only the binary and its icon. Pull requests that can't read the
# deploy key (from forks, or Dependabot) build without it, and
# achilles/skipped says so.
if [[ -f /ctx/achilles/skipped ]]; then
    echo "Building without Achilles: $(< /ctx/achilles/skipped)"
elif [[ ! -f /ctx/achilles/achilles ]]; then
    echo "achilles/ has no Achilles binary: see \"Achilles\" in the README" >&2
    exit 1
else
    install -Dm755 /ctx/achilles/achilles /usr/bin/achilles
    ln -s achilles /usr/bin/stiloria
    # Its icon, the Shield of Achilles: in full from 48px up, and simpler at
    # 16-32px, where the full shield's waves blur.
    install -Dm644 /ctx/achilles/com.stiloria.desktop.png /usr/share/icons/hicolor/256x256/apps/com.stiloria.desktop.png
    install -Dm644 /ctx/achilles/com.stiloria.desktop.svg /usr/share/icons/hicolor/scalable/apps/com.stiloria.desktop.svg
    for size in 16 22 24 32; do
        install -Dm644 "/ctx/achilles/com.stiloria.desktop-$size.png" "/usr/share/icons/hicolor/${size}x${size}/apps/com.stiloria.desktop.png"
    done
    # GTK trusts hicolor's icon cache unless it is older than the theme folder,
    # and on an installed system every file has the same timestamp, so the
    # cache must list the icon. RPM triggers refresh it; nothing does here.
    gtk-update-icon-cache -f /usr/share/icons/hicolor
    grep -q com.stiloria.desktop /usr/share/icons/hicolor/icon-theme.cache

    cat > /usr/share/applications/com.stiloria.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Achilles
Comment=Achilles desktop assistant
Exec=achilles
Icon=com.stiloria.desktop
Terminal=false
Categories=Utility;
StartupWMClass=achilles
EOF
    # Start at login without a window, so push-to-talk works right away. Builds
    # of Achilles from before --hidden ignore it and open their window. Only in
    # Plasma: in Game Mode a window would cover Steam.
    cat > /etc/xdg/autostart/achilles.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Achilles
Comment=Starts Achilles in the background, for push-to-talk
Exec=achilles --hidden
Icon=com.stiloria.desktop
Terminal=false
OnlyShowIn=KDE;
EOF
    desktop-file-validate /usr/share/applications/com.stiloria.desktop /etc/xdg/autostart/achilles.desktop

    # Achilles was linked against plain Fedora's libraries, not this image's:
    # fail if Bazzite lacks one, or has an older one than it needs.
    ldd /usr/bin/achilles > /tmp/achilles-libs 2>&1
    if grep 'not found' /tmp/achilles-libs; then
        echo "Achilles needs libraries this image lacks (above)" >&2
        exit 1
    fi
    # And it must run. With no Achilles running, a push-to-talk press says so
    # and exits 1; that loads every library it links, without a display.
    status=0
    out=$(XDG_RUNTIME_DIR="$(mktemp -d)" timeout 60 achilles voice start 2>&1) || status=$?
    echo "$out"
    test "$status" = 1
    grep -q "Achilles isn't running" <<< "$out"

    # Its notch, the bar at the top of the screen that offers actions for the
    # page open in the browser, is a layer-shell window: Achilles loads
    # gtk-layer-shell for it when its browser extension first connects,
    # rather than linking it, so the ldd check above can't see it.
    dnf5 install -y gtk-layer-shell
    test -f /usr/lib64/libgtk-layer-shell.so.0

    # app_preview (Achilles opening and testing the web apps it builds) and
    # pdf_render drive Chromium through chromedriver inside Achilles' sandbox,
    # which sees only /usr, so Flatpak browsers can't stand in. The headless
    # build is enough, and smaller than the full browser: about 270 MB with
    # chromium-common. Achilles finds headless_shell itself. pdf_render also
    # makes page previews with Pillow and poppler's pdfinfo and pdftoppm,
    # which Bazzite has today; named here so they stay.
    dnf5 install -y --setopt=install_weak_deps=False chromium-headless chromedriver python3-pillow poppler-utils
    test -x /usr/lib64/chromium-browser/headless_shell
    chromedriver --version
    python3 -c 'import PIL'
    test -x /usr/bin/pdfinfo && test -x /usr/bin/pdftoppm
    if ldd /usr/lib64/chromium-browser/headless_shell /usr/bin/chromedriver | grep 'not found'; then
        echo "Chromium for Achilles needs libraries this image lacks (above)" >&2
        exit 1
    fi
fi
