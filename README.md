# AULA F75 RGB pour macOS

Contrôle des LED du F75 standard en USB filaire (`258A:010C`). Utilise un câble USB de données et place le sélecteur au milieu. Ferme les autres outils RGB avant de lancer le CLI.

## CLI

Compile avec Swift et le SDK macOS. Le mode écran utilise ScreenCaptureKit.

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

Les effets durent jusqu’à **Ctrl+C**, ou jusqu’à la fin de la durée passée à `--seconds`. Le mode `screen` répartit les couleurs de l’écran principal sur les rangées de touches. macOS peut demander l’autorisation d’enregistrer l’écran. Le CLI calcule les couleurs en mémoire, sans sauvegarder ni transmettre les images.

## Extension Monkeytype

[L’extension Chrome](monkeytype-f75-rgb/README.md) éclaire en rouge la prochaine touche à taper sur une disposition QWERTY US. Elle utilise WebHID et demande de sélectionner le F75 dans Chrome.

[Référence du protocole RGB USB et des index LED](https://github.com/ibrokhimel/aula-f75-effects)
