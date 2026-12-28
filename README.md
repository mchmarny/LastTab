# LastTab

[![build](https://github.com/mchmarny/LastTab/actions/workflows/build.yml/badge.svg)](https://github.com/mchmarny/LastTab/actions/workflows/build.yml)

Keeps the Safari window open when I press ⌘W on the last tab, and shows the Start Page instead.

## The problem

When I use ⌘W on the last tab, Safari simply closes the window. I want it to close that tab and leave me with whatever a new tab looks like (Favorites, iCloud Tabs, etc.).

I did not find a good way to do this with what is already out there:

- **Safari extension:** I found no supported way for one to take over ⌘W. It can only react after the tab is closed, and by then the window is going away.
- **Hammerspoon:** it would work, but it is a general scripting tool with broad access to the Mac. Too much exposure for one shortcut.

## What this does

LastTab is a small Swift app that does one thing. It handles ⌘W, only while Safari is in front:

| ⌘W in Safari with | Result |
|---|---|
| Several tabs | Closes the current tab |
| One tab | Shows the Start Page, the window stays open |
| A window without tabs | Closes that window |

⇧⌘W and the red button still close the window.

There is no network code and no config file. Each ⌘W runs one fixed AppleScript, compiled into the app. For the last tab, it sets the URL to `favorites://`. The only permission it should need is to control Safari. All of the code is in `main.swift`, short enough to read before you run it. `Info.plist` and `build.sh` are the rest.

## Build and run

You need an Apple silicon Mac on macOS 13 or later and Apple's Command Line Tools (`xcode-select --install`).

```bash
./build.sh && open LastTab.app
```

Press ⌘W in Safari and allow LastTab to control it.

- **Start at login:** add `LastTab.app` in System Settings > General > Login Items.
- **Quit:** `killall LastTab`. There is no Dock or menu bar icon.
- **After a rebuild:** macOS may ask for the Safari permission again, because the app is signed locally.

## Limitations

- It does not really close the last tab, just changes what it shows. The old page may still be in Back history, and ⇧⌘T will not reopen it.
- ⌘W may close a pinned tab.
- I am not aware of any Apple documentation for `favorites://`, so a Safari update could break this.

## Troubleshooting

- **⌘W beeps or does nothing:** check that LastTab can control Safari in System Settings > Privacy & Security > Automation.
- **Reset the permission:** `tccutil reset AppleEvents com.github.mchmarny.lasttab`
- **See errors:** `log show --last 10m --predicate 'process == "LastTab"'`

## Uninstall

Run `killall LastTab`, remove it from Login Items and delete this folder.

## License

[Apache 2.0](LICENSE)
