# 0002. minSdk Android 8.0 (API 26)

- Statut : accepté
- Date : 2026-12-09
- Phase : début de P0

## Contexte

Le `minSdk` fixe la plus ancienne version d'Android sur laquelle l'application s'installe. Aujourd'hui `android/app/build.gradle.kts` utilise `minSdk = flutter.minSdkVersion`, une valeur imposée par le SDK Flutter qui peut changer d'une version de Flutter à l'autre sans qu'on le décide.

Fupi repose sur l'encodage et le décodage matériels (MediaCodec) via Media3 Transformer et `CompositionPlayer`. Sur les versions anciennes d'Android, les encodeurs matériels sont nettement moins fiables (formats de couleur, résolutions, comportements propres aux constructeurs). Le cahier des charges (`docs/CONTEXT.md`, section 4) recommande Android 8.0 (API 26). Media3 1.11.1 accepte des versions plus anciennes, et la future 1.12 passe à un minimum de 24 : 26 reste au-dessus dans les deux cas.

## Décision

**`minSdk = 26`** (Android 8.0), écrit explicitement dans `android/app/build.gradle.kts` au lieu de `flutter.minSdkVersion`.

`compileSdk` et `targetSdk` restent pilotés par Flutter pour l'instant. Ils seront revus avant la publication (P1), selon les exigences de Google Play en vigueur.

## Conséquences

- Les appareils sous Android 7.1 et antérieur sont exclus. La perte d'audience est jugée marginale pour une cible de créateurs de contenu.
- Le code natif peut utiliser sans vérification de version les API disponibles depuis l'API 26.
- La gestion des permissions médias doit quand même couvrir deux cas : API 26 à 32 (`READ_EXTERNAL_STORAGE`) et API 33 et plus (`READ_MEDIA_VIDEO`, ou sélecteur système sans permission).
- Abaisser le `minSdk` plus tard demanderait une campagne de tests sur des appareils anciens. Ce n'est pas prévu.
