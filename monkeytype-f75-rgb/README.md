# Monkeytype · AULA F75 RGB

The extension lights up the next key to type in red on your physical keyboard. The other keys stay dimly lit. It also lights up Left Shift when you need to type an uppercase letter or a shifted symbol on a US keyboard.

## Install in Chrome

1. Extract the archive if you downloaded one.
2. Open `chrome://extensions` and turn on **Developer mode**.
3. Click **Load unpacked** and select the `monkeytype-f75-rgb` folder containing `manifest.json`.
4. Connect your F75 with a USB data cable and set the keyboard’s mode switch to the middle position. Close the AULA configurator and stop the RGB CLI if either is running.
5. Open or reload [Monkeytype](https://monkeytype.com/). Click **Connecter le F75 RGB** in the bottom-right corner, choose **Gaming Keyboard** or **AULA F75**, then click inside the typing test.

Click **F75 RGB connecté · arrêter** to disconnect. When the typing test loses focus, the keyboard returns to its usual profile. The highlight resumes when you click back into the test.

This version supports the standard wired F75 (`258A:010C`) with a physical US QWERTY layout. Start with an English test. Characters outside that layout, such as accented letters, leave the keyboard dimly lit. The extension reads the next character displayed on Monkeytype and communicates with the keyboard locally over WebHID.

[RGB protocol and LED index reference](https://github.com/ibrokhimel/aula-f75-effects)
