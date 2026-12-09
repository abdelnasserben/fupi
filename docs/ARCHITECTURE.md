# Architecture Fupi

> Contrat technique entre Flutter et le moteur natif. Toute modification de ce contrat met à jour, dans le même changement, le côté Dart, le côté Kotlin et ce document. Le cadre général est dans `docs/CONTEXT.md`, section 3.

**Version du contrat : 1** (P0). Le moteur la renvoie dans `getEngineInfo`. Elle augmente à chaque changement incompatible.

---

## 1. Canaux

| Canal | Type | Rôle |
|---|---|---|
| `com.imaratech.fupi/engine` | `MethodChannel` | Commandes de Flutter vers le moteur |
| `com.imaratech.fupi/engine/events` | `EventChannel` | Événements du moteur vers Flutter : progression, changements d'état, erreurs asynchrones |

Les deux canaux utilisent le codec standard (`StandardMethodCodec`). Il n'existe qu'un seul flux d'événements. Chaque événement porte un champ `type` qui permet de l'aiguiller côté Dart, et les événements arrivent dans l'ordre où le moteur les émet.

Ce contrat ne dépend d'aucun détail propre à Android. Le futur moteur iOS (P5) l'implémentera tel quel.

### 1.1. Règles communes

- **Types** : les objets sont des `Map<String, Object?>` à clés `String`. Les durées et positions sont des entiers en **millisecondes**, avec le suffixe `Ms`. Côté Kotlin, un entier peut arriver en `Int` ou en `Long` selon sa valeur : il est toujours lu via `(value as Number).toLong()`.
- **Threads** : les appels de méthode arrivent sur le thread principal. `CompositionPlayer` et `Transformer` sont créés et utilisés sur ce même thread, et les événements sont émis depuis lui.
- **Abonnement** : Flutter s'abonne au flux d'événements au démarrage, avant toute commande. Un événement émis alors que personne n'écoute est perdu. Le contrat 1 ne permet pas de redemander l'état au moteur.
- **Opérations exclusives** : P0 autorise une seule sélection de média, une seule prévisualisation et un seul export à la fois. Une seconde demande est refusée avec `busy`. Aucune opération en cours n'est interrompue implicitement.
- **Libération** : quand le moteur est détaché de Flutter (`onDetachedFromEngine`), il annule l'export en cours et supprime son fichier partiel, libère le lecteur et la texture, puis ferme le flux d'événements.

---

## 2. Objets échangés

### 2.1. `MediaInfo`

Décrit une vidéo sélectionnée.

| Champ | Type | Description |
|---|---|---|
| `uri` | `String` | URI `content://` telle que renvoyée par le sélecteur. Elle n'est jamais convertie en chemin de fichier. |
| `durationMs` | `int` | Durée totale |
| `width` | `int` | Largeur affichée, rotation appliquée |
| `height` | `int` | Hauteur affichée, rotation appliquée |
| `displayName` | `String?` | Nom du fichier s'il est disponible |

### 2.2. `CompositionSpec`

Description sérialisée d'une composition. Flutter la construit, le moteur la transforme en `Composition` Media3. **La même description sert à la prévisualisation et à l'export.**

```json
{
  "clips": [
    { "uri": "content://...", "mediaDurationMs": 15000, "startMs": 1000, "endMs": 4000 },
    { "uri": "content://...", "mediaDurationMs": 8000,  "startMs": 0,    "endMs": 2500 }
  ]
}
```

| Champ du clip | Type | Description |
|---|---|---|
| `uri` | `String` | URI `content://` du média, issue de `MediaInfo.uri` |
| `mediaDurationMs` | `int` | Durée complète du média source, issue de `MediaInfo.durationMs` |
| `startMs` | `int` | Début du clip dans le média (inclus) |
| `endMs` | `int` | Fin du clip dans le média |

Les clips sont lus à la suite, dans l'ordre de la liste, et chacun garde sa piste audio. Le moteur valide la description et la refuse avec `invalid_argument` (le message nomme le premier champ fautif, par exemple `clips[1].endMs`) dans ces cas :

- `clips` est absent, n'est pas une liste ou est vide ;
- `uri` est absent ou vide ;
- un champ numérique est absent ou n'est pas un entier ;
- `mediaDurationMs <= 0` ;
- `startMs < 0` ;
- `endMs <= startMs` ;
- `endMs > mediaDurationMs`.

Pourquoi `mediaDurationMs` est obligatoire : dans Media3 1.11.1, `CompositionPlayer` calcule la durée de chaque clip à partir de la durée du média source (`EditedMediaItem.setDurationUs`), et échoue si elle n'est pas renseignée. Le moteur ne relit pas les fichiers pour l'obtenir : Flutter la connaît déjà grâce à `pickVideo`.

P0 ne prévoit ni vitesse, ni recadrage, ni texte, ni audio additionnel. Ces champs s'ajouteront en P1 avec une nouvelle version du contrat.

### 2.3. `EngineError`

Les erreurs passent par deux chemins :

- **une commande échoue** : `PlatformException` avec `code`, `message` et éventuellement `details` ;
- **une opération asynchrone échoue** (export, lecture) : événement `*.failed` portant les mêmes champs `code`, `message` et `details`.

`message` est un texte technique en anglais, destiné aux journaux. Il n'est jamais affiché tel quel à l'utilisateur. `details` est une `Map` facultative, par exemple `{"nativeErrorCode": 2005, "nativeErrorName": "ERROR_CODE_IO_FILE_NOT_FOUND"}`.

---

## 3. Méthodes

| Méthode | Arguments | Résultat | Erreurs possibles |
|---|---|---|---|
| `getEngineInfo` | aucun | `{contractVersion: int, platform: "android", osVersion: String, mediaFramework: "media3", mediaFrameworkVersion: String}` | `internal` |
| `pickVideo` | aucun | `MediaInfo`, ou `null` si l'utilisateur annule | `busy`, `no_activity`, `media_unreadable`, `internal` |
| `previewCreate` | `{composition: CompositionSpec, width: int, height: int}` | `{textureId: int}` | `invalid_argument`, `busy`, `internal` |
| `previewPlay` | aucun | `null` | `invalid_state` |
| `previewPause` | aucun | `null` | `invalid_state` |
| `previewSeekTo` | `{positionMs: int}` | `null` | `invalid_argument`, `invalid_state` |
| `previewDispose` | aucun | `null` (sans effet s'il n'y a pas de prévisualisation) | aucune |
| `exportStart` | `{composition: CompositionSpec, width: int, height: int}` | `{exportId: String}` | `invalid_argument`, `busy`, `insufficient_storage`, `internal` |
| `exportCancel` | `{exportId: String}` | `null` (sans effet si l'export est déjà terminé) | `invalid_argument` |

Précisions :

- **`pickVideo`** ouvre le sélecteur système de médias, limité aux vidéos. Il ne demande aucune permission d'exécution. Les métadonnées sont lues avant de répondre : une vidéo illisible renvoie `media_unreadable` et non un `MediaInfo` incomplet.
  - Sur Android, le moteur utilise le sélecteur photo système (`MediaStore.ACTION_PICK_IMAGES`) quand il est disponible, c'est-à-dire sous API 33 et plus, ou sous API 30 à 32 avec l'extension SDK R version 2 ou plus. Sinon, il utilise le sélecteur de documents (`ACTION_OPEN_DOCUMENT`).
  - Les métadonnées sont lues avec `MediaMetadataRetriever`, hors du thread principal.
- **`previewCreate`** crée la texture et le lecteur, puis prépare la composition. Le lecteur est en pause, et la durée totale arrive ensuite dans l'événement `preview.state`.
  - `width` et `height` (de 1 à 4096) fixent la taille en pixels de l'image de sortie. Ils sont obligatoires parce que, dans Media3 1.11.1, `CompositionPlayer.setVideoSurface` exige la taille de sortie dès la connexion à la `Surface`.
  - En P0, Flutter transmet la taille affichée du premier clip (`MediaInfo.width` et `height`). En P1, elle viendra du format du projet.
  - Flutter affiche la texture avec le rapport `width / height`.
  - La première transition d'état peut être émise pendant la création, donc avant que Flutter connaisse le `textureId`. Le côté Dart doit conserver les événements reçus pendant l'appel.
- **Arrière-plan** : le moteur met la prévisualisation en pause dès que l'application n'est plus visible (Accueil, verrouillage, bouton retour qui renvoie la tâche en arrière-plan). L'événement `preview.state` habituel (`isPlaying: false`) est alors émis, et la lecture ne reprend pas automatiquement au retour. Sur Android, ce déclencheur est `onActivityStopped`, si bien qu'en multi-fenêtre la lecture continue tant que l'application reste visible.
- **`previewSeekTo`** prend une position dans la composition entière, pas dans un clip. Une position au-delà de la durée est ramenée à la fin.
- **Taille de sortie commune.** `previewCreate` et `exportStart` reçoivent les mêmes `width` et `height` (de 1 à 4096). Le moteur applique à chaque clip un effet Media3 `Presentation` (`LAYOUT_SCALE_TO_FIT`) vers cette taille, dans la prévisualisation comme dans l'export. Un clip d'une autre forme est donc ajusté sans déformation, avec des bandes de remplissage, et la prévisualisation montre exactement le cadre exporté. Les bandes sont transparentes dans la texture : Flutter affiche un fond noir derrière elle pour reproduire le fichier.
- **Espace disque.** Avant de démarrer, le moteur estime la taille du fichier de façon pessimiste : `durée × (largeur × hauteur × 30 im/s × 0,25 bit/pixel + 320 kbit/s) / 8`. Il refuse l'export avec `insufficient_storage` si l'espace libre est inférieur à cette estimation plus 100 Mio de réserve, et le détail porte `requiredBytes` et `availableBytes`. Sur le Galaxy A55, la taille réelle mesurée est environ 40 % plus faible que l'estimation.
- **`exportStart`** produit un MP4 en H.264 et AAC, à la taille demandée. Le fichier est écrit dans le stockage privé de l'application, sous `exports/<exportId>.mp4`. La copie vers la galerie via MediaStore est prévue en P1. La place disponible est vérifiée avant de démarrer.

---

## 4. Événements

Chaque événement est une `Map` qui contient au moins `type: String`.

### 4.1. Prévisualisation

| `type` | Champs | Émis quand |
|---|---|---|
| `preview.state` | `textureId`, `state` (`"idle"`, `"buffering"`, `"ready"`, `"ended"`), `isPlaying: bool`, `durationMs: int?` | À chaque changement d'état du lecteur, de lecture/pause ou de durée connue |
| `preview.position` | `textureId`, `positionMs: int` | Toutes les 200 ms environ pendant la lecture, et après chaque déplacement |
| `preview.failed` | `textureId`, `code`, `message`, `details?` | Erreur de lecture. Le lecteur est alors inutilisable : Flutter appelle `previewDispose`. |

### 4.2. Export

| `type` | Champs | Émis quand |
|---|---|---|
| `export.progress` | `exportId`, `percent: int?` (0 à 100) | Toutes les 200 ms environ, par interrogation de `Transformer.getProgress()`. `percent` vaut `null` tant que Media3 ne fournit pas de progression. |
| `export.completed` | `exportId`, `path: String`, `sizeBytes: int`, `durationMs: int` | Fichier final écrit |
| `export.cancelled` | `exportId` | Annulation terminée et fichier partiel supprimé |
| `export.failed` | `exportId`, `code`, `message`, `details?` | Échec. Le fichier partiel est déjà supprimé. |

Chaque export se termine par **exactement un** des événements `completed`, `cancelled` ou `failed`.

`path` n'est exposé qu'en P0, pour vérifier le fichier avec `adb pull`. En P1, il sera remplacé par l'URI MediaStore de la vidéo dans la galerie.

---

## 5. Codes d'erreur

| Code | Signification |
|---|---|
| `invalid_argument` | Arguments absents, mal typés ou incohérents |
| `invalid_state` | Commande impossible dans l'état actuel (par exemple `previewPlay` sans prévisualisation) |
| `busy` | Une opération du même type est déjà en cours |
| `no_activity` | Le moteur n'est attaché à aucune activité, donc le sélecteur ne peut pas s'ouvrir |
| `media_unreadable` | Média introuvable, accès refusé ou fichier corrompu |
| `unsupported_format` | Conteneur ou codec que l'appareil ne sait pas décoder ou encoder |
| `insufficient_storage` | Espace disque insuffisant pour l'export |
| `export_failed` | Autre échec d'export |
| `preview_failed` | Autre échec de lecture |
| `internal` | Exception inattendue, capturée à la frontière du moteur |

Côté Dart, un code inconnu (par exemple venant d'une version future du moteur) est converti en `internal`, sans plantage. Une méthode que le moteur ne connaît pas (`notImplemented`, ou `MissingPluginException` côté Dart) est aussi convertie en `internal`, avec un message qui le précise.

### 5.1. Correspondance avec les erreurs Media3

Les constantes ont été vérifiées dans Media3 1.11.1, et la correspondance est couverte par des tests unitaires Kotlin (`Media3ErrorsTest`, `ExportStorageTest`).

| Code Fupi | `ExportException` (export) | `PlaybackException` (prévisualisation) |
|---|---|---|
| `media_unreadable` | `ERROR_CODE_IO_FILE_NOT_FOUND`, `ERROR_CODE_IO_NO_PERMISSION`, autres `ERROR_CODE_IO_*` en lecture | `ERROR_CODE_IO_FILE_NOT_FOUND`, `ERROR_CODE_IO_NO_PERMISSION`, `ERROR_CODE_PARSING_CONTAINER_MALFORMED` |
| `unsupported_format` | `ERROR_CODE_DECODING_FORMAT_UNSUPPORTED`, `ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED` | `ERROR_CODE_DECODING_FORMAT_UNSUPPORTED`, `ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED` |
| `insufficient_storage` | Refus de `exportStart` après la vérification préalable de l'espace. Pendant l'export, toute `ExportException` dont une cause signale `ENOSPC` (« No space left on device ») | sans objet |
| `export_failed` / `preview_failed` | Tous les autres codes | Tous les autres codes |

Le code Media3 d'origine est toujours transmis dans `details` (`nativeErrorCode`, `nativeErrorName`).

---

## 6. Organisation du code

| Côté | Emplacement | Responsabilité |
|---|---|---|
| Kotlin | `android/app/src/main/kotlin/com/imaratech/fupi/engine/` | Plugin enregistré dans `MainActivity`, décodage des arguments, conversion des erreurs, prévisualisation, export. Aucune logique d'interface. |
| Dart | `lib/core/engine/` | Seul point d'accès aux canaux : appels typés, flux d'événements typé, conversion des `PlatformException` en `EngineError` |
| Dart | `lib/features/poc_lab/` | Écran de test interne à P0. Il n'appelle que `lib/core/engine/` et sera supprimé ou remplacé en P1. |

La prévisualisation passe par une texture Flutter de type `SurfaceProducer` (`TextureRegistry.createSurfaceProducer()`), dont la `Surface` sert de sortie vidéo au `CompositionPlayer`. Flutter peut détruire cette `Surface` quand l'application passe en arrière-plan et la recréer au retour. Le moteur suit les callbacks de Flutter 3.50 :

- `onSurfaceCleanup` : `CompositionPlayer.clearVideoSurface()` ;
- `onSurfaceAvailable` : nouvel appel à `setVideoSurface` avec la nouvelle `Surface` et la même taille.

Les callbacks `onSurfaceCreated` et `onSurfaceDestroyed` sont dépréciés et ne sont pas utilisés. Le bon comportement en arrière-plan reste à vérifier sur l'appareil à l'étape 5c.

---

## 7. Modèle de données du projet

Pas encore défini : il s'agit d'une décision à prendre avant P1 (`docs/CONTEXT.md`, section 3.4). `CompositionSpec` décrit ce que le moteur doit lire ou exporter, pas un projet sauvegardé.
