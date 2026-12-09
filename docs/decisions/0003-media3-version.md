# 0003. Version de Media3 épinglée à 1.11.1

- Statut : accepté
- Date : 2026-12-09
- Phase : début de P0

## Contexte

Le moteur vidéo repose sur AndroidX Media3 : Transformer pour l'export, `CompositionPlayer` pour la prévisualisation. `CompositionPlayer` est publié sous `@ExperimentalApi` depuis Media3 1.9.0. Google indique que ses API peuvent changer significativement d'une version à l'autre et qu'il a des limitations connues, dont certaines ne sont pas documentées. Une montée de version non contrôlée peut donc casser la prévisualisation sans prévenir.

Au 9 décembre 2026, la page officielle des versions de Media3 indique :

- dernière version stable : **1.11.1** (10 septembre 2026) ;
- dernière préversion : 1.12.0-rc01 (25 novembre 2026). Elle passe le `minSdk` de Media3 à 24 et corrige des pertes d'images dans les compositions à plusieurs séquences ainsi qu'un plantage pendant un déplacement dans `CompositionPlayer`.

## Décision

Media3 est épinglé à **1.11.1**, version exacte, sans plage ni `+`.

- La version est déclarée une seule fois, dans une variable unique du build Gradle d'Android, et partagée par tous les artefacts `androidx.media3:*`. Toutes les bibliothèques Media3 restent ainsi à la même version.
- Seuls les artefacts réellement utilisés sont ajoutés, au fil des étapes de P0 (a priori `media3-transformer`, `media3-effect`, `media3-exoplayer`, `media3-common`).
- Aucune préversion (alpha, beta, rc) n'est utilisée.

## Conséquences

- Les usages de `CompositionPlayer` demandent un opt-in explicite à `@UnstableApi` / `@ExperimentalApi` côté Kotlin. On le limite à la classe qui encapsule la prévisualisation.
- Toute montée de version fait l'objet d'un ADR qui remplace celui-ci. Elle n'est acceptée qu'après un nouveau test de la prévisualisation et de l'export sur appareil physique.
- 1.12.0 est à évaluer dès sa sortie en version stable, en particulier si P0 rencontre les défauts que cette version corrige.
- Si `CompositionPlayer` se révèle inutilisable en 1.11.1, on bascule vers la solution de repli décrite dans `docs/CONTEXT.md`, section 3.2 (un `ExoPlayer` par clip). Ce changement serait consigné dans un ADR distinct.

## Source

- https://developer.android.com/jetpack/androidx/releases/media3
