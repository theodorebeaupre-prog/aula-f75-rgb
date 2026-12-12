# AULA F75 RGB for macOS

Control every key’s color from Terminal, mirror your screen across the keyboard, or get a red cue for the next key in Monkeytype.

![Illustrated previews of the Ice and Firewatch profiles on the AULA F75](docs/rgb-profiles.svg)

[Quick start](#quick-start) · [Lighting modes](#lighting-modes) · [Monkeytype extension](#monkeytype-extension)

## Quick start

You’ll need a standard AULA F75 (`258A:010C`), a USB data cable, and Swift with the macOS SDK. Set the keyboard’s mode switch to the middle position and close any other RGB tools before running the CLI.

```sh
swiftc -O F75RGB.swift -o f75-rgb
./f75-rgb status
./f75-rgb ice
```

Press **Ctrl+C** to stop an effect, or add `--seconds 15` to run it for 15 seconds.

## Lighting modes

| Command | What you’ll see |
| :--- | :--- |
| `./f75-rgb ice` | Frosted white keys, with WASD and the arrows in electric blue |
| `./f75-rgb firewatch` | Amber across the top, burnt orange in the middle, and deep red along the bottom |
| `./f75-rgb demo` | A looping aurora, red wave, and cyan comets |
| `./f75-rgb solid FF2020` | One color across the keyboard. Replace `FF2020` with any six-digit RGB hex value |
| `./f75-rgb screen` | Live colors from the entire primary display, mapped across the keyboard’s six rows |
| `./f75-rgb off` | RGB off while the command runs |

Screen mode uses **ScreenCaptureKit**. macOS may ask for screen recording permission. The CLI processes frames in memory and never saves or sends them.

## Monkeytype extension

The Chrome extension lights up the next key in **red** on the physical keyboard. It uses WebHID to connect to the F75 and supports a US QWERTY layout.

[Install the Monkeytype extension →](monkeytype-f75-rgb/README.md)

## Protocol reference

[USB RGB protocol and LED index reference](https://github.com/ibrokhimel/aula-f75-effects)
