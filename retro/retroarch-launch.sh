#!/bin/bash
# Started from ~/.bash_profile on tty1: runs ES-DE (kiosk via cage) on the TV whenever HDMI is connected.
# retro-idle.service stops everything after 30 min without input; any button press brings it back.
export XDG_RUNTIME_DIR="/run/user/$(id -u)"
export SDL_VIDEO_WAYLAND_ALLOW_LIBDECOR=0 LIBDECOR_PLUGIN_DIR=/nonexistent MESA_GL_VERSION_OVERRIDE=3.3 MESA_GLSL_VERSION_OVERRIDE=330
systemctl --user start retro-idle.service retro-web.service 2>/dev/null
while true; do
  until grep -qx connected /sys/class/drm/card*-HDMI-A-*/status 2>/dev/null && [ ! -e /tmp/retro-sleep ] && [ ! -e /tmp/retro-hold ]; do sleep 2; done
  systemctl --user start pipewire pipewire-pulse wireplumber 2>/dev/null
  cage -s -- sh -c "wlr-randr --output HDMI-A-1 --mode 1920x1080@60 2>/dev/null; exec \$HOME/Applications/ES-DE.AppImage" >/tmp/es-de.log 2>&1
  sleep 2
done
