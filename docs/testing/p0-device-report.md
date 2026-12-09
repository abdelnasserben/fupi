# P0 : rapport de tests sur appareil

Résultats des essais manuels de P0, étape par étape. Ils servent de preuve pour les critères de sortie de `docs/ROADMAP.md`.

## Appareil

| Modèle | Android | Media3 | Flutter |
|---|---|---|---|
| Samsung SM A556E (Galaxy A55) | 17 (API 37) | 1.11.1 | 3.50.2 |

## Résultats

| Date | Étape | Essai | Résultat | Constat par |
|---|---|---|---|---|
| 2026-12-09 | 2 | `getEngineInfo` affiché au lancement | OK : contrat v1, android 17, media3 1.11.1 | Capture adb |
| 2026-12-09 | 3 | Sélecteur photo système, annulation | OK : « Selection cancelled », aucune erreur | Capture et journaux adb |
| 2026-12-09 | 3 | Sélection d'une vidéo portrait de 15 s | OK : nom, dimensions et durée corrects | Utilisateur |
| 2026-12-09 | 5a | Prévisualisation d'un clip découpé : affichage, son, lecture/pause, déplacement, arrêt en fin de clip, recréation | OK | Utilisateur, journaux adb |
| 2026-12-09 | 5b | Deux clips de la même vidéo lus à la suite : enchaînement, son, arrêt vers 6 000 ms | OK | Utilisateur |
| 2026-12-09 | 5b | Clip portrait suivi d'un clip paysage (1920x1080) dans une sortie 1080x1920 | OK : clip paysage ajusté sans déformation, bandes transparentes en haut et en bas | Utilisateur, capture adb |
| 2026-12-09 | 5b | Déplacement d'un clip à l'autre | OK | Utilisateur |
| 2026-12-09 | 5c | Rotation pendant la lecture (activité non recréée, `configChanges`) | OK | Utilisateur |
| 2026-12-09 | 5c | Accueil, verrouillage, bouton retour pendant la lecture, sans pause automatique | **Échec** : le son continue en arrière-plan. Le bouton retour renvoie la tâche en arrière-plan (`Task.moveTaskToBack`) sans détruire l'activité. | Utilisateur, journaux adb |
| 2026-12-09 | 5c | Mêmes essais avec la pause automatique du moteur (`onActivityStopped`) | OK : son coupé à chaque sortie, ▶ affiché au retour, la lecture reprend à la demande. 3 pauses tracées. | Utilisateur, journaux adb |
| 2026-12-09 | 5c | Recréations successives de la prévisualisation | OK : 4 créations, 3 libérations (la 4e est celle affichée), codecs rendus d'après `dumpsys media.resource_manager` | Utilisateur, journaux adb |

| 2026-12-09 | 6 | Export de deux clips (portrait 3 s, puis paysage 3 s) en 1080x1920 | OK : progression affichée, export de 6 025 ms (6 994 238 octets) en ~2,1 s, aucune erreur | Utilisateur, journaux adb |
| 2026-12-09 | 6 | Lecture du MP4 exporté sur PC (`adb exec-out run-as … cat`) | OK : vertical, ~6 s, clip paysage ajusté avec bandes noires, son sur les deux clips, conforme à la prévisualisation | Utilisateur |

| 2026-12-09 | 7 | Annulation d'un export de deux vidéos entières (~26,9 s) en cours | OK : « Export cancelled », aucun fichier partiel (`run-as ls`, trace `partial file exists: false`) | Utilisateur, journaux adb |
| 2026-12-09 | 7 | Nouvel export complet de la même composition après l'annulation | OK : 30 735 048 octets en ~6 s (~9,1 Mbit/s, ~0,14 bit/pixel), seul fichier présent | Utilisateur, journaux adb |

| 2026-12-09 | 7 | Export normal avec la vérification préalable de l'espace (88 Go libres) | OK : export terminé, aucun refus à tort | Utilisateur, `run-as ls` |
| 2026-12-09 | 7 | Sélection d'un MP4 tronqué (1 Mo, sans métadonnées) | OK : `media_unreadable` affiché, aucun plantage | Utilisateur |
| 2026-12-09 | 7 | Vidéo supprimée après sélection, puis prévisualisation de deux clips | OK : `preview.failed` en `media_unreadable` au second clip (`FileNotFoundException` sur l'URI du sélecteur) | Utilisateur, journaux adb |
| 2026-12-09 | 7 | Même composition exportée | OK : `export.failed` en `media_unreadable`, aucun fichier partiel | Utilisateur, journaux adb, `run-as ls` |

| 2026-12-09 | 9 | Build release installé et lancé depuis l'icône : infos du moteur, deux clips prévisualisés, export complet | OK, sans avertissement d'intent ni plantage | Utilisateur, journaux adb |

**Décision de fin d'étape 5 :** on garde `CompositionPlayer`. Il fonctionne dans tous les essais, et la solution de repli (un `ExoPlayer` par clip) n'est pas nécessaire.

## Constats à suivre

- **Position finale.** En fin de lecture, `CompositionPlayer` signale une position légèrement supérieure à la durée (6 042 ms pour 6 000 ms). C'est sans effet sur l'écran de test, mais il faudra en tenir compte dans l'interface de P1.
- **Bandes de remplissage.** Dans la texture de prévisualisation, elles sont transparentes. L'écran de test affiche un fond noir derrière la texture, et le fichier exporté contient bien des bandes noires (vérifié à l'étape 6). L'interface de P1 devra garder ce fond noir.
- **Durée exportée.** L'export dure 6 025 ms pour une composition de 6 000 ms. L'écart de 25 ms est inférieur à une image à 30 im/s, et vient probablement de l'alignement de fin des trames audio AAC. Il est jugé acceptable pour P0 et n'a pas été mesuré plus finement. À revoir en P1 si l'interface affiche des durées exactes.
- **Avertissement Flutter au lancement.** En debug, Flutter 3.50 signale `Intent verification failed … This intent will be IGNORED in release builds` pour l'intent du launcher. En release, l'application démarre normalement depuis son icône et l'avertissement n'apparaît pas (étape 9). Il faudra le réexaminer en P1 si l'application reçoit des intents porteurs de données (partage, liens).
- **Journaux.** Les erreurs récurrentes `Failed to query component interface for required system resources` viennent des codecs du système (Codec2) et n'affectent pas la lecture. `ConsumerBase is abandoned` apparaît quand une texture est libérée lors de la recréation d'une prévisualisation, ce qui est attendu.

- **Données effacées à chaque installation.** `flutter install` désinstalle d'abord l'ancienne version, ce qui efface `files/exports`. Il faut récupérer un export avant de réinstaller.

## Non testé

- **Format non supporté** (`unsupported_format`) : aucun fichier de ce type n'a pu être produit sans outil vidéo sur le PC. La correspondance avec les codes Media3 est couverte par `Media3ErrorsTest`. Décision du 2026-12-09 : on s'en tient aux tests automatisés pour P0.
- **Espace insuffisant** (`insufficient_storage`) : impossible de remplir le disque de l'appareil pour l'essai. L'estimation, la réserve et la détection de `ENOSPC` sont couvertes par `ExportStorageTest`.

- Le repli vers le sélecteur de documents (Android 8 à 10).
- La destruction réelle de l'activité, qui libère le moteur (`onDetachedFromEngine`) : elle ne se produit ni avec le bouton retour ni avec l'Accueil sur Android 17.
