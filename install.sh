#!/bin/sh

HOSTNAME="$(hostname -s)"
RCD="/etc/rc.conf.d"
PYTHON_PREFIX="py312"
PACKAGES="\
  alacritty \
  ario \
  audacious-plugins \
  audacity \
  automount \
  ccache \
  debootstrap \
  drm-latest-kmod \
  dunst \
  evince-lite \
  fd-find \
  firefox \
  fish \
  gajim \
  geeqie \
  gimp \
  git-lite \
  gohugo \
  grim \
  hs-pandoc \
  iwmbt-firmware \
  jack_umidi \
  keepassxc \
  libreoffice \
  liferea \
  linux-rl9 \
  llvm \
  mpv \
  neovim \
  nmap \
  npm \
  pkg-provides \
  ${PYTHON_PREFIX}-ipython \
  ${PYTHON_PREFIX}-weasyprint \
  portclippy \
  portfmt \
  pv \
  python \
  qjackctl \
  ripgrep \
  rsync \
  rtorrent \
  ruff \
  rust \
  rust-analyzer \
  rustup-init \
  slim \
  slurp \
  sway \
  swayidle \
  swaylock \
  swtpm \
  syncthing \
  thunderbird \
  tmux \
  unclutter \
  virtual_oss_bluetooth \
  waybar \
  webcamd \
  wl-clipboard \
  wmctrl-fork \
  wofi \
  xorg \
  zenity \
"

cat <<EOF >/usr/local/etc/pkg/repos/FreeBSD.conf
FreeBSD-ports: { url: "pkg+https://pkg.FreeBSD.org/\${ABI}/latest" }
FreeBSD-ports-kmods: { url: "pkg+https://pkg.FreeBSD.org/\${ABI}/kmods_latest_\${VERSION_MINOR}" }
FreeBSD-base: {
  url: "pkg+https://pkg.FreeBSD.org/\${ABI}/base_release_\${VERSION_MINOR}",
  enabled: yes
}
EOF

pkg install -y ${PACKAGES}

pw group mod realtime -m meka
pw group mod video -m meka
pw group mod webcamd -m meka

echo 'dbus_enable="YES"' >${RCD}/dbus
echo 'kld_list="amdgpu amdtemp mac_do mac_priority"' >${RCD}/kld
echo 'syncthing_enable="YES"' >${RCD}/syncthing
echo 'syncthing_user="meka"' >>${RCD}/syncthing
echo 'seatd_enable="YES"' >>${RCD}/seatd
echo 'pf_enable="YES"' >${RCD}/pf
echo 'pflog_enable="YES"' >${RCD}/pflog
echo 'webcamd_enable="YES"' >${RCD}/webcamd

cat <<EOF >/etc/sysctl.conf
#
#  This file is read when going to multi-user and its contents piped thru
#  ``sysctl'' to adjust kernel values.  ``man 5 sysctl.conf'' for details.
#

# Uncomment this to prevent users from seeing information about processes that
# are being run under another UID.
#security.bsd.see_other_uids=0
security.bsd.see_other_uids=0
security.bsd.see_other_gids=0
security.bsd.see_jail_proc=0
security.bsd.unprivileged_read_msgbuf=0
security.bsd.unprivileged_proc_debug=0
kern.randompid=1
vfs.zfs.vdev.min_auto_ashift=12

EOF
echo 'security.mac.do.rules=gid=0:any' >>/etc/sysctl.conf
echo 'net.pf.filter_local=1' >>/etc/sysctl.conf
echo 'kern.coredump=0' >>/etc/sysctl.conf

if [ "${HOSTNAME}" = "hal9000" ]; then
  echo 'kern.timecounter.alloweddeviation=0' >>/etc/sysctl.conf
  echo 'hw.usb.uaudio.buffer_ms=1' >>/etc/sysctl.conf
  echo 'virtual_oss_enable="YES"' >${RCD}/virtual_oss
  echo 'virtual_oss_dsp="-S -i 8 -C 32 -c 32 -r 48000 -b 32 -s 4ms -f /dev/dsp5 -c 2 -d dsp -t dsp.ctl"' >>${RCD}/virtual_oss
elif [ "${HOSTNAME}" = "tuxedo" ]; then
  echo 'hw.acpi.lid_switch_state=S5' >>/etc/sysctl.conf
fi

echo -e "#!/bin/sh\n\n/compat/ubuntu/usr/bin/slack --no-sandbox --no-zygote --enable-crashpad $@" >/usr/local/bin/slack
chmod +x /usr/local/bin/slack

echo -e "#!/bin/sh\n\n/compat/ubuntu/opt/viber/Viber --no-sandbox --no-zygote --enable-crashpad $@" >/usr/local/bin/viber
chmod +x /usr/local/bin/viber

# echo -e "#!/bin/sh\n\n/compat/ubuntu/opt/zoom/ZoomLauncher --no-sandbox --no-zygote --enable-crashpad $@" >/usr/local/bin/zoom
# chmod +x /usr/local/bin/zoom

cat <<EOF >/usr/local/bin/discord
#!/bin/sh

# Kill leftover Discord processes that block startup
pkill -f 'discord/app-' 2>/dev/null
sleep 1
# Wipe volatile caches (corrupt easily under the linuxulator -> stuck on
# "Starting..."). Login and settings live in Local Storage/Cookies and are
# kept.
cfg=${XDG_CONFIG_HOME:-$HOME/.config}/discord
rm -rf "$cfg/Cache" "$cfg/Code Cache" "$cfg/GPUCache" "$cfg/Service Worker" \
       "$cfg/DawnGraphiteCache" "$cfg/DawnWebGPUCache"

# Start Discord inside a tmux session so it isn't tied to the launching shell
# (backgrounding it loses the window/handoff and leaves corrupt state behind).
if tmux has-session -t discord 2>/dev/null; then
    tmux attach -t discord
fi
tmux new-session -d -s discord "/compat/linux/usr/bin/discord --no-sandbox --no-zygote"
echo "Discord starting in tmux session 'discord'."
echo "Attach to its log with: tmux attach -t discord"
EOF
chmod +x /usr/local/bin/discord

echo "There are few things to set up in the GUI:"
echo "  - firefox: set media.cubeb.backend=oss in about:config"
