# Fupi

Application mobile de montage de vidéos courtes. Interface Flutter, moteur vidéo natif Kotlin (AndroidX Media3).

Phase actuelle : **P0, validation technique** (voir [docs/ROADMAP.md](docs/ROADMAP.md)). Le contexte complet est dans [docs/CONTEXT.md](docs/CONTEXT.md), et le contrat entre Flutter et le moteur dans [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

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
