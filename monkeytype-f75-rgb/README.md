# Monkeytype · AULA F75 RGB

L’extension allume en rouge la prochaine touche à taper sur le clavier physique. Les autres touches restent faiblement éclairées. Pour une majuscule ou un symbole du clavier américain, elle allume aussi Maj gauche.

## Installation dans Chrome

1. Décompresse l’archive si tu l’as téléchargée.
2. Ouvre `chrome://extensions` et active **Mode développeur**.
3. Clique sur **Charger l’extension non empaquetée** et sélectionne le dossier `monkeytype-f75-rgb` qui contient `manifest.json`.
4. Branche le F75 avec un câble USB de données et place le sélecteur au milieu. Ferme le configurateur AULA et arrête le CLI RGB si tu les utilises.
5. Ouvre ou recharge [Monkeytype](https://monkeytype.com/). En bas à droite, clique sur **Connecter le F75 RGB**, choisis **Gaming Keyboard** ou **AULA F75**, puis clique dans le test.

Le bouton **F75 RGB connecté · arrêter** ferme la connexion. Le mode direct s’arrête lorsque le test perd le focus et reprend quand tu cliques de nouveau dans le test. Il revient alors au profil du clavier dès que la surbrillance cesse.

Cette version cible le F75 standard USB `258A:010C` avec disposition physique QWERTY US. Essaie un test anglais pour commencer. Les caractères absents de cette disposition, comme les lettres accentuées, gardent le fond sans surbrillance. L’extension lit la lettre suivante affichée sur Monkeytype et communique localement avec le clavier via WebHID.

[Protocole RGB et index des LED](https://github.com/ibrokhimel/aula-f75-effects)
