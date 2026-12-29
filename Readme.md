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
- Quick settings for Wi-Fi, Bluetooth, VPN, brightness, night light and dark mode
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

| Wi-Fi | Bluetooth |
| --- | --- |
| ![Wi-Fi](screenshots/wifi.jpg) | ![Bluetooth](screenshots/bluetooth.jpg) |

| Volume | Battery |
| --- | --- |
| ![Volume](screenshots/volume.jpg) | ![Battery](screenshots/battery.jpg) |

</details>

## Installing

You need Hyprland, Quickshell, [matugen](https://github.com/InioX/matugen), `awww`, PipeWire, the
Fira Code font and Papirus icons. It works on any distro with systemd, I've used it on Arch and
NixOS. The package names below are from Arch. The rest depends on what you want to use:

<details>
<summary>What each part needs</summary>

| Part | Needs |
| --- | --- |
| Wallpaper switcher | `ffmpeg` |
| Terminal apps in the launcher | `kitty` |
| Wi-Fi | NetworkManager |
| VPN | NetworkManager, with the VPN already imported: `nmcli connection import type wireguard file <file>` |
| Bluetooth | BlueZ, Python with PyGObject |
| Battery | UPower, and `tlp-pd` or power-profiles-daemon |
| Brightness, night light | `brightnessctl`, `hyprsunset` |
| Clipboard | `cliphist`, `wl-clipboard` |
| Emojis and text faces | `noto-fonts-emoji`, `ttf-droid`, `wl-clipboard`, `wtype` |
| Media | `curl` for the covers, `cava` for the slider that follows the music |
| Weather, currencies | `curl` |
| Screenshots | `grim`, `wl-clipboard` |
| Screen recording | `gpu-screen-recorder` |
| LocalSend | Python with PyGObject, `openssl`, `wl-clipboard`, a file picker from `xdg-desktop-portal`, and port 53317 (TCP and UDP) open in the firewall |
| Fingerprint | `fprintd`, and on NixOS also a `miseshell-fingerprint` PAM service, see below |
| Camera icon | Python |
| PIN window, YubiKey reminder | GnuPG, Python, and `pinentry-gnome3` for when the shell isn't running |
| Admin passwords | `polkit`, and no other agent running, like `hyprpolkitagent` |

</details>

1. Clone it:

   ```sh
   git clone https://github.com/ayrudev/miseShell ~/.config/quickshell
   ```

2. Copy the matugen template from my [dotfiles](https://github.com/ayrudev/.dotfiles/tree/main/matugen/.config/matugen):
   `templates/colors.json`, and its part in `config.toml`.
3. Put some pictures in `~/Pictures/wallpapers`, then make the first colors and start it:

   ```sh
   matugen image -m dark --prefer saturation ~/Pictures/wallpapers/<picture>
   quickshell
   ```

4. If you want the PIN window, add this to `~/.gnupg/gpg-agent.conf`, with your own folder, and run
   `gpgconf --reload gpg-agent`:

   ```
   pinentry-program /home/<you>/.config/quickshell/pinentry/miseshell-pinentry
   ```

### NixOS

`pam_fprintd.so` isn't in the usual folder there, so the lock screen needs its own PAM service for
the fingerprint:

```nix
{ config, pkgs, ... }:
{
  services.fprintd.enable = true;
  services.fprintd.enablePam = false; # or a finger also works for sudo and everything else

  security.pam.services.miseshell-fingerprint.text = ''
    auth    required ${config.services.fprintd.package}/lib/security/pam_fprintd.so max-tries=-1 timeout=-1
    account required ${pkgs.linux-pam}/lib/security/pam_permit.so
  '';
}
```

## Shortcuts

The keys are set in Hyprland. Each one runs `quickshell ipc call` with the command, and these are
the ones I use:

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
