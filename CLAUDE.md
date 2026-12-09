# Fupi

Application mobile de montage de vidéos courtes (TikTok, Reels, Shorts) destinée à un public international. Produit commercial freemium. Interface en Flutter, moteur vidéo natif Kotlin basé sur AndroidX Media3 Transformer. Android d'abord, iOS (AVFoundation) plus tard.

Le cahier des charges complet se trouve dans `docs/CONTEXT.md`. Lis-le avant toute décision d'architecture, tout ajout de fonctionnalité ou tout changement de phase.

## Phase actuelle

**P0 terminée le 2026-12-09. P1 n'a pas démarré.**

P0 a validé la chaîne complète sur un appareil physique : sélection d'une vidéo, prévisualisation de deux clips découpés dans un widget `Texture` avec Media3 `CompositionPlayer`, export MP4 avec Media3 Transformer, progression, annulation et erreurs courantes. Les preuves sont dans `docs/testing/p0-device-report.md`, et les points reportés dans `docs/ROADMAP.md`. Le code de P0 (moteur `engine/`, `lib/core/engine/`) est la base de P1. L'écran `lib/features/poc_lab/` est jetable.

- Ne démarre pas P1 et n'implémente aucune de ses fonctionnalités sans demande explicite.
- Au démarrage de P1 : relis `docs/CONTEXT.md` (sections 4 et 5), fais trancher les décisions « avant P1 » (accès durable aux médias, schéma JSON du projet), puis mets à jour cette section.
- La feuille de route complète est dans `docs/ROADMAP.md`. Cette section doit être mise à jour à chaque changement de phase.

## Environnement

- Windows uniquement, terminal PowerShell. Aucun Mac disponible : ne propose jamais de commande macOS, Xcode ou CocoaPods.
- Les tests réels se font sur un appareil Android physique connecté en USB.
- Éditeurs : VS Code et Android Studio. Versionnement avec Git et GitHub.

## Commandes

```powershell
flutter pub get                 # dépendances
flutter analyze                 # analyse statique (doit passer sans erreur)
dart format .                   # formatage
flutter test                    # tests unitaires et widgets
flutter run                     # lancer sur l'appareil connecté
flutter build apk --release     # build release
cd android; .\gradlew.bat test  # tests unitaires Kotlin
```

Après chaque modification Dart, lance `flutter analyze` et les tests concernés. Après une modification Kotlin, vérifie au minimum que `flutter build apk --debug` réussit.

## Architecture

- `lib/app` : point d'entrée, thème, navigation.
- `lib/core` : gestion centralisée des erreurs, services transverses, accès aux canaux natifs.
- `lib/features/<fonctionnalité>` : un dossier par fonctionnalité (export, media_import, projects...).
- `lib/shared` : widgets et utilitaires réutilisables.
- `android/app/src/main/kotlin/` : moteur vidéo natif.
- Ne crée pas de dossier de fonctionnalité vide par anticipation.

Règles structurantes :

- **Flutter ne fait aucun traitement vidéo.** Tout traitement passe par le moteur natif.
- MethodChannel pour les commandes, EventChannel pour la progression et les changements d'état.
- Le contrat des canaux (noms, méthodes, arguments, codes d'erreur) est documenté dans `docs/ARCHITECTURE.md`. Toute modification du contrat met à jour le côté Dart, le côté Kotlin et la documentation dans le même changement.
- Les erreurs natives remontent vers Dart avec un code structuré et un message. Jamais d'exception non capturée, jamais de crash.
- Traitement exclusivement local. Aucune vidéo n'est envoyée vers un serveur.

## Règles de travail

- **Comprendre avant de modifier.** Lis les fichiers concernés et leurs appelants avant de toucher un module. Ne réécris jamais un fichier entier sans en comprendre la responsabilité.
- Avant toute modification importante, présente : ce que tu vas changer, pourquoi, les fichiers touchés, l'impact sur l'architecture et comment vérifier le résultat. Attends ma validation.
- Travaille par petits incréments vérifiables. Pas de gros volume de code sans étape de validation intermédiaire.
- **Aucun placeholder, aucune fausse implémentation, aucune fonctionnalité simulée.** Si quelque chose n'est pas implémenté, dis-le clairement et marque-le `// TODO(fupi): ...` avec une explication.
- **Ne déclare jamais qu'une fonctionnalité fonctionne sans preuve** (analyse, tests passés, ou test sur appareil que j'ai confirmé). Indique explicitement ce qui n'a pas été testé.
- Aucune nouvelle dépendance sans justification technique et sans mon accord. Préfère les API Flutter, AndroidX et Media3 existantes.
- Chaque décision d'architecture importante est consignée dans `docs/decisions/NNNN-titre.md` (format ADR court : contexte, décision, conséquences).
- Si une demande contredit l'architecture existante ou la phase en cours, signale-le avant d'agir.
- Garde à jour les instructions de compilation et de test dans `README.md`.

## Conventions de code

- Dart : respecter `analysis_options.yaml`, typage explicite, pas de `dynamic` sans raison, widgets petits et sans logique métier.
- UI : importer `package:material_ui/material_ui.dart` (paquet officiel séparé du SDK depuis Flutter 3.47), jamais `package:flutter/material.dart`. Les connaissances de l'assistant peuvent être antérieures à ce changement.
- Kotlin : code idiomatique, aucune logique d'UI dans le moteur, libération systématique des ressources (annulation du Transformer, suppression des fichiers temporaires).
- Tests automatisés pour la logique critique : contrat des canaux, gestion des erreurs, logique d'export.
- Prévois l'internationalisation (anglais et français prioritaires) : à partir de P1, aucune chaîne visible par l'utilisateur en dur dans les widgets.
- Code et identifiants en anglais. Documentation et échanges en français.

## Points d'attention techniques

- Media3 Transformer doit être créé et utilisé sur un même thread doté d'un Looper (le thread principal par défaut). La progression s'obtient par interrogation périodique de `getProgress()`, à relayer vers l'EventChannel.
- Les vidéos sélectionnées arrivent en URI `content://`. Ne les convertis pas en chemin de fichier. Utilise l'URI directement avec Media3.
- Exporte d'abord dans le stockage propre à l'application, puis copie vers la galerie via MediaStore (requis à partir de P1).
- Gère les permissions Android selon la version de l'OS (accès aux médias depuis Android 13).
- Toute police, musique ou ressource graphique intégrée doit avoir une licence compatible avec un usage commercial. Vérifie avant d'ajouter.

## Git

- Commits petits et ciblés, messages clairs en anglais.
- Ne committe jamais `key.properties`, keystores, `local.properties` ni aucun secret.
