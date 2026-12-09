# Feuille de route Fupi

> État d'avancement des phases. Le détail du périmètre et des critères de sortie de chaque phase est dans `docs/CONTEXT.md`, section 5. La phase en cours est aussi indiquée dans `CLAUDE.md`. Ce fichier est mis à jour à chaque changement de phase et à chaque critère de sortie validé.

| Phase | Intitulé | Statut |
|---|---|---|
| P0 | Validation technique (prototype interne, jamais publié) | **Terminée** (2026-12-09) |
| P1 | MVP, première version publique (1.0.0) | À venir : démarre sur demande explicite |
| P2 | Version enrichie | À venir |
| P3 | Version créateurs | À venir |
| P4 | Monétisation | À venir |
| P5 | iOS et internationalisation | À venir |
| P6 | Maturité | À venir |

## P0 : validation technique

**But** : prouver que la prévisualisation d'une composition et son export fonctionnent avant de construire l'interface.

### Critères de sortie

Une case n'est cochée qu'avec une preuve : sortie de commande, tests passés ou test sur appareil confirmé. La preuve est consignée dans `docs/testing/`.

- [x] Décisions de début de P0 consignées en ADR : [0001](decisions/0001-android-package-name.md) (package), [0002](decisions/0002-min-sdk.md) (`minSdk`), [0003](decisions/0003-media3-version.md) (Media3).
- [x] Compilation debug et release réussies (`flutter build apk --debug` et `--release`, build release lancé sur l'appareil, étape 9 du [rapport de test](testing/p0-device-report.md)).
- [x] Fonctionnement vérifié sur au moins un appareil Android physique : Samsung SM A556E, Android 17 ([rapport de test](testing/p0-device-report.md)).
- [x] La prévisualisation de deux clips découpés est fluide et fidèle (étapes 5b et 6 du [rapport de test](testing/p0-device-report.md)).
- [x] Le fichier exporté est lisible et correspond à la prévisualisation (étape 6 du [rapport de test](testing/p0-device-report.md)).
- [x] La progression remonte correctement, l'annulation fonctionne et ne laisse pas de fichier partiel (étapes 6 et 7 du [rapport de test](testing/p0-device-report.md)).
- [x] Les erreurs courantes (fichier illisible, espace insuffisant, format non supporté) sont signalées proprement. Le fichier illisible est vérifié sur l'appareil. L'espace insuffisant et le format non supporté sont couverts par des tests automatisés seulement, par décision du 2026-12-09 (voir le [rapport de test](testing/p0-device-report.md)).

### Décision de fin de P0

- Gestion d'état Flutter : Riverpod à partir de P1 ([ADR 0004](decisions/0004-flutter-state-management.md)).

### Points reportés à P1

- Copie de l'export vers la galerie via MediaStore. En P0, `export.completed` expose un chemin privé.
- Accès durable aux médias (permission persistante sur l'URI) et schéma JSON du projet : décisions à prendre avant P1 (`docs/CONTEXT.md`, section 4).
- Remplacement de l'écran de test `poc_lab` par l'interface réelle, avec chaînes localisées.
- Ajout de `flutter_riverpod`, avec accord sur la version.
- Constats à suivre listés dans le [rapport de test](testing/p0-device-report.md) : position finale légèrement supérieure à la durée, fond noir derrière la texture, écart de 25 ms à l'export.
