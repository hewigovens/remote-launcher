<img src="Resources/AppIcon.png" alt="Remote Launcher icon" width="112" align="right">

# Remote Launcher

A native macOS launcher for High Performance Screen Sharing. Keep several remote
Macs side by side, connect with one click, and bring the same viewer forward the
next time—even after restarting the launcher.

- Search your saved Macs and choose **Connect** or **Show**.
- Request one or two virtual displays per connection.
- Identify Macs with automatic hardware icons or a manual Mac type choice.
- Open the machine list from the Dock or menu bar.
- Keep settings locally while Screen Sharing handles passwords and Keychain access.

## Requirements

Both Macs need Apple silicon and macOS Sonoma 14 or later. Enable Screen Sharing
or Remote Management on each remote Mac and grant access to the account you use.
The Macs must be able to communicate over UDP ports 5900–5902; a fast wired
network is recommended. See [Apple's High Performance requirements](https://support.apple.com/guide/remote-desktop/use-high-performance-screen-sharing-apdf8e09f5a9/mac).

## Installation

### Homebrew

```sh
brew install --cask hewigovens/tap/remote-launcher
```

To update an existing installation:

```sh
brew upgrade --cask hewigovens/tap/remote-launcher
```

### Download

1. Download the Apple silicon ZIP from [GitHub Releases](https://github.com/hewigovens/remote-launcher/releases/latest).
2. Extract the ZIP and move **Remote Launcher.app** to **Applications**.
3. Open **Remote Launcher** from Applications.

## Get started

Click **+** and choose a service under **Nearby Macs** to save it with one
virtual display. The list skips this Mac and Macs you’ve already saved.
Adding a Mac doesn’t start a connection. Check the address before
adding it, since other VNC servers can also advertise via Bonjour.

To add a Mac manually and connect:

1. Choose **+ > Add Manually…** (⌘N) and enter a name and host name or IP address. Enter the
   port separately and omit `vnc://`. A username is optional. Link-local IPv6
   addresses may include an interface, such as `fe80::1%en0`.
2. Choose one or two virtual displays and save.
3. Hover over or select a row to reveal **Connect** and the **…** menu. Click
   **Connect** or double-click the Mac, then authenticate in Screen Sharing.
4. A green dot means only that the Mac’s viewer window is open. The window
   can be open before authentication or when no stream is active. Hover over or
   select that row and click **Show** to bring the viewer forward. Use **…** or
   right-click the row to edit or remove the saved entry. **Edit > Undo**
   restores a removed Mac.

High Performance is the launch default. The footer appears only during a search
or while viewer windows are open. It shows how many saved Macs match the search
and, when applicable, how many viewer windows are open. Screen Sharing handles
authentication and streaming. Quitting the launcher or removing a saved entry
leaves Screen Sharing running.

The menu bar lists your saved Macs. Select a Mac to connect or bring its existing
viewer forward, or choose **Open Remote Launcher** to show the main window.

Open **Remote Launcher > Settings…** (⌘,) to turn **Show in Dock** or
**Show in menu bar** on or off; one of them always stays on. The menu bar item
also has a **Show in Dock** switch. Your choices are saved between launches.
Closing the main window leaves the app running.

**Use Shared Clipboard** is on by default for new viewers. Screen Sharing can
share copied items in both directions. Turn it off in Remote Launcher settings
before connecting if you want to keep your clipboard separate. For an open
viewer, use **Edit > Use Shared Clipboard** in Screen Sharing.

**Use Dynamic Resolution** is on by default for new viewers with one virtual
display. Screen Sharing adjusts the remote resolution as you resize the window.
Turn it off before connecting to keep the resolution fixed. This setting leaves
open viewers and two-display connections unchanged.

**Use Scaling** is on by default for new viewers. It fits the remote screen
to the window without changing the remote resolution. Dynamic Resolution
takes priority for a single display when enabled. Turn both settings off
to view the remote screen at full size.

| Shortcut | Action |
| --- | --- |
| ⌘N | Add a Mac |
| ↑ / ↓ | Select a Mac |
| Return or ⌘Return | Connect or show the selected Mac |
| ⌘I | Edit the selected Mac |
| ⌘Z | Undo removing a Mac |

Commands are also available in the File and Connection menus.

### Machine icons

**Mac type: Automatic** detects the hardware model of a saved Mac on the local
network and shows a MacBook, Mac mini, Mac Studio, iMac, or Mac Pro icon.
Last-known models are saved so icons remain available offline.

Allow Local Network access if macOS requests it for Nearby Macs and automatic icons. Discovery
requires no SSH or password. If discovery is unavailable across a VPN/subnet, or
a model is unknown, choose **Mac type** in the editor to set an icon manually.
Automatic falls back to a generic Mac icon.

## Local data

Saved Macs, preferences, and viewer records are stored locally in:

```text
~/Library/Application Support/dev.hewig.ScreenSharingLauncher/
```

Passwords are never stored by the launcher. Screen Sharing manages authentication
and Keychain access. Invalid machine files are preserved and reported instead of
being overwritten.

## Connection limits

- Connections opened outside the launcher are not adopted.
- Host aliases are separate endpoints; choose one canonical address per Mac.
- Quit a Mac's viewer before reconnecting with changed connection settings.
- Multiple outgoing viewers do not bypass a remote Mac's limit on incoming High
  Performance sessions.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for source builds, tests, implementation
notes, signing, packaging, and release verification.
