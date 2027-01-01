# Phantom Shift

A red, black, and cream desktop theme inspired by Persona 5 for Hyprland on CachyOS. The public edition includes the After Hours wallpaper, the Night Express animation, an optional Quickshell topbar, and the Kitty color palette.

[![Phantom Shift showcase preview](media/showcase-preview.jpg)](https://cdn.jsdelivr.net/gh/Kiritocroft/phantom-shift@542f9e16363d20da07e89dc13e605159bcec6f95/media/phantom-encore.mp4)

[Watch Phantom Encore (40 seconds, 1080p)](https://cdn.jsdelivr.net/gh/Kiritocroft/phantom-shift@542f9e16363d20da07e89dc13e605159bcec6f95/media/phantom-encore.mp4) · [Download MP4](https://raw.githubusercontent.com/Kiritocroft/phantom-shift/main/media/phantom-encore.mp4)

The showcase combines demo desktop recordings with staged boot, login, lock-screen, and T3 Code scenes. The timings are from one warm launch run on the demo machine and measure how long Hyprland took to see each new window.

## Apply the theme

- Select [After Hours](media/after-hours.jpg) in your wallpaper picker.
- Merge the colors from [kitty/kitty.conf](kitty/kitty.conf) into your Kitty configuration after backing up your current settings.
- For the optional panel, use a recent Quickshell build with Hyprland, UPower, MPRIS, and Qt Multimedia support. Activity and idle features also use Python 3, PipeWire, and power-profiles-daemon. With Quickshell running inside your Hyprland session, preview the panel from this checkout with `qs -p "$PWD/topbar/shell.qml"`.
- To start the panel with your graphical session, copy the contents of `topbar` to a new `~/.config/quickshell/phantom-topbar` directory. Place `phantom-topbar.service` in `~/.config/systemd/user/`, then enable it with your usual systemd user workflow. Edit `phantom-open` if your app desktop IDs differ.

The panel can show activity and usage from a local T3 Code installation. Those features need compatible local T3 Code data and its CLI. The desktop animation runs on empty workspaces while on AC power. A guarded idle script requests bounded ZRAM reclaim for the panel.

This is a theme and optional panel, with no system installer. The showcase depicts other pieces of the original setup, including the Caelestia dashboard and dual-boot menu.
