# Code Doc Translator

Extension VS Code qui **traduit les infobulles** (docstrings, paramètres, valeur de retour)
des méthodes et fonctions vers la langue de votre choix — par défaut le français.

Quand vous survolez une fonction ou une méthode, la documentation (générée par le
langage / le serveur LSP) s'affiche en anglais. Cette extension ajoute une section
traduite au-dessus de l'infobulle, sans modifier votre code.

![Principe](https://img.shields.io/badge/hover-traduit-blue)

## Utilisation

1. Ouvrez ce dossier dans VS Code : `ide-extension/codedoc-translator`
2. `npm install && npm run compile`
3. Appuyez sur **F5** pour lancer une fenêtre VS Code d'essai avec l'extension chargée
4. Survolez une fonction : une section « 🌐 Traduction (fr) » apparaît

## Réglages

| Réglage | Défaut | Description |
| --- | --- | --- |
| `codeDocTranslator.enabled` | `true` | Activer / désactiver la traduction |
| `codeDocTranslator.targetLanguage` | `fr` | Langue cible (`fr`, `en`, `es`, `de`, `pt`, `ar`, `it`, `ru`, `zh`, `ja`…) |
| `codeDocTranslator.provider` | `mymemory` | `mymemory` (gratuit, sans clé) ou `libretranslate` (auto-hébergeable) |
| `codeDocTranslator.libreTranslateUrl` | `https://libretranslate.com` | URL du serveur LibreTranslate |
| `codeDocTranslator.apiKey` | vide | Clé API LibreTranslate (optionnelle) |
| `codeDocTranslator.languages` | liste courante | Identifiants de langage des fichiers où la traduction est active |

Commande : **Code Doc Translator : activer / désactiver la traduction** (accessible
depuis la palette `Ctrl+Shift+P`, aussi disponible via l'icône 🌐 dans la barre d'état).

## Notes techniques

- La traduction est demandée à un service externe : les textes survolés sont envoyés
  en HTTPS. Pour un usage hors ligne ou confidentiel, auto-hébergez
  [LibreTranslate](https://github.com/LibreTranslate/LibreTranslate) et pointez
  `codeDocTranslator.libreTranslateUrl` dessus.
- Les blocs de code et le code inline des docstrings ne sont jamais traduits.
- Cache mémoire intégré : chaque texte n'est traduit qu'une fois par session.
