# ssh-desktop

Open a Linux, OpenBSD or FreeBSD desktop over SSH. If you have an SSH login and an X11 window
manager on the remote machine, you can run graphical applications from your
own computer. The screen, keyboard and mouse all use the same SSH connection.
SSH is the only service you need to expose. There’s no separate remote
desktop server to configure or extra port to open.

The app starts a fresh desktop for your account. It uploads [Xsixel], the X server
maintained upstream by XLibre, to your home directory and runs it for the session.
Choose applications from your window manager’s menu. Logging out of the
window manager or closing the connection ends that desktop.

![The ssh-desktop connection form opens a Window Maker session over SSH.](docs/media/gui-walkthrough.gif)

[Watch the loopback SSH walkthrough (MP4)](docs/media/gui-walkthrough.mp4?raw=true).

## Get the app

Choose a package for the computer you’re connecting **from** on the
[releases page](https://github.com/dyne/ssh-desktop/releases/latest).

| Your computer | How to start |
| --- | --- |
| Windows x64 or Arm64 | Run the matching x86_64 or arm64 Setup installer, then open the app from the Start menu. Setup installs for your account. |
| macOS 15 or later | Download the Apple Silicon (`arm64`) or Intel (`x86_64`) zip, unzip it and move the app to Applications. The app is ad-hoc signed and has no Apple notarization. |
| OpenBSD 8.0 amd64 | Install `sdl3 harfbuzz libssh2 zstd` with `pkg_add`, extract the OpenBSD archive and run `./bin/ssh-desktop`. |
| FreeBSD 14.4 amd64 | Install `sdl3 sdl3_ttf libssh2 zstd` with `pkg install`, extract the FreeBSD archive and run `./bin/ssh-desktop`. |
| Linux x86-64 | Extract the [Linux archive](docs/linux-delivery.md) and run `./ssh-desktop/bin/ssh-desktop`. |

Every release client carries the same six compressed [Xsixel] servers. After SSH
authentication it detects the remote OS and CPU and uploads the matching binary.

| Remote OS | Supported CPUs |
| --- | --- |
| Linux | x86-64, AArch64, ARM hard-float (ARMv7), RISC-V 64 |
| OpenBSD 8.0 | amd64 |
| FreeBSD 14.4 | amd64 |

## Connect to your first desktop

1. **Check the remote machine.** You need an SSH account and an installed X11
   window manager. Window Maker (`wmaker`) is the default. Openbox also works
   as a foreground window manager. On a minimal Linux install, check for
   `scp`, `xauth`, `xkbcomp`, XKB keyboard data and the X11 `fixed` font.
   [Remote host requirements](docs/ssh.md#embedded-xsixel)
2. **Have your SSH keys ready.** The app reads a private key file for your
   account and looks up the server’s verified host key in your OpenSSH
   `known_hosts` file. An unencrypted OpenSSH Ed25519 key is supported.
   [SSH key and host setup](docs/ssh.md#ssh-keys-and-host-verification)
3. **Open the app and connect.** Enter the host, user and SSH port. Check the
   paths to your private key and `known_hosts`. Leave **Window manager** blank for
   Window Maker, or enter an executable name such as `openbox`. Click **Connect**.

On Linux, BSD, and macOS, run `ssh-desktop` without arguments for the connection
form. Give it a host to open the remote desktop directly:

```sh
ssh-desktop workstation
ssh-desktop alice@workstation --port 2222 --window-manager openbox
```

A bare host uses your local username. The default SSH files are
`~/.ssh/id_ed25519` and `~/.ssh/known_hosts`. Override either with
`--identity FILE` or `--known-hosts FILE`. On macOS, the CLI executable is
`/Applications/ssh-desktop.app/Contents/MacOS/ssh-desktop`.
[Put it on your PATH](docs/build.md#macos).

## How the desktop reaches you

[Xsixel] draws the remote X11 applications into the SSH terminal session and
sends the image to your computer. An ordinary SIXEL terminal can display
standard SIXEL updates. With ssh-desktop, the server automatically negotiates
SIXEL+ for lossless 24-bit colour, scroll updates, local pointer drawing and
live desktop resizing. Frame acknowledgements let it adjust the update rate
to the connection. [SIXEL+ protocol details](docs/vt-host.md#sixel)

## For developers

[Build from source](docs/build.md) on Linux, macOS, OpenBSD, FreeBSD or Windows.
The [decoder reference](docs/decoder-provenance.md) describes the standalone
C library. The [VT host reference](docs/vt-host.md) covers text, graphics and
input. For the test fixtures and live desktop checks, see [reference
captures](docs/reference-capture.md) and [Linux integration tests](docs/linux-workflow.md).

ssh-desktop is free software under the [GNU GPL version 3 or later](LICENSE)
(GPLv3+). See [COPYING](COPYING) for the full license text.

[Xsixel]: https://github.com/X11Libre/xserver/tree/master/hw/xsixel
