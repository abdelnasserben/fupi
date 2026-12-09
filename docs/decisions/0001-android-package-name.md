# 0001. Nom du package Android

- Statut : accepté
- Date : 2026-12-09
- Phase : début de P0

## Contexte

Une application Android est identifiée sur Google Play par son `applicationId`. Une fois l'application publiée, il ne peut plus changer : un nouvel identifiant correspond à une nouvelle application, sans les installations, les avis ni les abonnements de l'ancienne. Le cahier des charges (`docs/CONTEXT.md`, section 4) recommande un identifiant stable lié à l'éditeur, de la forme `com.<domaine>.fupi`.

Le projet Flutter a été généré avec `com.imaratech.fupi`, à la fois pour `namespace` et pour `applicationId` dans `android/app/build.gradle.kts`, et `MainActivity.kt` est déjà dans le package Kotlin `com.imaratech.fupi`.

## Décision

L'identifiant de l'application et le package Kotlin racine sont **`com.imaratech.fupi`**.

- `applicationId = "com.imaratech.fupi"` et `namespace = "com.imaratech.fupi"`.
- Le moteur natif vit sous `com.imaratech.fupi` (sous-packages par responsabilité, créés quand on en a besoin).
- Les noms des canaux de plateforme sont préfixés par le même identifiant (par exemple `com.imaratech.fupi/engine`). Le contrat exact sera fixé dans `docs/ARCHITECTURE.md`.

## Conséquences

- Rien à modifier : la configuration actuelle est déjà conforme. Le commentaire `TODO` généré par Flutter devant `applicationId` pourra être retiré.
- L'identifiant devient définitif à la première publication sur Google Play (P1). Toute remise en cause doit avoir lieu avant.
- Le domaine `imaratech` doit rester cohérent avec l'éditeur déclaré sur le compte Google Play (voir `docs/CONTEXT.md`, section 6.3).
