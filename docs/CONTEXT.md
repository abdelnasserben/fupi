# Fupi : document de contexte

> Document de référence du projet. Il décrit ce que Fupi doit être, comment il est construit et dans quel ordre. Les règles opérationnelles pour l'assistant de code sont dans `CLAUDE.md` à la racine. Les décisions techniques détaillées sont dans `docs/decisions/`.
>
> Version 2 du 9 décembre 2026. Révision du cahier des charges initial.

---

## 1. Le produit en bref

Fupi est une application mobile de montage de vidéos courtes pour les créateurs qui publient sur TikTok, Instagram Reels, YouTube Shorts et Facebook Reels. Elle doit permettre d'importer, monter et exporter une vidéo verticale de bonne qualité en quelques minutes, sans formation.

| Élément | Valeur |
|---|---|
| Nom | Fupi, qui signifie « court » en swahili (anciennement Clipora) |
| Plateformes | Android d'abord, iOS ensuite |
| Marché | International. Anglais et français en priorité |
| Modèle économique | Freemium : publicité non intrusive, abonnements Plus et Pro |
| Budget initial | Moins de 500 USD |
| Objectif à moyen terme | 3 000 USD de revenu mensuel (ambition, pas garantie) |
| Développement | Un développeur, sous Windows, avec Flutter, Android Studio, VS Code et Claude |

**Public cible** : créateurs indépendants, influenceurs débutants et intermédiaires, petits commerçants qui font leurs propres vidéos, particuliers qui trouvent les outils professionnels trop compliqués.

**Positionnement** : un éditeur simple, rapide et fiable, pensé pour le format vertical. Fupi ne cherche pas à égaler CapCut. Il gagne par la clarté de l'interface, la stabilité et la qualité de l'export. Une fonctionnalité de moins vaut mieux qu'une fonctionnalité instable.

---

## 2. Principes non négociables

1. **Qualité avant quantité.** Une fonctionnalité n'est ajoutée que si elle est stable, utile et bien intégrée.
2. **Simplicité.** Un nouvel utilisateur doit savoir importer, modifier et exporter sans aide.
3. **Performance.** Pas de blocage, pas de plantage, pas de consommation mémoire excessive, **jamais de perte de travail**.
4. **Confidentialité.** Tout traitement vidéo est local. Aucune vidéo ne quitte l'appareil sans action explicite de l'utilisateur. Toute fonctionnalité cloud doit être identifiée, justifiée et documentée.
5. **Évolutivité.** L'architecture doit accueillir de nouvelles fonctionnalités sans réécriture.
6. **Sobriété.** Chaque dépendance et chaque service payant doit être justifié techniquement et économiquement.
7. **Progressivité.** Chaque version apporte une amélioration réelle et maîtrisée. Rien n'est présenté comme disponible s'il n'est pas terminé.

---

## 3. Architecture technique

### 3.1. Répartition des rôles

```text
┌──────────────────────────── Flutter (Dart) ────────────────────────────┐
│  UI, navigation, état de l'éditeur, modèle de projet, sauvegarde JSON  │
│  Affichage de la prévisualisation via un widget Texture                │
└───────────────┬───────────────────────────────────▲────────────────────┘
                │ MethodChannel (commandes)         │ EventChannel (progression, états, erreurs)
┌───────────────▼───────────────────────────────────┴────────────────────┐
│                     Moteur natif Android (Kotlin)                      │
│  Prévisualisation : Media3 CompositionPlayer rendu dans une Surface    │
│  Export : Media3 Transformer vers MP4                                  │
│  Accès aux médias : URI content://, MediaStore                         │
└────────────────────────────────────────────────────────────────────────┘
```

**Flutter décrit, le natif exécute.** Flutter détient le modèle du projet (clips, découpes, vitesse, recadrage, textes, audio). Il l'envoie sous forme de structure sérialisée au moteur natif, qui en construit une `Composition` Media3. La même composition sert à la prévisualisation et à l'export. C'est ce qui garantit que l'utilisateur exporte exactement ce qu'il a vu.

Côté iOS (P5), le moteur natif sera réimplémenté avec AVFoundation derrière le même contrat de canaux. Le code Flutter ne doit donc jamais dépendre d'un détail propre à Android.

### 3.2. Prévisualisation

C'est la brique la plus risquée du projet, et non l'export.

- Approche retenue : le moteur natif enregistre une texture via le `TextureRegistry` de Flutter, et un `CompositionPlayer` Media3 rend la composition dans la `Surface` associée. Flutter l'affiche avec le widget `Texture` et superpose ses propres contrôles.
- `CompositionPlayer` est encore expérimental dans Media3 (introduit en 1.9.0). Il faut épingler la version de Media3 et tester chaque montée de version.
- Solution de repli si `CompositionPlayer` se révèle instable : un `ExoPlayer` par clip avec `setVideoEffects`, et un enchaînement des clips géré par le moteur natif. Moins fidèle, mais éprouvé.
- La faisabilité de la prévisualisation est un critère de sortie de P0.

### 3.3. Export

- Media3 Transformer, conteneur MP4, H.264 et AAC par défaut pour une compatibilité maximale.
- Le Transformer est créé et utilisé sur un thread doté d'un Looper. La progression est obtenue par interrogation périodique de `getProgress()` et relayée vers l'EventChannel.
- Le fichier est d'abord écrit dans le stockage propre à l'application, puis copié dans la galerie via MediaStore. Un export annulé ou échoué ne laisse aucun fichier partiel.
- Les profils de qualité proposés sont adaptés aux capacités de l'appareil (résolution maximale décodable et encodable).

### 3.4. Modèle de projet et persistance

- Un projet est un fichier JSON stocké dans le répertoire documents de l'application, avec un champ `schemaVersion` obligatoire dès la première version.
- Toute évolution du schéma s'accompagne d'une fonction de migration de la version N vers N+1, couverte par des tests. Un projet créé en P1 doit s'ouvrir dans toutes les versions ultérieures.
- Sauvegarde automatique après chaque modification significative, avec écriture atomique (fichier temporaire puis renommage) pour ne jamais corrompre un projet.
- Les médias sont référencés par URI. Si un média n'est plus accessible, le projet s'ouvre quand même et signale le média manquant au lieu de planter.

### 3.5. Texte et éléments visuels

Pour garantir que le texte exporté soit identique au texte prévisualisé, le texte est rendu par Flutter en image (même widget, même police), puis transmis au moteur natif sous forme de bitmap pour un `BitmapOverlay` Media3. On évite ainsi d'avoir deux moteurs de rendu de texte qui divergent.

### 3.6. Principes de code

Séparation des responsabilités, modules faiblement couplés, gestion centralisée des erreurs, tests des fonctionnalités critiques, décisions importantes consignées en ADR dans `docs/decisions/`. Aucune bibliothèque n'est ajoutée parce qu'elle est populaire.

### 3.7. Organisation du dépôt

```text
fupi/
├── CLAUDE.md
├── README.md
├── android/app/src/main/kotlin/   moteur vidéo natif
├── lib/
│   ├── app/                       point d'entrée, thème, navigation
│   ├── core/                      erreurs, canaux natifs, services transverses
│   ├── features/<fonctionnalité>/ créés au fur et à mesure des besoins
│   └── shared/                    widgets et utilitaires communs
├── test/
├── integration_test/
└── docs/
    ├── CONTEXT.md                 ce document
    ├── ARCHITECTURE.md            contrat des canaux, modèle de données
    ├── ROADMAP.md                 état d'avancement des phases
    ├── RELEASES.md                historique des versions publiées
    ├── decisions/                 ADR numérotés
    └── testing/                   plans et résultats de tests sur appareils
```

Aucun dossier n'est créé par anticipation.

---

## 4. Décisions à prendre

Ces choix doivent être tranchés au moment indiqué et consignés en ADR. Les recommandations ci-dessous sont celles à retenir sauf raison contraire documentée.

| Sujet | Quand | Recommandation |
|---|---|---|
| Nom du package Android | Début de P0 | Un identifiant stable lié à l'éditeur, par exemple `com.<domaine>.fupi`. Il est définitif après la première publication. |
| `minSdk` | Début de P0 | Android 8.0 (API 26). Les encodeurs matériels y sont nettement plus fiables, et la perte d'audience est marginale pour une cible de créateurs. |
| Version de Media3 | Début de P0 | Dernière version stable, épinglée. Montée de version uniquement après test de la prévisualisation et de l'export. |
| Gestion d'état Flutter | Fin de P0 | Riverpod. Testable, sans dépendance au `BuildContext`, adapté à un état d'éditeur complexe. |
| Accès durable aux médias | Avant P1 | Demander une permission persistante sur l'URI quand le sélecteur le permet. Sinon, signaler le média manquant à la réouverture. Pas de copie systématique des vidéos, trop coûteuse en stockage. |
| Schéma JSON du projet | Avant P1 | Voir 3.4. Documenté dans `ARCHITECTURE.md`. |
| Compte Google Play | Avant la fin de P1 | Compte **organisation** au nom de la société éditrice si elle peut obtenir un numéro D-U-N-S. Un compte personnel récent impose un test fermé préalable (voir section 6). |

---

## 5. Phases du projet

Les phases sont des jalons de maturité, sans date. Une phase n'est terminée que lorsque **tous** ses critères de sortie sont vérifiés et consignés. La phase en cours est indiquée dans `CLAUDE.md` et `docs/ROADMAP.md`.

### P0 : validation technique (prototype interne, jamais publié)

**But** : prouver que les deux briques à risque fonctionnent avant de construire l'interface.

**Périmètre**
- Projet Flutter et moteur Kotlin reliés par MethodChannel et EventChannel.
- Sélection d'une vidéo sur l'appareil et transmission de son URI.
- Prévisualisation d'une composition simple dans Flutter : deux clips découpés lus à la suite.
- Export de cette composition en MP4 avec progression, annulation et gestion des erreurs.

**Critères de sortie**
- Compilation debug et release réussies.
- Fonctionnement vérifié sur au moins un appareil Android physique.
- La prévisualisation de deux clips découpés est fluide et fidèle.
- Le fichier exporté est lisible et correspond à la prévisualisation.
- La progression remonte correctement, l'annulation fonctionne et ne laisse pas de fichier partiel.
- Les erreurs courantes (fichier illisible, espace insuffisant, format non supporté) sont signalées proprement.
- Les décisions de début de P0 (section 4) sont consignées en ADR.

### P1 : MVP, première version publique (1.0.0)

**But** : un produit limité mais fiable, qu'un vrai utilisateur peut adopter.

**Périmètre**
- **Accueil** : nouveau projet, projets récents, accès à la galerie.
- **Projets** : import d'une ou plusieurs vidéos, sauvegarde automatique, reprise, suppression, gestion des médias manquants.
- **Montage** : découpe, division, suppression, réorganisation des clips, recadrage, formats 9:16, 1:1 et 16:9, vitesse simple.
- **Audio** : ajout d'une piste locale, volume, suppression du son original.
- **Texte** : ajout, couleur, taille, position, sélection de polices sous licence commerciale.
- **Export** : MP4, plusieurs profils de qualité, progression, annulation, enregistrement dans la galerie.
- **Expérience** : interface cohérente, états d'attente, permissions expliquées, messages d'erreur compréhensibles, interface en anglais et en français.

**Critères de sortie**
- Toutes les fonctionnalités ci-dessus opérationnelles sur plusieurs appareils de gammes différentes.
- Un projet sauvegardé se rouvre à l'identique, y compris après fermeture forcée de l'application.
- Aucune erreur ne provoque de fermeture inattendue.
- Tests automatisés de la logique critique et tests de régression passés.
- Politique de confidentialité, fiche Play Store et formulaire de sécurité des données prêts.
- Checklist de publication (section 6) entièrement validée.

### P2 : version enrichie

**But** : rendre le montage plus agréable et plus compétitif.

**Pistes** : transitions, filtres, réglages de luminosité, contraste et saturation, animations de texte, polices supplémentaires, fondus audio, vitesse plus précise, timeline et prévisualisation améliorées, modèles de montage simples, optimisation du moteur.

**Critères de sortie** : nouvelles fonctionnalités stables, aucune régression de P1, projets P1 ouverts sans perte, performances au moins égales.

### P3 : version créateurs

**But** : servir les créateurs réguliers sans perdre les débutants.

**Pistes** : sous-titres automatiques par reconnaissance vocale, synchronisation texte et voix, effets avancés, modèles personnalisables, keyframes si pertinent, multipiste amélioré, bibliothèque d'éléments graphiques.

**Condition préalable** : toute fonctionnalité d'IA fait l'objet d'une étude écrite couvrant coût par utilisateur, performances sur appareil, confidentialité et dépendance à des API externes. La reconnaissance vocale sur l'appareil est à privilégier.

**Critères de sortie** : fonctionnalités réellement utilisables, coûts d'exploitation mesurés et maîtrisés, services externes sécurisés, interface toujours simple pour un débutant.

### P4 : monétisation

**But** : des revenus durables sans dégrader l'expérience.

**Offres**
- **Gratuit** : fonctionnalités essentielles, limites raisonnables sur les fonctions avancées, publicité non intrusive (jamais pendant le montage).
- **Fupi Plus** : sans publicité, limitations levées, ressources supplémentaires.
- **Fupi Pro** : outils avancés et ressources premium pour créateurs réguliers.

Les tarifs sont fixés à partir des marchés visés et de la disposition réelle à payer, avec des prix localisés.

**Périmètre technique** : publicité, abonnements via Google Play Billing, gestion des droits, restauration des achats, écran des offres, suivi des conversions, de la rétention et des revenus.

**Critères de sortie** : conformité aux politiques publicitaires et de facturation, abonnements et restauration fiables, droits premium correctement appliqués, différences entre offres claires pour l'utilisateur, revenus et coûts mesurables.

### P5 : iOS et internationalisation

**But** : ouvrir un second écosystème et élargir les marchés.

**Périmètre** : moteur iOS en AVFoundation derrière le même contrat de canaux, harmonisation de l'expérience, langues supplémentaires, accessibilité, distribution App Store.

**Contrainte** : la compilation et la publication iOS nécessitent un Mac ou un service de build macOS dans le cloud. Ce coût est à prévoir.

**Critères de sortie** : fonctionnalités essentielles disponibles sur iOS, qualité d'export équivalente, projets bien gérés sur chaque plateforme, règles Apple respectées.

### P6 : maturité

Évolution continue selon les retours et les indicateurs. Pistes possibles, sans engagement : assistance IA au montage, suppression d'arrière-plan, amélioration automatique de l'image, sous-titres multilingues, synchronisation cloud facultative, collaboration.

---

## 6. Publication

### 6.1. Versions

Numérotation selon Semantic Versioning. P0 correspond à `0.x`, P1 à `1.0.0`. Les phases suivantes incrémentent la version mineure ou majeure selon l'ampleur des changements. Chaque version publiée est documentée dans `docs/RELEASES.md` avec ses nouveautés, corrections, limitations connues et la procédure de retour arrière.

### 6.2. Checklist avant chaque publication

Une version n'est jamais publiée simplement parce que son développement est terminé.

- [ ] Build release réussi et signé.
- [ ] Fonctionnalités principales testées sur plusieurs appareils physiques.
- [ ] Projets des versions précédentes ouverts sans perte.
- [ ] Permissions Android vérifiées et justifiées.
- [ ] Mémoire, performances et gestion des erreurs vérifiées.
- [ ] Confidentialité et formulaire de sécurité des données à jour.
- [ ] Licences de toutes les ressources intégrées (polices, musiques, graphismes) vérifiées pour un usage commercial.
- [ ] Règles Google Play (ou App Store) respectées.
- [ ] Limitations connues documentées.

### 6.3. Contraintes Google Play à anticiper

- L'inscription au Play Console coûte 25 USD, une seule fois.
- Un compte **personnel** récent doit faire tourner un test fermé avec au moins 12 testeurs inscrits sans interruption pendant 14 jours avant de pouvoir demander l'accès à la production. Le test interne ne compte pas.
- Un compte **organisation** n'est pas soumis à cette obligation, mais demande une vérification de l'entreprise (numéro D-U-N-S), qui peut prendre plusieurs semaines.
- Dans les deux cas, ces démarches doivent commencer pendant P1, pas après.

---

## 7. Indicateurs de réussite

Le succès ne se mesure pas au nombre de fonctionnalités. Les indicateurs sont introduits progressivement, sans alourdir les premières versions.

- **Produit** : taux de sessions sans plantage, durée moyenne d'export, qualité des fichiers, couverture des appareils.
- **Utilisateurs** : installations, utilisateurs actifs quotidiens et mensuels, rétention à 1, 7 et 30 jours, projets créés, vidéos exportées, note sur le store.
- **Commercial** (à partir de P4) : conversion vers les abonnements, revenus publicitaires et d'abonnement, revenu moyen par utilisateur, coût d'acquisition, rentabilité.

Dès P1, seuls la stabilité (rapports de plantage) et les indicateurs de base du Play Console sont nécessaires. Aucun outil d'analyse tiers n'est ajouté sans décision documentée et mention dans la politique de confidentialité.

---

## 8. Évaluer une nouvelle fonctionnalité

Avant d'ajouter une fonctionnalité, répondre par écrit :

1. Quel problème réel résout-elle, et pour qui ?
2. Est-elle cohérente avec le positionnement « simple et fiable » ?
3. Son coût de développement et de maintenance est-il justifié par sa valeur ?
4. Introduit-elle une dépendance, un coût récurrent ou un traitement hors de l'appareil ?
5. Peut-elle dégrader les performances ou fragiliser l'existant ?
6. Est-elle gratuite ou premium ?
7. Est-elle nécessaire pour la prochaine version, ou peut-elle attendre ?

---

## 9. Consignes pour tout assistant IA

Ce document fixe le cadre. Les règles de travail détaillées sont dans `CLAUDE.md`. En résumé :

- Respecter la phase en cours et ne pas anticiper les suivantes sans demande.
- Ne rien considérer comme terminé sans validation réelle, et dire clairement ce qui n'a pas été testé.
- Préserver les fonctionnalités validées et la compatibilité des projets existants.
- Signaler toute contradiction entre une demande et l'architecture décrite ici.
- Ne pas imposer de calendrier.
- Préférer une application réellement publiable à un prototype artificiellement complet.

**Règle fondamentale** : Fupi se construit comme un vrai produit commercial, version après version, chacune fiable, testée et publiable. Le but est une application que les gens ont envie d'installer, d'utiliser régulièrement et, à terme, de payer.
