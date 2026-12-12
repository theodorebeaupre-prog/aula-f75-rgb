# AULA F75 RGB for macOS

Control the LEDs on the standard AULA F75 over wired USB (`258A:010C`). Use a USB data cable and set the keyboard’s mode switch to the middle position. Close any other RGB tools before running the CLI.

## CLI

Build with Swift and the macOS SDK. Screen mode uses ScreenCaptureKit.

```sh
swiftc -O F75RGB.swift -o f75-rgb
./f75-rgb status
./f75-rgb ice
./f75-rgb firewatch
./f75-rgb demo --seconds 15
./f75-rgb solid FF2020
./f75-rgb off
./f75-rgb screen
```

Effects run until you press **Ctrl+C** or the time set with `--seconds` expires. The `screen` command maps colors from the entire primary display across the keyboard’s rows. macOS may ask for screen recording permission. The CLI processes frames in memory and never saves or sends them.

## Monkeytype extension

The [Chrome extension](monkeytype-f75-rgb/README.md) lights up the next key to type in red on a US QWERTY layout. It uses WebHID and prompts you to select your F75 in Chrome.

[USB RGB protocol and LED index reference](https://github.com/ibrokhimel/aula-f75-effects)
