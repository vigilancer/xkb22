# Switch to any keylayout with any hotkey in macos. Today!

## What is it

Think of it as {`Karabiner`/`Hammerspoon` for key mapping} and {`im-select`/`issw` for changing keylayouts}, but in one native macos app.

It is simple. It is small. It is easy to audit. You build it yourself.

It just listens for hotkeys and changes layouts, that's it.

## Rationale

Because it makes switching keylayouts with hotkeys *blazingly fast*.

I have a custom keyboard with lots of shortcuts that are powered by Hammerspoon.
While this works for one-shot shortcuts, switching keylayouts by spawning a shell command on a key press has a small but noticeable delay.
I change languages often while typing fast, and the delay feels... well, unbearable.

Hence this 'lil fella.

## Quick start

```sh
git clone https://github.com/vigilancer/xkb22.git
cd xkb22
make
make install
open ~/Applications/Xkb22.app
```

On macOS:
1. Open `System Settings -> Privacy & Security -> Input Monitoring`
2. Enable `Xkb22`
3. Reopen `~/Applications/Xkb22.app`

## Gotcha

Well, gotcha.

My hotkeys and layouts are hardcoded and most definitely will not work for you.
Modify `main.m` (see below) to make them yours. Use `xkb22cli installed` (see below-er) to list your keylayouts.

## Details you should know

You kinda have to build it yourself. The good news: it is just `make`.

It has no menus or config. To change layouts or hotkeys, edit the source and rebuild.

Apps on macOS need a code signature, and every time you rebuild you have to re-enable the `Input Monitoring` permission for the app.

Before `make install` again, quit the running app:

```sh
killall Xkb22
```

Sounds tedious but you will not be doing this often once you settle on specific layouts and hotkeys that work for you.

## How to change layouts or hotkeys

Edit `main.m`.

Changing a keylayout is straightforward.
To change a hotkey, ask your go-to agent. It should be able to figure out the correct syntax.

## xkb22cli

`Xkb22.app` includes a simple tool to retrieve info about keylayouts. It is here so you do not depend on any external tools, and it is not required for the main app to work.
`make install` will create symlink `/usr/local/bin/xkb22cli` which hopefully adds it into your PATH.

```sh
↪ xkb22cli -h
usage: xkb22cli              print the current keyboard layout id
       xkb22cli installed    enabled keyboard layouts; * marks the current one
       xkb22cli all          every installed input source; + marks ids from installed
       xkb22cli <layout-id>  switch to that layout, enabling it when it is off
```
