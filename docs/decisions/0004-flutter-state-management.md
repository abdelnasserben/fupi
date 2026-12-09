# 0004. Gestion d'état Flutter : Riverpod

- Statut : accepté
- Date : 2026-12-09
- Phase : fin de P0

## Contexte

En P0, l'écran de test interne (`lib/features/poc_lab/`) gère son état avec `setState` et deux `ChangeNotifier` (`PreviewLabController`, `ExportLabController`), qui reçoivent un `EngineClient` en paramètre. Cette approche suffit pour un seul écran jetable, mais elle montre déjà ses limites :

- les dépendances (`EngineClient`, contrôleurs) passent à la main de widget en widget ;
- chaque contrôleur doit gérer lui-même son abonnement au flux d'événements du moteur et sa libération ;
- l'état n'est pas partagé entre écrans.

En P1, l'éditeur aura un état bien plus riche : projet en cours, clips, sélection, prévisualisation, export, sauvegarde automatique. Plusieurs écrans le liront, et la logique devra être testable sans widgets. Le cahier des charges (`docs/CONTEXT.md`, section 4) recommande Riverpod.

## Décision

À partir de P1, l'état applicatif Flutter est géré avec **Riverpod** (paquet `flutter_riverpod`).

- Le `EngineClient` est exposé par un provider unique. Les tests le remplacent par un faux (override) sans toucher aux widgets.
- La logique d'état (projet, éditeur, export) vit dans des notifiers Riverpod, testables avec un `ProviderContainer`, sans `BuildContext`.
- Les widgets restent petits et sans logique métier (règle de `CLAUDE.md`). Ils lisent l'état et transmettent les actions.
- Le générateur de code de Riverpod (`riverpod_generator`, `build_runner`) n'est pas adopté pour l'instant : il ajoute des dépendances de développement et une étape de génération. Ce choix sera rediscuté si le nombre de providers le justifie.

Le paquet sera ajouté au début de P1, une fois sa version exacte validée par le responsable du projet, conformément à la règle « aucune nouvelle dépendance sans accord ». P0 n'en a pas besoin.

## Conséquences

- Une dépendance de plus, maintenue par la communauté Flutter, largement utilisée et sans service externe. Elle est purement Dart, donc sans impact sur le moteur natif ni sur le futur moteur iOS.
- Les contrôleurs de `poc_lab` ne sont pas migrés : l'écran de test sera supprimé ou remplacé en P1.
- Le schéma de `PreviewLabController` et `ExportLabController` (abonnement au flux d'événements, filtrage par identifiant, conservation des événements reçus pendant l'appel de création) sera repris dans les notifiers de P1. C'est un comportement exigé par le contrat (`docs/ARCHITECTURE.md`), pas un détail de l'écran de test.
