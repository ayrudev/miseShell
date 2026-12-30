# miseShell

*Mise en place: everything in its place.*

miseShell is a desktop shell for [Hyprland](https://hypr.land), built with
[Quickshell](https://quickshell.org). It puts a frame around your screen, and everything has its
place in it. The launcher, your music, notifications, even the lock screen: they slide out when you
need them, and tuck away when you don't.

Pick a wallpaper, and all of it changes color to match.

![Changing the wallpaper, and the colors with it](screenshots/wallpapers.webp)

## Features

**Everyday things**
- Bar with workspaces, the current song, clock, network, volume and battery
- Launcher that also calculates and converts currencies
- Clipboard history, emojis and text faces
- Notifications grouped by app and person, and do not disturb
- Workspace overview where you can drag windows around
- Calendar with the weather, a media player and volume per app
- Quick settings for Wi-Fi, Bluetooth, VPN, brightness and night light
- Battery details, power profiles and keeping the laptop awake

**Tools**
- Screenshots you can draw on and pick colors from
- Screen recording with sound
- Sending and receiving files with [LocalSend](https://localsend.org), without the app

**Security**
- Lock screen
- Windows for the GPG and SSH PIN and for admin passwords
- An icon while an app uses the microphone or camera
- A reminder when the YubiKey is waiting for a touch

## Screenshots

![Locking and unlocking](screenshots/lock.webp)

![All workspaces with their windows](screenshots/workspaces.jpg)

| Launcher | Clipboard | Media |
| --- | --- | --- |
| ![Launcher](screenshots/launcher.jpg) | ![Clipboard](screenshots/clipboard.jpg) | ![Media](screenshots/media.webp) |

| Quick settings | Calendar | Notifications |
| --- | --- | --- |
| ![Quick settings](screenshots/quick.jpg) | ![Calendar](screenshots/calendar.jpg) | ![Notifications](screenshots/notification.webp) |

| LocalSend | Emojis | Power menu |
| --- | --- | --- |
| ![LocalSend](screenshots/localsend.webp) | ![Emojis](screenshots/emoji.jpg) | ![Power menu](screenshots/power.jpg) |

Taking a screenshot and drawing on it:

![Taking a screenshot and drawing on it](screenshots/screenshot.webp)

Recording a part of the screen, the time shows in the bar:

![Recording a part of the screen](screenshots/recording.webp)

<details>
<summary>More</summary>

| Wi-Fi | Bluetooth | VPN |
| --- | --- | --- |
| ![Wi-Fi](screenshots/wifi.jpg) | ![Bluetooth](screenshots/bluetooth.jpg) | ![VPN](screenshots/vpn.jpg) |

| Volume | Battery |
| --- | --- |
| ![Volume](screenshots/volume.jpg) | ![Battery](screenshots/battery.jpg) |

</details>

## Installing

It works on any distro with systemd, I've used it on Arch and NixOS. Steps 1 to 4 are needed, the
rest is optional.

### 1. The packages

**Needed**, or the shell doesn't work or look right:

| What | Why |
| --- | --- |
| Hyprland, Quickshell | It runs on them |
| `matugen`, `awww` | The wallpaper and the colors. Without them it's always dark with blue |
| Fira Code, Papirus | The font and the app icons |
| PipeWire, WirePlumber | The volume |

**Optional**, you only miss that one part without them:

| Part | Needs |
| --- | --- |
| Wi-Fi | NetworkManager |
| VPN | NetworkManager, with the VPN already imported: `nmcli connection import type wireguard file <file>` |
| Bluetooth | BlueZ, Python with PyGObject for pairing |
| Battery | UPower, and `tlp-pd` or power-profiles-daemon for the power profiles |
| Brightness, night light | `brightnessctl`, `hyprsunset` |
| Clipboard | `cliphist`, `wl-clipboard` |
| Emojis and text faces | `noto-fonts-emoji`, `ttf-droid`, `wl-clipboard`, and `wtype` to type them for you |
| Media | `curl` for the covers, `cava` for the slider that follows the music |
| Weather, currencies | `curl` |
| Wallpaper switcher | `ffmpeg` for small previews, or it loads slower |
| Opening terminal apps, like btop, from the launcher | `xdg-terminal-exec` and any terminal, or `kitty` |
| Screenshots | `grim`, `wl-clipboard` |
| Screen recording | `gpu-screen-recorder`, `libnotify`, `xdg-user-dirs` |
| LocalSend | Python with PyGObject, `openssl`, `wl-clipboard`, `libnotify`, `xdg-user-dirs`, a file picker from `xdg-desktop-portal`, and port 53317 (TCP and UDP) open in the firewall |
| Low battery warning | `libnotify` |
| Camera icon | Python |
| Fingerprint | `fprintd`, and on NixOS also the PAM service in `setup/nixos.nix` |
| PIN window, YubiKey reminder | GnuPG, Python, and `pinentry-gnome3` for when the shell isn't running |
| Admin passwords | `polkit` |

On **Arch**, all of them are in the normal repos. What's needed:

```sh
sudo pacman -S --needed hyprland quickshell matugen awww ttf-fira-code papirus-icon-theme \
  pipewire-pulse wireplumber
```

And the optional ones, leave out what you don't want:

```sh
sudo pacman -S --needed networkmanager bluez upower power-profiles-daemon brightnessctl \
  hyprsunset hyprshutdown cliphist wl-clipboard wtype noto-fonts-emoji ttf-droid cava ffmpeg \
  grim gpu-screen-recorder libnotify xdg-utils xdg-user-dirs python-gobject \
  xdg-terminal-exec kitty
sudo systemctl enable --now NetworkManager bluetooth
```

With `tlp`, use `tlp-pd` instead of `power-profiles-daemon`.

On **NixOS**, copy [setup/nixos.nix](setup/nixos.nix) next to your configuration and add it to
`imports`. The needed parts come first in there, so you can delete what you don't want. The text
faces also need the Droid Sans Fallback font, my
[nix-config](https://github.com/ayrudev/nix-config/blob/main/modules/desktop/fonts.nix) shows how.

### 2. The shell

```sh
git clone https://github.com/ayrudev/miseShell ~/.config/quickshell
```

For the last release instead of the newest changes, add `--branch v1.0.0` to the clone command.

### 3. The colors

They come from matugen. Add this to `~/.config/matugen/config.toml`, or make that file if you don't
have it yet:

```toml
[config.wallpaper]
set = true
command = "awww img {{ image }}"

[templates.quickshell]
input_path = "~/.config/quickshell/setup/colors.json"
output_path = "~/.config/quickshell/colors.json"
```

My [dotfiles](https://github.com/ayrudev/.dotfiles/tree/main/matugen/.config/matugen) have more
templates, for Kitty, Neovim, Hyprland and others.

### 4. Start it

Put some pictures in `~/Pictures/wallpapers`, then log in to Hyprland and run:

```sh
awww-daemon &
matugen image -m dark --prefer saturation ~/Pictures/wallpapers/<picture>
quickshell
```

To start it with Hyprland, add this to `hyprland.lua`. It also sets all the [shortcuts](#shortcuts),
so look through [setup/hyprland.lua](setup/hyprland.lua) for ones you already use:

```lua
dofile(os.getenv("HOME") .. "/.config/quickshell/setup/hyprland.lua")
```

The screen doesn't lock by itself. For that, use `hypridle` with
`lock_cmd = quickshell ipc call lock lock`.

Don't start another notification daemon or polkit agent, like `mako` or `hyprpolkitagent`. The shell
does both.

### 5. The PIN window (optional)

For the GPG and SSH PIN, add this to `~/.gnupg/gpg-agent.conf`, with your own folder, and run
`gpgconf --reload gpg-agent`:

```
pinentry-program /home/<you>/.config/quickshell/pinentry/miseshell-pinentry
```

### Updating

```sh
git -C ~/.config/quickshell pull
```

It reloads by itself. If you installed a release, switch to the next one instead:

```sh
cd ~/.config/quickshell && git fetch --tags && git checkout <version>
```

## Shortcuts

These are the ones from [setup/hyprland.lua](setup/hyprland.lua). Each one runs `quickshell ipc call`
with the command:

| Keys | Opens | IPC Call |
| --- | --- | --- |
| Super + A | Launcher | `launcher toggle` |
| Super + V | Clipboard | `clipboard toggle` |
| Super + Shift + E | Emojis | `emojis toggle` |
| Super + W | Wallpapers, Tab switches dark and light | `wallpapers toggle` |
| Super + Tab | Workspace overview | `workspaces toggle` |
| Super + Shift + N | Notifications | `notifications toggle` |
| Super + Shift + W | Wi-Fi | `quickSettings wifi` |
| Super + Shift + B | Bluetooth | `quickSettings bluetooth` |
| Super + Shift + X | Screenshot | `screenshot toggle` |
| Super + Shift + R | Screen recording | `screenshot record` |
| Super + N | Night light | `nightLight toggle` |
| Super + F12 | Keep awake | `keepAwake toggle` |
| Super + L | Lock screen | `lock lock` |
| Super + Esc | Power menu | `power toggle` |

With the mouse:
- Scroll on the volume or the quick settings to change the volume or brightness.
- Right click the volume to mute, the song to pause, or a workspace for the overview.
- Click the top right corner of the screen for the notifications, and hover the bottom right one
  for the tray.

## Credits

- Icons from [Phosphor](https://phosphoricons.com) (MIT)
- The [LocalSend](https://localsend.org) logo (Apache 2.0), traced by [Simple Icons](https://simpleicons.org).
  I split it in two to animate it.
- Emoji names from [Unicode](https://cldr.unicode.org)
- The notification sound is from KDE's [Ocean](https://invent.kde.org/plasma/ocean-sound-theme) sounds,
  by Guilherme Marçal Silva (CC BY-SA 4.0)
- Weather from [Open-Meteo](https://open-meteo.com) (CC BY 4.0)
- Exchange rates from the [European Central Bank](https://www.ecb.europa.eu)

Their licenses are in `licenses/`. miseShell itself is under the [MIT license](LICENSE).
