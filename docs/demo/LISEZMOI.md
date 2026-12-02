# Démonstration — Raccordement App

| Fichier | Contenu |
|---|---|
| `Guide_Demo_Raccordement_App.pdf` | Guide de démonstration illustré (14 pages), prêt à envoyer ou imprimer |
| `Guide_Demo_Raccordement_App.docx` | Même guide au format Word, modifiable |
| `captures/` | 43 captures d'écran en haute résolution (1080×2400), numérotées dans l'ordre du guide |
| `generateur/` | Textes du guide (`contenu.js`) et script de génération (`generer.js`) |

Le mode démonstration s'active ou se désactive depuis l'écran de connexion (interrupteur « Mode démonstration »). Comptes de démonstration (mot de passe `demo`) : `admin` (superviseur), `technicien`, `technicien2`, `technicien3`.

Pour installer l'application de démonstration sur un téléphone ou une tablette :

```bash
flutter build apk --release --dart-define=DEMO=true
```

Toutes les données présentées (clients, adresses, téléphones, références) sont fictives.
