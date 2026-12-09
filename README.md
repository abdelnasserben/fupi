# Fupi

Application mobile de montage de vidéos courtes. Interface Flutter, moteur vidéo natif Kotlin (AndroidX Media3 1.11.1).

Phase : **P0, validation technique** (voir [docs/ROADMAP.md](docs/ROADMAP.md)). Le contexte complet est dans [docs/CONTEXT.md](docs/CONTEXT.md), le contrat entre Flutter et le moteur dans [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), et les décisions dans [docs/decisions/](docs/decisions/).

## État actuel

L'application ouvre un écran de test interne (« Fupi P0 lab »), qui n'est pas destiné à être publié. Il permet de :

- sélectionner une ou deux vidéos avec le sélecteur système, sans permission ;
- prévisualiser un clip découpé, deux clips enchaînés ou les deux vidéos entières, dans un widget `Texture` alimenté par Media3 `CompositionPlayer` ;
- exporter la dernière prévisualisation en MP4 (H.264/AAC), avec progression et annulation.

Les essais sur appareil et leurs résultats sont dans [docs/testing/p0-device-report.md](docs/testing/p0-device-report.md).

## Organisation du code

| Emplacement | Rôle |
|---|---|
| `lib/app/` | Point d'entrée de l'application |
| `lib/core/engine/` | Seul accès aux canaux du moteur : commandes, événements typés, erreurs |
| `lib/features/poc_lab/` | Écran de test de P0 (sera supprimé ou remplacé en P1) |
| `android/app/src/main/kotlin/com/imaratech/fupi/engine/` | Moteur natif : sélection, prévisualisation, export, conversion des erreurs |
| `test/`, `android/app/src/test/` | Tests unitaires Dart et Kotlin |

## Prérequis

- Windows et PowerShell.
- Flutter (canal stable) et Android Studio, qui fournit le SDK Android et le JDK.
- Un appareil Android 8.0 (API 26) ou plus récent, connecté en USB avec le débogage USB activé.

`adb` et `java` ne sont pas forcément dans le `PATH`. Flutter les trouve seul, mais Gradle a besoin de `JAVA_HOME` quand on l'appelle directement :

```powershell
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
```

## Compiler et tester

```powershell
flutter pub get                 # dépendances
flutter analyze                 # analyse statique (doit passer sans erreur)
dart format .                   # formatage
flutter test                    # tests unitaires et widgets Dart
flutter run                     # lancer sur l'appareil connecté
flutter build apk --debug       # build debug
flutter build apk --release     # build release
cd android; .\gradlew.bat test  # tests unitaires Kotlin (JAVA_HOME requis)
```

Les rapports des tests Kotlin sont écrits dans `build/app/reports/tests/`.

## Récupérer un export sur le PC

Les exports sont écrits dans le stockage privé de l'application (`files/exports/`). Avec un build **debug**, on les récupère ainsi (depuis `cmd`, car la redirection binaire de PowerShell 5.1 corrompt le fichier) :

```cmd
adb shell run-as com.imaratech.fupi ls files/exports
adb exec-out run-as com.imaratech.fupi cat files/exports/<id>.mp4 > export.mp4
```

`flutter install` désinstalle d'abord l'application et efface ces fichiers : récupérez un export avant de réinstaller.
