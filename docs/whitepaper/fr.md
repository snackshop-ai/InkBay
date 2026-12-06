# INKBAY — Livre blanc

**Version 2.0 — décembre 2026**

**Document de référence :** anglais (`en`). Les onze autres langues figées sont des traductions complètes de ce texte. En cas de divergence entre une traduction et ce document, ce document fait foi.

**Périmètre :** le produit, la monnaie, le système de séquestre et de révision, le système de langues et les règles d'exploitation d'INKBAY.

**Ce qui a changé depuis la v1.0 :** cette édition correspond au client livré. Les changements principaux sont la porte de recensement des modérateurs par langue et la file de signalements en attente, le conseil aveugle avec vacations de 24 heures, le quatrième motif de signalement `Other (self-written)`, le flux de signalement de traduction, la session d'évaluation de recrutement (base de 200 INK, 2 INK par révision, 10 jours), la fenêtre de recours de 72 heures et les certificats de modérateur mono-langue.

---

## 0. Résumé exécutif

INKBAY est une plateforme de lecture et de création de fiction longue, construite autour de exactement deux formats de contenu : `NOVEL` (fiction textuelle) et `COMIC` (fiction illustrée). Il n'existe aucune couche audio d'aucune sorte. Ni narration, ni synthèse vocale, ni chemin d'import audio, ni lecteur audio, ni bouton d'écoute. Le contrat de contenu se limite au texte et à l'art séquentiel.

INKBAY se paie en Pi et tient ses comptes en INK à un taux fixe de **100 INK = 1 Pi**. L'INK n'est pas un jeton de plateforme et n'est jamais offert. Il est créé uniquement lors d'un dépôt de Pi (1 Pi devient 100 INK) et détruit uniquement lors d'un retrait (100 INK redeviennent 1 Pi, moins 0.01 Pi de frais de réseau). Il n'y a ni airdrop, ni bonus de bienvenue, ni minage, ni rendement de staking, ni émission de récompenses. Chaque remboursement, prix, libération de séquestre et partage de modération est payé avec de l'INK qui existe déjà dans le grand livre.

La règle de revenus est publique et fixe : **90% de chaque déblocage de chapitre payant vont au côté créateur, 9% à l'exploitation de la plateforme et 1% au programme d'invitation.** La commission brute de la plateforme est de 10%, et la commission d'invitation de 1% est prélevée sur cette commission au lieu d'être ajoutée par-dessus. Lorsque le chapitre appartient à une traduction, l'auteur et le traducteur partagent les 90% du créateur selon la répartition que l'auteur a publiée dans l'annonce de recrutement — part du traducteur de 10% à 80% par pas de 1 point, l'auteur recevant le reste. Les 10% de la plateforme ne changent jamais.

La confiance est garantie par de l'argent, pas par des promesses. Publier une histoire bloque **1,000 INK en séquestre pendant 90 jours** — un dépôt de **200 INK** est bloqué lors d'une candidature à la traduction et sert aussi d'amorce à sa cagnotte d'évaluation. Déposer un signalement de lecteur contre une œuvre originale bloque **20 INK**. Émettre un vote de modérateur bloque **5 INK**. Émettre un vote de réviseur dans une évaluation de recrutement bloque **2 INK**. Déposer un recours bloque **100 INK**. Une violation confirmée entraîne la perte du séquestre de l'histoire et le partage de la cagnotte résultante **à 20% pour les signalants corrects et 80% pour les réviseurs corrects** ; chaque lecteur ayant payé pour l'œuvre concernée est remboursé intégralement. Les revenus de déblocage restent bloqués **90 jours**, ce qui correspond exactement à la fenêtre pendant laquelle une violation peut être constatée et l'argent récupéré.

La capacité de modération est une porte, pas une hypothèse. Le Centre de signalements d'une langue ne s'ouvre que lorsque **au moins 20 certificats de modérateur `ACTIVE` mono-langue** existent pour cette langue. Jusque-là, les signalements valides attendent dans une **file en attente** — aucun dépôt n'est prélevé, l'œuvre reste entièrement visible, et il n'y a pas d'attente maximale ; la file s'active dès que le recensement est atteint. Les dossiers ouverts sont tranchés par un **conseil aveugle** dont les sièges sont tirés selon le niveau de rang, chaque siège votant à l'intérieur d'une **vacation de 24 heures**.

Les trois couches de langue sont strictement séparées. La **couche 1** est la langue de l'interface, modifiable instantanément dans le Profil parmi douze langues figées. La **couche 2** est la certification : certificats de langue maternelle, certificats de traducteur par paire de langues ordonnée, certificats d'évaluateur et certificats de modérateur mono-langue. La **couche 3** est la langue de l'œuvre : la langue d'origine déclarée par l'auteur et la langue cible de chaque traduction. Changer une couche ne change jamais les autres.

La qualité est produite par des personnes qui ont prouvé leur maîtrise linguistique et qui ont de l'argent en jeu. Les traducteurs obtiennent un certificat directionnel, puis passent une session d'évaluation payante, anonyme et de dix jours. Les évaluateurs obtiennent un certificat de langue maternelle avant de pouvoir passer l'examen d'évaluateur. Les modérateurs passent un examen de douze questions, détiennent un certificat dans exactement une langue, et sont classés selon la justesse et la ponctualité de leurs vacations passées. Les auteurs ne peuvent ni modérer, ni évaluer, ni miser sur leur propre œuvre, et les traducteurs sous contrat d'une œuvre ne peuvent pas non plus la modérer ni miser dessus.

INKBAY est d'abord livré comme un client Godot complet qui démontre l'ensemble des règles sur des soldes simulés, puis comme un service hébergé avec une passerelle de règlement Pi réelle, un grand livre en partie double et une modération auditée. Le livre blanc décrit les deux : les règles sont identiques, seule la garde du Pi change.

---

## 1. Principes de conception

Huit règles contraignent chaque décision produit. Elles sont énumérées ici parce que chaque section suivante en découle.

1. **Deux formats, pas d'audio.** Seuls `NOVEL` et `COMIC` existent. Toute charge utile contenant des clés audio est rejetée par le validateur de contenu. L'audio n'est pas une fonction désactivée ; il est hors du produit.
2. **Un seul taux, une seule direction d'émission.** 100 INK valent toujours 1 Pi. L'INK n'est frappé que contre un dépôt de Pi confirmé et brûlé qu'au retrait. Il n'existe pas de seconde voie d'émission.
3. **Aucune récompense inventée.** Promotions, certificats, examens, parrainages, staking et modération ne créent jamais d'INK. Ils redistribuent de l'INK qui existe déjà, ou ne paient rien.
4. **L'argent est un grand livre, pas une colonne.** Chaque variation de solde est une transaction équilibrée en partie double avec une clé d'idempotence. Aucun chemin de code n'exécute `balance = balance + x`.
5. **La confiance coûte un dépôt.** Tout ce qui peut nuire à un autre participant — publier, traduire, signaler, voter, faire recours — exige un dépôt remboursable ou perdable. Des révisions qui ne coûtent rien ne font rien vérifier.
6. **Les humains décident, l'argent filtre, la capacité fait porte.** L'automatisation prépare les dossiers, anonymise les identités et fait respecter les délais ; un dossier n'est jamais ouvert sans assez de modérateurs certifiés pour le trancher ; des personnes à la compétence linguistique certifiée et aux intérêts engagés décident des résultats.
7. **Les langues sont des états séparés.** Langue de l'interface, langue de certification et langue de l'œuvre sont trois choses différentes et ne sont jamais fusionnées en un seul réglage.
8. **Des constantes publiées.** Chaque taux, dépôt, délai et seuil de ce document est une constante produit, visible dans l'interface là où il s'applique. En modifier une est un événement de gouvernance versionné, pas un ajustement silencieux.

---

## 2. Vue d'ensemble du produit

INKBAY compte cinq types de participants, et un compte peut cumuler plusieurs rôles.

- Les **lecteurs** découvrent des œuvres, lisent les chapitres gratuits, débloquent les chapitres payants avec de l'INK, laissent des pourboires aux auteurs, suivent des histoires, signalent des œuvres originales (dépôt de 20 INK) et signalent la qualité des traductions (sans dépôt), et misent de l'INK sur les œuvres auxquelles ils croient.
- Les **auteurs** publient des œuvres `NOVEL` ou `COMIC`, fixent un prix de déblocage par chapitre, détiennent un séquestre de 1,000 INK par œuvre, recrutent des traducteurs, gèrent les traductions de leur propre œuvre, et peuvent faire recours une fois par dossier contre une violation confirmée.
- Les **traducteurs** détiennent un certificat directionnel de traducteur, postulent aux annonces de recrutement avec un dépôt de 200 INK, passent derrière des sessions d'évaluation anonymes, signent un contrat de répartition et livrent des chapitres traduits. Un traducteur peut aussi être signalé pour la qualité de sa traduction et dispose d'une fenêtre de 72 heures pour accepter ou faire recours.
- Les **évaluateurs** détiennent un certificat de langue maternelle plus un certificat d'évaluateur, et notent les traductions candidates dans des sessions anonymes de 10 jours avec un dépôt de 2 INK par révision.
- Les **modérateurs** détiennent un certificat de modérateur mono-langue, votent dans des conseils aveugles avec une mise de 5 INK par dossier, travaillent en vacations de 24 heures, et sont promus ou rétrogradés selon la justesse et la ponctualité de leur historique de décisions.

La boucle centrale est la suivante : un auteur publie une œuvre et bloque 1,000 INK ; les lecteurs lisent les chapitres gratuits et débloquent les chapitres payants ; les revenus de déblocage sont bloqués 90 jours puis libérés vers le côté créateur ; un traducteur peut être recruté pour une autre langue, et les lecteurs de cette langue débloquent l'édition traduite selon les mêmes règles ; les signalements, recours et révisions de qualité peuvent interrompre la boucle à tout moment, et l'argent ne circule que par les chemins décrits dans ce document.

Rien chez INKBAY n'est libellé dans une seconde monnaie. Pas de monnaie premium, pas de points, pas de gemmes, pas de crédit créateur séparé. Une unité de compte, un taux fixe.

---

## 3. Architecture du produit

### 3.1 Modèle de contenu

Une **œuvre (work)** est l'objet de niveau supérieur. Elle porte un titre, une couverture au format 2:3, un genre, un format de contenu (`NOVEL` ou `COMIC`), une langue d'origine, un synopsis et un état de publication.

Sous l'œuvre se trouvent les **chapitres**. Un chapitre `NOVEL` est un ensemble ordonné de blocs de texte ; un chapitre `COMIC` est un ensemble ordonné d'images de page avec des superpositions de texte facultatives. Les deux partagent les mêmes règles commerciales : un chapitre a un prix de déblocage en INK, où zéro signifie gratuit, et un chapitre peut être verrouillé, débloqué ou retiré.

Une **traduction (translation)** est une œuvre dérivée. Elle référence l'œuvre source, déclare une langue cible, et possède sa propre liste de chapitres, ses propres prix de déblocage et ses propres droits de lecture. Un lecteur qui a débloqué l'édition vietnamienne ne possède pas l'édition japonaise ; chaque édition est un achat distinct.

Les droits de lecture sont l'unique source de vérité des droits de lecture. Au moment de lire, aucun indicateur « ce chapitre est-il gratuit » n'est consulté au-delà de la vérification du droit et du prix du chapitre. Le contenu lui-même est livré page par page via des liens signés de courte durée liés au compte et à la session du lecteur, et chaque livraison est journalisée pour le filigrane forensique.

### 3.2 Expérience du lecteur

La surface du lecteur est organisée en cinq destinations.

**Explorer** affiche le solde disponible, une cloche de notifications avec un badge de non-lus, la recherche, les filtres de format (`All`, `NOVEL`, `COMIC`), les filtres de genre, les filtres de langue, un bloc `Top Stake` et un bloc `Most Read`. Les cartes d'œuvre affichent le titre, l'auteur, la langue, le format, la fourchette de prix et le signal de lecture. La cloche liste les notifications actionnables, les marque comme lues et route chacune vers l'écran auquel elle appartient ; les entrées individuelles peuvent être rejetées.

**Bibliothèque** conserve les œuvres enregistrées et les lectures en cours, et c'est là que s'affichent les confirmations de déblocage et de mise.

**Page de l'œuvre** présente la couverture, le synopsis, la liste des chapitres, le prix de déblocage par chapitre, enregistrer/suivre, `Apply as translator`, `Unlock`, `Stake`, `Report` et, pour les éditions traduites, `Report a translation problem`.

**Lecteur** présente le chapitre, la navigation entre chapitres, les contrôles de taille de police `A−` et `A+`, et une seule rangée d'actions sous la navigation des chapitres : `Unlock now · x INK`, `Top up INK`, `Tip`, `Stake`, `Report` et `Highlight & report a translation error`. La suppression de la copie et un filigrane par session sont toujours actifs.

**Portefeuille** est décrit à la section 3.7.

Les chapitres gratuits sont lisibles sans solde. Un chapitre verrouillé affiche son prix et se débloque immédiatement si le solde suffit, ou propose une recharge s'il ne suffit pas. La progression de lecture, la taille de police, l'interligne, le fond et le mode de page sont enregistrés par compte et synchronisés entre appareils.

### 3.3 Studio de l'auteur

Le Studio de l'auteur comporte quatre onglets : **Vue d'ensemble**, **Œuvres**, **Traduction** et **NFT**. Aucun onglet ne porte de badge numérique ; les compteurs vivent à l'intérieur de chaque onglet.

Créer une œuvre collecte le format, le genre, une couverture 2:3, la langue d'origine, le synopsis et le contenu, puis publie en une seule action : `Publish & lock 1,000 INK (90 days)`. Le dépôt est prélevé sur le solde disponible de l'auteur ; ce n'est pas une commission et il est restitué intégralement après 90 jours sans incident.

Modifier une œuvre couvre les métadonnées, la sélection des chapitres, le prix de déblocage et la langue d'origine. La langue d'origine est verrouillée après publication parce que les certificats, les traductions et les répartitions de revenus en dépendent.

L'écriture de chapitres prend en charge des brouillons qui survivent à la navigation, le comptage des mots, la publication programmée et la soumission. Chaque chapitre passe par le validateur de contenu, qui rejette les clés audio, les corps vides, les pages de comic malformées et les charges utiles interdites.

L'onglet Traduction liste les annonces de recrutement créées par ce compte, avec un filtre par œuvre, et expose la liste des candidats, le rapport d'évaluation et les deux actions de contrat décrites à la section 3.4.

### 3.4 Marché de la traduction

Un auteur ouvre une annonce de recrutement pour l'une de ses propres œuvres. L'annonce déclare l'œuvre, la langue source lue depuis l'œuvre, la langue cible, le prix de déblocage attendu, le chapitre utilisé comme test et la répartition des revenus offerte au traducteur par pas de 1 point de 10% à 80%. Les 10% de la plateforme sont fixes et ne font pas partie de la négociation.

La répartition est modifiable tant qu'aucun traducteur n'a été formellement engagé. Une fois un traducteur sélectionné, la répartition est verrouillée pour cette édition linguistique.

Un traducteur postule en soumettant le chapitre test accompagné d'un **dépôt de 200 INK**. L'éligibilité exige un certificat de traducteur `ACTIVE` pour la paire ordonnée exacte, et l'auteur de l'œuvre ne peut pas postuler pour la traduire. Les candidatures attendent dans une file pendant **30 jours** ; quitter la file ou la laisser expirer rembourse les 200 INK intégralement. Le retrait avant l'ouverture d'une session est toujours disponible.

Lorsque l'auteur ouvre une session d'évaluation, les 200 INK du candidat sélectionné deviennent la base de la cagnotte de session décrite à la section 6.3. L'auteur voit, par candidat : la médiane agrégée des scores, la décision de consensus (`Pass`, `Needs revision`, `Fail`), le nombre de révisions valides et le résultat de l'échantillon du candidat — **pas** le texte des commentaires des évaluateurs dans leur langue maternelle, car l'auteur, par définition, ne lit pas cette langue. L'auteur sélectionne ensuite un traducteur, qui est engagé contre les 200 INK déjà détenus ; aucun montant supplémentaire n'est prélevé à la sélection.

Sélectionner un traducteur engage exactement les 200 INK déjà détenus ; l'auteur ne paie rien de plus lors de la sélection. Un candidat qui a attendu plus de 30 jours laisse un marqueur sur l'œuvre afin que l'auteur puisse ouvrir une nouvelle annonce de recrutement.

Après la signature, l'auteur peut **avertir** le traducteur, ce qui dépose un avis dans l'onglet responsabilité du traducteur, ou **résilier le contrat**. Si un deuxième signalement de qualité contre la même traduction est confirmé, seule la résiliation reste disponible.

Ouvrir une traduction à la vente exige un contrat actif avec une répartition publiée. Un chapitre traduit dont l'édition n'a ni contrat ni répartition est bloqué au déblocage avec l'état `split_unset`. INKBAY n'invente jamais de répartition par défaut 60/30.

### 3.5 Centre de révision (évaluation de recrutement)

Le Centre de révision note les traductions candidates pour les annonces de recrutement. L'accès exige un certificat d'évaluateur pour la langue évaluée, qui exige lui-même un certificat de langue maternelle actif pour la même langue.

Une session dure **10 jours**. L'identité du candidat est entièrement cachée aux évaluateurs. Chaque évaluateur dépose **2 INK** pour rejoindre la session, et chaque révision soumise doit noter les quatre critères — **fidélité, naturel, forme d'adresse et ton, absence de traduction automatique** — sur une échelle de 1 à 5, tirer une décision cohérente avec la médiane de la session, et porter un commentaire d'au moins 20 caractères. Les révisions éloignées de plus de 1.25 points de la médiane de consensus sont nulles. Les révisions sautées, négligentes (non authentifiées ou score de confiance inférieur à 70) ou non coopératives perdent leurs 2 INK au profit de la cagnotte.

La cagnotte est **200 INK (la mise de candidature du candidat) plus 2 INK par évaluateur en place**, et elle est distribuée aux évaluateurs valides conformes au consensus, pondérés par leur niveau : niveau 1 à 1,000‰ et niveau 2 à 1,500‰. Le niveau 2 exige un score de confiance d'au moins 90. Les parts sont arrondies vers le bas au centime, et le reste est enregistré comme excédent de réconciliation (`RCN-RV-*`). L'argent n'est jamais frappé : une session sans révision valide restitue chaque dépôt et rembourse le candidat.

La décision de l'auteur — embaucher, réviser ou rejeter — est prise à partir du rapport agrégé ; les commentaires individuels restent dans le Centre.

### 3.6 Centre de signalements

Le Centre de signalements héberge deux flux distincts : les **signalements contre des œuvres originales** et les **signalements contre des traductions**.

**Signalements d'œuvres originales.** Le formulaire propose quatre groupes de motifs tirés de l'origine de l'œuvre. Toute œuvre peut être signalée pour **violation des règles de contenu** et, lorsque le cas est confirmé, le séquestre de l'auteur finance la cagnotte de récompenses. Les œuvres présentées comme création originale ajoutent **droit d'auteur / copie non autorisée** ; les œuvres dont la source web2 revendiquée est falsifiée ajoutent **source falsifiée / usurpation d'identité**. La quatrième option, **Autre (texte rédigé par le signalant)**, exige que le signalant saisisse au moins 8 caractères décrivant la violation ; tous les signalements `Other` contre une même œuvre fusionnent en un seul dossier `Other reason` partagé, et le texte auto-rédigé est conservé par signalant. La soumission coûte un **dépôt de 20 INK**, prélevé lorsque le conseil du dossier est constitué.

**Signalements de traductions.** Un lecteur peut signaler un chapitre traduit précis pour **qualité de traduction** ou pour **Autre (texte rédigé par le signalant)** sans aucun dépôt. Les signalements contre la même œuvre et la même langue fusionnent en un seul dossier de traduction. Une violation confirmée y est d'abord transmise au traducteur — qui dispose de **72 heures** pour accepter le constat ou faire recours avec un examen par panel — puis seulement à l'auteur, dont les options sont un avertissement versé au dossier, ou la résiliation du contrat.

**Porte de capacité.** Le Centre de signalements d'une langue ne s'ouvre que lorsque **au moins 20 modérateurs détiennent des certificats `ACTIVE` mono-langue dans cette langue**. Les signalements déposés avant cela attendent dans une **file en attente** : aucun dépôt n'est retenu, l'œuvre reste visible, et il n'y a pas d'expiration. L'activation se fait automatiquement — à la prochaine soumission, un changement d'effectif, un changement de certification ou un traitement planifié — et la fenêtre de prélèvement de 30 jours de chaque signalement en file démarre simultanément. Un signalant dont le solde est insuffisant à l'activation bénéficie d'un **délai de grâce de recharge de 14 jours** ; un emplacement qui ne peut toujours pas payer est annulé et exclu du seuil des cinq lecteurs, sans perte d'argent puisqu'aucun n'était retenu.

**Traitement des dossiers.** Cinq lecteurs distincts en 30 jours ouvrent un dossier, qui est ensuite tranché par un conseil aveugle (section 6.5). Les modérateurs ne voient que les dossiers de leur langue certifiée, jamais un dossier qu'ils ont signalé, jamais un dossier impliquant leur propre œuvre ou contrat, et toujours sous un code anonyme. Les modérateurs certifiés peuvent ouvrir le roster complet des signalements du dossier : chaque soumission, preuve, périmètre et horodatage, chacun étiqueté `Anonymous #N` — les identités des signalants ne sont jamais affichées, pas même aux modérateurs.

Les états sont explicites : `Collecting reports`, `Pending · center not open`, `Blind council · 24h per seat`, `Extended 48h · missing votes`, `Suspended · council could not conclude`, `Under appeal`, `Closed · violation`, `Closed · no violation`, `Removed · quorum not met`, `Violation confirmed · translator response`, `Appeal won · cleared`, et les états post-décision de l'auteur (`Reminded · contract kept`, `Contract terminated`).

### 3.7 Portefeuille

Le portefeuille comporte trois parties, toujours visibles ensemble :

1. **Actifs totaux** — disponible plus bloqué, avec un contrôle afficher/masquer.
2. **Solde disponible** — l'INK dépensable immédiatement, avec son équivalent en Pi et les actions `＋ Top up INK` et `↗ Withdraw Pi to my wallet`.
3. **Solde bloqué** — le total d'INK bloqué, le nombre d'éléments bloqués et une action `View details`.

L'INK bloqué réside dans des compartiments nommés : `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, la mise de candidature du traducteur (`translator_pool`), les sièges d'évaluation (`review_stake`) et la caisse de session (`review_pool`). Chaque ligne affiche son libellé, son montant, sa date de libération et son état.

La recharge prend un montant en INK, affiche la conversion en Pi avant confirmation et ne crédite l'INK qu'après vérification du paiement en Pi. Le retrait convertit l'INK disponible en Pi au taux fixe, prélève **0.01 Pi** de frais de réseau et envoie vers le portefeuille lié.

L'historique du grand livre propose deux filtres : cinq groupes de source (tout ; déblocage et invitation à 1% ; pourboire et recharge/retrait ; dépôt, évaluation et signalement ; mise et blocages de 90 jours) et huit états (tout ; disponible ; bloqué 90 jours ; en attente de recharge de réconciliation ; restitué après une violation ; récupéré ; terminé ; misé). Chaque ligne affiche le type de transaction, le montant en INK avec son signe, la conversion en Pi, la région de solde concernée, l'horodatage et le code de transaction. Appuyer sur une ligne explique le calcul, l'origine de l'INK réel, l'échéance de 90 jours ou de 48 heures et l'état courant. Les montants sont arrondis vers le bas à 0.01 INK. Les gains des auteurs et des traducteurs sont inscrits directement dans le solde bloqué de 90 jours et ne réduisent jamais le solde disponible.

### 3.8 Profil et réglages

Le Profil affiche l'identité, les badges, les certificats, les réglages de lecture, les réglages de notifications et le changement de compte. Les noms d'affichage sont uniques sur toute la plateforme : enregistrer un nom déjà pris est rejeté, sans distinction de casse.

La carte de langue se trouve dans Réglages. Elle affiche la langue actuelle de l'interface, son nom natif, son nom anglais et indique s'il s'agit d'une traduction complète ou d'une traduction par IA, et propose `Choose language`.

**Les réglages de langue et le livre blanc sont deux blocs séparés.** Juste sous `My certificates` se trouve un bloc `About the platform`, au-dessus de Réglages, qui contient le bouton `Whitepaper` ; il ne fait pas partie de la carte de langue. Il ouvre ce document dans la langue actuelle de l'interface, avec un avis indiquant que le texte anglais fait foi. Le bouton est présent dans les douze langues figées et ne change jamais lui-même la langue de l'interface.

Les réglages de lecture couvrent le fond par défaut (clair, sépia, sombre), la taille de police, l'interligne, le mode de lecture (défilement vertical ou page à page) et la note sur le filigrane anticopie. Les notifications sont controlled par un unique **interrupteur maître** (`Turn on notifications`, activé par défaut) ; lorsqu'il est actif, la cloche d'Explorer collecte les nouvelles parutions de chapitres, les avis d'étapes d'auteur, les résultats de signalements et de recours, et les variations de solde en INK, avec un badge de non-lus (plafonné à `9+`) et la lecture et la suppression par élément. Lier un code d'invitation est une action unique : une fois lié, la saisie et les raccourcis de commission sont retirés du Profil.

### 3.9 Architecture système

INKBAY est composé de six services aux responsabilités étroites.

- **Client.** Une application Godot 4.5 (livrée dans Summer Engine) fournit tous les écrans décrits ci-dessus, plus la lecture hors ligne des chapitres déjà débloqués. Le client ne décide jamais d'un solde ; il affiche l'état du serveur.
- **API catalogue et contenu.** Sert les œuvres, les métadonnées de chapitres, les droits de lecture et les pages de chapitres. Les corps de chapitres résident dans un stockage objet derrière un CDN ; l'API émet des URL signées de courte durée liées au compte et à la session.
- **Service de grand livre.** Un grand livre en partie double, en ajout seul. Chaque opération est une transaction avec une clé d'idempotence, et la somme des écritures est toujours nulle. Aucun point de terminaison n'écrit un solde directement.
- **Passerelle Pi.** Crée une référence de dépôt par compte, vérifie le Pi entrant par rapport à elle, crédite l'INK à 100 INK par Pi, met les retraits en file, déduit les 0.01 Pi de frais et enregistre l'identifiant de transaction on-chain.
- **Services de révision.** Le marché de la traduction, le Centre de révision et le Centre de signalements, chacun avec ses propres dépôts, délais, règles d'anonymat et piste d'audit.
- **Traitements.** Des tâches planifiées libèrent les revenus de 90 jours, libèrent le séquestre de l'histoire, ouvrent et ferment les sessions d'évaluation de 10 jours, exécutent les vacations de 24 heures des conseils et l'entonnoir de votes de 48 heures, font expirer les fenêtres de recours de 72 heures, activent les files en attente lorsqu'une langue atteint son recensement, règlent la dette de réconciliation et envoient les notifications.

Dans la version de démonstration livrée, le client fonctionne sur un magasin simulé avec les mêmes règles ; les soldes de démonstration et les événements on-chain n'impliquent jamais d'argent réel. La version hébergée remplace le magasin simulé par les services ci-dessus sans modifier aucune règle de ce document.

---

## 4. Les trois couches de langue

La langue est la source de confusion la plus fréquente dans un marché traduit ; c'est pourquoi INKBAY la sépare en trois couches qui ne s'écrivent jamais l'une dans l'autre.

### 4.1 Couche 1 — Langue de l'interface

La langue de l'interface est une propriété du lecteur, pas du contenu. Elle est stockée sous `app_language`, vaut `en` par défaut et change dès que le lecteur choisit une autre langue dans le Profil.

Douze langues sont figées et entièrement traduites : anglais, vietnamien, chinois, japonais, coréen, espagnol, français, allemand, portugais, russe, indonésien et thaï. Toute autre langue du catalogue mondial est proposée via une traduction par IA, derrière un avertissement explicite indiquant que la terminologie peut différer du texte anglais, avec un retour en un geste vers l'anglais et un repli sur l'anglais par clé lorsqu'une chaîne manque.

La langue de l'interface change la navigation, les boutons, les explications, les rubriques d'aide et ce livre blanc. Elle ne change rien à la langue maternelle du lecteur, à ses certificats, aux langues qu'il peut traduire ni à la langue d'une œuvre.

### 4.2 Couche 2 — Langues de certification

La certification est un ensemble d'accréditations séparées et directionnelles. Chaque examen est gratuit, ne paie rien, et fait attendre un délai de récupération plutôt qu'un frais après un échec.

**Certificat de langue maternelle.** Prouve qu'un compte peut lire et écrire une langue comme un natif. Douze questions en trois groupes pondérés, réussite à 80, minimum 90 secondes, et un délai de récupération de 72 heures avant nouvelle tentative. La réussite débloque l'examen d'évaluateur et le badge d'évaluateur natif pour cette langue.

**Certificat de traducteur.** Délivré par paire de langues ordonnée — chinois vers vietnamien est un certificat différent de vietnamien vers chinois. Treize questions en trois groupes (`NOVEL` craft ×5, `COMIC` craft ×5, politique ×3) pondérés 35/35/30, réussite à 80, et des catégories critiques (mauvaise direction, identité, conflit d'intérêts, émission) qui font échouer la tentative quel que soit le total. Les états sont `NOT_STARTED`, `PENDING_REVIEW` et `ACTIVE` ; une révision en attente bloque une nouvelle tentative.

**Certificat d'évaluateur.** Exige d'abord un certificat de langue maternelle actif pour la même langue. Douze questions en trois groupes pondérés 30/40/30 — règles de grille, pratique de notation, verdicts sur dossiers — réussite à 80, minimum 90 secondes, délai de récupération de 72 heures. Il ouvre le Centre de révision pour cette seule langue.

**Certificat de modérateur.** Douze questions en trois blocs — règles de signalement et fenêtres (×5, 35%), dépôts et fonds 20/80 (×5, 35%), notation structurée sur grille de dossiers (×2, 30%) — dans une limite de 45 minutes, réussite à 80 avec les questions critiques honorées, minimum 90 secondes, et un délai de récupération de 72 heures. **Un certificat de modérateur couvre exactement une langue**, et cette langue est la seule dans laquelle le détenteur peut voir ou voter un dossier. Les états sont `NONE`, `ACTIVE` et `PENDING_REVIEW`, avec suspension possible via les règles de rang.

Aucun certificat ne se paie en INK, et réussir un certificat ne paie jamais d'INK. Les certificats conditionnent la responsabilité ; ce ne sont pas des récompenses. Le nombre de certificats de modérateur `ACTIVE` par langue est aussi le recensement qui décide si le Centre de signalements de cette langue peut s'ouvrir (section 3.6).

### 4.3 Couche 3 — Langues des œuvres

Chaque œuvre déclare une **langue d'origine** à sa création. Cette valeur est immuable après publication, car le prix des chapitres, les contrats de traduction, les certificats et les répartitions de revenus en dépendent.

Chaque traduction déclare exactement une **langue cible** et devient sa propre édition, avec ses propres chapitres et ses propres droits de lecture. Une œuvre possède donc une édition originale et zéro ou plusieurs éditions traduites, et les lecteurs choisissent l'édition à lire.

L'interface du lecteur affiche la langue de l'édition sur la page de l'œuvre et dans le lecteur, et les filtres d'Explorer portent sur la langue de l'édition, non sur la langue de l'interface.

### 4.4 Règles qui maintiennent les couches séparées

- Changer la langue de l'interface ne change jamais la langue maternelle, un certificat, une paire de traduction ni la langue d'une œuvre.
- Un certificat de langue maternelle pour la langue X n'autorise pas à traduire depuis X ni vers X ; seule la paire ordonnée exacte l'autorise.
- Un certificat de traducteur n'autorise pas l'évaluation ; un certificat de langue maternelle plus un certificat d'évaluateur le font.
- Un certificat d'évaluateur n'autorise pas la modération ; un certificat de modérateur le fait.
- Un certificat de modérateur n'accorde jamais l'accès à des dossiers dans une autre langue que la sienne, et les certificats par paire de langues ne comptent jamais dans un recensement.
- La langue d'origine d'une œuvre ne peut pas être modifiée après publication, et la langue cible d'une traduction ne peut pas être modifiée après son premier déblocage payant.
- Une traduction ne peut pas être vendue sans un contrat actif portant une répartition publiée.

### 4.5 Les douze langues figées

| Code | Langue | Couche 1 | Couche 2 | Couche 3 |
|---|---|---|---|---|
| `en` | Anglais | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `vi` | Vietnamien | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `zh` | Chinois | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `ja` | Japonais | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `ko` | Coréen | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `es` | Espagnol | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `fr` | Français | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `de` | Allemand | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `pt` | Portugais | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `ru` | Russe | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `id` | Indonésien | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |
| `th` | Thaï | Traduction complète de l'interface | Examens de langue maternelle, traducteur, évaluateur et modérateur | Langue d'origine et cible valide |

---

## 5. L'économie : 100 INK = 1 Pi

### 5.1 Une unité, un taux fixe

L'INK est l'unité de compte d'INKBAY. Son unique prix est fixe : **100 INK = 1 Pi**, dans les deux sens, sans marge et sans taux flottant. Chaque écran affichant de l'INK affiche aussi l'équivalent en Pi à ce taux, de sorte que le lecteur sait toujours ce que coûte un chapitre en Pi.

Il n'existe pas de seconde monnaie. Pas de crédits premium, pas de jeton de plateforme, pas de jeton de gouvernance, pas de points convertibles plus tard en INK. Une seule unité garde les prix lisibles et rend le grand livre auditable.

### 5.2 Création et destruction

L'INK n'a que deux opérations monétaires.

**Émission au dépôt.** Un lecteur envoie du Pi à l'adresse de règlement avec la référence de son compte. Lorsque le transfert de Pi est confirmé, la passerelle enregistre la réception du Pi dans le grand livre de réserve, crédite 100 INK par Pi au solde disponible du lecteur et conserve le Pi reçu dans la trésorerie de règlement.

**Destruction au retrait.** Un lecteur demande un retrait d'INK disponible. Le grand livre débite le solde du lecteur et crédite le compte de compensation des retraits, la passerelle envoie du Pi à raison de 100 INK pour 1 Pi moins **0.01 Pi** de frais de réseau, et l'INK est détruit lorsque le transfert est confirmé. Les frais sont enregistrés en Pi, jamais en INK nouvellement créé.

Exemple : un lecteur dépose 5 Pi et reçoit 500 INK. Plus tard, il retire 500 INK et reçoit 4.99 Pi après les 0.01 Pi de frais. Les 500 INK n'existent plus.

Aucun autre processus ne crée d'INK. Ni les certificats, ni les parrainages, ni le staking, ni les récompenses de modération, ni les promotions, ni les remboursements, ni les compensations. Tout ce qui paie un participant déplace de l'INK déjà présent dans le grand livre.

### 5.3 Grand livre et arrondi

Le grand livre est en partie double et en ajout seul. Chaque transaction possède une clé d'idempotence, un type, un horodatage et un ensemble d'écritures dont la somme est nulle. Rejouer une requête avec la même clé ne produit jamais une seconde transaction. Aucun chemin de code ne met à jour directement un solde stocké.

Toute l'arithmétique monétaire utilise des montants en virgule fixe à deux décimales. La division est arrondie vers le bas à **0.01 INK** au niveau de la cagnotte et de chaque part individuelle. Le reste n'est jamais jeté et jamais versé à la plateforme : il est inscrit au compte **Excédent de réconciliation** avec un code de dossier de la forme `RCN-<case>` (les sessions d'évaluation utilisent `RCN-RV-*`). Chaque répartition satisfait donc `sum(shares) + surplus = pool`, et chaque répartition rapporte `balanced = true`.

Trois conséquences en découlent. Premièrement, aucun participant ne peut recevoir plus que la cagnotte ne contient. Deuxièmement, la somme de tous les soldes, de toutes les cagnottes et de tous les comptes d'excédent est constante entre les dépôts et les retraits. Troisièmement, tout écart d'arrondi est visible, nommé et auditable au lieu de disparaître.

### 5.4 Affectation des revenus : 90% / 1% / 9%

Chaque déblocage de chapitre payant est divisé selon la même règle.

| Bénéficiaire | Part du prix de déblocage | Remarques |
|---|---|---|
| Côté créateur (auteur, et traducteur lorsque l'édition est traduite) | **90%** | Œuvre originale : l'auteur reçoit les 90% en entier. Traduction : l'auteur et le traducteur partagent les 90% selon le contrat publié. |
| Programme d'invitation | **1%** | Versé uniquement lorsque l'acheteur a été invité et que le déblocage est celui d'un chapitre payant. Prélevé sur la commission de la plateforme. |
| Exploitation de la plateforme | **9%** | Infrastructure, règlement des paiements, opérations de révision, support et réserves. |

La commission brute de la plateforme est de **10%**. La commission d'invitation de 1% est prise sur ces 10%, si bien que la répartition est toujours 90 / 1 / 9 et jamais 90 / 1 / 10. En l'absence de parrain, la plateforme perçoit les 10% entiers ; le créateur reçoit toujours 90%.

L'affectation s'applique par déblocage, non par mois, non par niveau d'auteur et non par campagne. Modifier ces pourcentages est une évolution versionnée de ce document et des types de transactions du grand livre.

### 5.5 Répartitions de traduction

Une édition traduite a la même commission de plateforme de 10% et le même côté créateur de 90%. Les 90% du créateur sont divisés selon le contrat que l'auteur a publié dans l'annonce de recrutement.

| Part du traducteur | Part de l'auteur | Exploitation de la plateforme | Programme d'invitation | Total côté créateur |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

La commission brute de la plateforme est toujours de 10% : 9% pour l'exploitation plus 1% pour le programme d'invitation. Lorsque l'acheteur n'a pas été invité, la plateforme conserve les 10% entiers et le côté créateur reçoit toujours 90%.

La part du traducteur se choisit par pas de 1 point entre 10% et 80%. Elle est modifiable jusqu'à l'engagement formel d'un traducteur, puis verrouillée. Si une édition n'a ni contrat ni répartition publiée, le déblocage est bloqué avec `split_unset` ; il n'existe aucune valeur par défaut implicite.

L'arrondi vers le bas par part s'applique au traducteur, à la part d'exploitation et à la commission d'invitation, et l'auteur reçoit le reste afin que toutes les parts totalisent exactement le prix du chapitre. C'est pourquoi le montant de l'auteur peut être un centime plus élevé qu'un calcul de pourcentage naïf.

### 5.6 Pourboires

Un pourboire est payé en INK disponible et crédité **à 100% sur le solde disponible du bénéficiaire**. Aucune commission de plateforme, aucune commission d'invitation, aucun blocage de 90 jours et aucune obligation de remboursement si l'œuvre est ensuite jugée en violation. Les pourboires sont un transfert direct d'INK existant entre le lecteur et le côté créateur, enregistré comme transaction du grand livre.

### 5.7 Le blocage des revenus de 90 jours

Les revenus de déblocage sont crédités sur le **solde bloqué de 90 jours**, non sur le solde disponible. Ce blocage existe pour une raison : une violation constatée pendant la fenêtre de blocage peut être annulée sans courir après de l'argent que l'auteur a déjà retiré.

Après 90 jours sans violation confirmée, les revenus sont libérés intégralement vers le solde disponible. Les revenus bloqués restent l'argent de l'auteur ; ils apparaissent dans les actifs totaux, sont visibles dans le grand livre et ne peuvent être ni dépensés, ni misés, ni retirés avant leur libération.

Le blocage porte sur chaque élément de revenu, non sur le compte. Chaque déblocage de chapitre produit sa propre écriture datée, de sorte que les libérations sont continues et non un événement annuel unique.

### 5.8 Le programme d'invitation

Un compte peut partager un code d'invitation. Lorsqu'un invité débloque un chapitre payant avec de l'INK disponible, le parrain gagne **1% de ce prix de déblocage**, prélevé sur la commission de la plateforme. La commission est révisée pendant **90 jours** et récupérée si l'œuvre est ensuite confirmée en violation.

Chaque compte détient exactement un code d'invitation personnel : **six caractères**, contenant toujours au moins une majuscule, une minuscule et un chiffre, unique sur toute la plateforme et sensible à la casse. Une collision régénère le code avant son enregistrement. Le lien se fait une seule fois, dans le Profil, puis la saisie est masquée avec les raccourcis de commission ; un code ne peut jamais être son propre parrain, et aucun code ne crée d'INK.

La commission se limite aux déblocages de chapitres payants. Les pourboires, dépôts, mises, frais de certificat (qui sont nuls) et recharges ne génèrent aucune commission. Le code d'invitation est verrouillé une fois défini, et l'historique des déblocages de l'invité ainsi que la commission cumulée sont visibles dans Portefeuille → Earn INK.

### 5.9 Exemples chiffrés

**Œuvre originale, 50 INK, lecteur invité.** Auteur 45.00 INK, plateforme 4.50 INK, parrain 0.50 INK. Le montant de l'auteur est bloqué 90 jours ; celui du parrain est révisé 90 jours.

**Œuvre traduite, 50 INK, part du traducteur 30%, lecteur invité.** Traducteur 15.00 INK, auteur 30.00 INK, plateforme 4.50 INK, parrain 0.50 INK. Le total de la plateforme est de 5.00 INK, soit la commission brute de 10%.

**Arrondi, 10.01 INK, part du traducteur 33%.** Traducteur floor(10.01 × 0.33) = 3.30 INK ; plateforme floor(10.01 × 0.10) = 1.00 INK ; auteur 10.01 − 3.30 − 1.00 = 5.71 INK. La répartition est équilibrée et aucun excédent n'est créé, car l'auteur absorbe le reste.

**Dépôt et retrait.** 5 Pi déposés donnent 500 INK. Retirer les 500 INK rend 4.99 Pi après les 0.01 Pi de frais. Les actifs totaux du lecteur tombent à zéro et les 500 INK sont détruits.

### 5.10 Ce que l'INK n'est pas

L'INK est une unité de compte prépayée pour le contenu d'INKBAY. Ce n'est pas une valeur mobilière, pas une part, pas un droit sur les revenus de la plateforme, pas un jeton de gouvernance et pas un produit d'investissement. Il ne verse ni intérêt ni rendement de staking. Sa valeur en Pi est fixée par le produit, tandis que la valeur de marché du Pi lui-même échappe à INKBAY. Détenir de l'INK expose le détenteur aux mêmes risques que détenir du Pi, plus le risque que le service soit indisponible, restreint ou interrompu dans une juridiction.

L'INK ne circule entre comptes que par des flux documentés : déblocage, pourboire, dépôt, retrait, séquestre, remboursement, répartition, recours, cagnotte d'évaluation et mise. Il n'existe aucun transfert libre entre utilisateurs.

---

## 6. Dépôts, modération, révisions et la récupération de 90 jours

### 6.1 Séquestre de l'histoire : 1,000 INK pendant 90 jours

Publier une histoire bloque **1,000 INK** du solde disponible de l'auteur pendant **90 jours**. Le séquestre n'est pas une commission. Si aucune violation n'est confirmée, il est restitué intégralement au solde disponible à la fin de la période.

Le séquestre est par œuvre, non par compte. Publier une seconde œuvre bloque 1,000 INK supplémentaires. Le blocage est visible dans le portefeuille comme un élément `story_deposit_90d` avec sa date de création, sa date de libération et son état.

Si l'œuvre est confirmée en violation, le séquestre est perdu immédiatement — la période de 90 jours n'a pas besoin d'être terminée — et devient la cagnotte décrite à la section 6.6. Si l'auteur fait recours et le perd, le dépôt de recours de 100 INK rejoint la même cagnotte.

### 6.2 Dépôt de candidature à la traduction : 200 INK et une file de 30 jours

Postuler pour traduire une œuvre exige un certificat de traducteur `ACTIVE` pour la paire ordonnée exacte et un **dépôt de 200 INK**. Le dépôt est retenu en séquestre pendant l'attente de la candidature.

La file dure **30 jours**. Quitter la file ou la laisser expirer rembourse les 200 INK intégralement (l'interface marque l'emplacement `Expired · 200 INK refunded`). Dès que l'auteur ouvre une session d'évaluation, les 200 INK deviennent la base de la cagnotte de session et ne sont pas rendus au candidat ; c'est le coût de l'évaluation de l'œuvre par des évaluateurs certifiés.

Sélectionner un traducteur engage exactement les 200 INK déjà détenus ; l'auteur ne paie rien de plus lors de la sélection. Un candidat qui a attendu plus de 30 jours laisse un marqueur sur l'œuvre afin que l'auteur puisse ouvrir une nouvelle annonce de recrutement.

### 6.3 Sessions d'évaluation : la cagnotte (200 + 2N)

Une session place jusqu'à douze évaluateurs natifs pour la langue de l'échantillon ; chaque évaluateur en place bloque **2 INK**. La session dure **10 jours** à compter de la constitution. Une révision n'est valide que si les quatre critères (fidélité, naturel, forme d'adresse et ton, absence de traduction automatique) sont notés de 1 à 5, si la décision de l'évaluateur correspond à celle qu'implique la médiane de consensus, si le score composite est à moins de 1.25 de cette médiane, si le commentaire fait au moins 20 caractères, et si l'évaluateur est authentifié avec un score de confiance d'au moins 70 et a pleinement coopéré.

Au règlement, la cagnotte est de **200 + 2N INK** (N évaluateurs en place) et est distribuée among les évaluateurs valides pondérés par leur niveau de réviseur — **niveau 1 à 1,000‰, niveau 2 à 1,500‰** (le niveau 2 exige un score de confiance ≥ 90). Cinq évaluateurs de niveau 1 sur une base de 200 INK gagnent donc environ 40 INK chacun. Les évaluateurs dont les soumissions sont sautées ou invalides perdent leurs 2 INK au profit de la cagnotte ; les évaluateurs en place qui ne soumettent jamais perdent aussi leur mise. Les parts sont arrondies vers le bas au centime et le reste va à l'excédent de réconciliation `RCN-RV-*`, maintenant `paid + remainder = pool`.

L'auteur ne reçoit que des chiffres agrégés — médianes par critère, décision de consensus, nombre de révisions valides — jamais le texte des commentaires.

### 6.4 Signalements de lecteurs : 20 INK, cinq lecteurs, et la porte de recensement

Un signalement de lecteur contre une œuvre originale coûte un **dépôt de 20 INK** et nomme l'un des quatre groupes de motifs : violation des règles de contenu, droit d'auteur / copie non autorisée (créations originales), source falsifiée / usurpation (sources web2 revendiquées), ou `Other`, où le signalant rédige lui-même le motif en au moins 8 caractères. Tous les signalements `Other` sur une même œuvre fusionnent en un seul dossier ; le texte libre est conservé par signalant à l'intérieur.

Un seul signalement n'ouvre pas de dossier. Deux portes doivent être satisfaites ensemble :

1. **Seuil.** **Cinq lecteurs distincts** doivent signaler la même œuvre dans les **30 jours** de l'ouverture de la fenêtre du dossier. Sous cinq à la fermeture de la fenêtre, chaque dépôt est remboursé intégralement et le dossier expire.
2. **Recensement.** La langue du dossier doit compter **au moins 20 certificats de modérateur `ACTIVE` mono-langue**. Sinon, le dossier attend dans la **file en attente** : aucun dépôt n'est prélevé, rien n'est appliqué à l'œuvre, et il n'y a pas d'attente maximale. Quand le recensement est atteint, le centre s'active — à la prochaine soumission, changement d'effectif, changement de certification ou balayage planifié — la fenêtre de chaque signalant en file démarre aussitôt, et les dépôts de 20 INK sont bloqués à ce moment. Un signalant dont le solde est insuffisant a **14 jours** pour recharger ; un emplacement qui ne peut toujours pas se financer est annulé et retiré du compte des cinq lecteurs.

Une fois les deux portes franchies, le dossier entre dans le conseil aveugle.

### 6.5 Le conseil aveugle

Un dossier est tranché par un conseil constitué à l'aveugle depuis le vivier certifié de sa langue — la composition et les identités sont cachées aux votants — et dimensionné selon les niveaux de rang du vivier :

| Règle | Valeur |
|---|---|
| Sièges | floor(40% du niveau 1) + floor(30% du niveau 2) + floor(10% du niveau 3) |
| Repli | floor(60% du niveau 1) quand aucun modérateur de niveau 2 ou 3 n'existe |
| Arrondi | toujours strict — un vivier mince peut placer moins de sièges que prévu, jamais gonflés |
| Source des sièges | l'échelle de promotion des rangs de la section 8.5, pas la note de l'examen de certificat |
| Vacation | chaque siège doit voter dans les **24 heures** ("My shift") |
| Siège en retard | le dossier est réaffecté, jusqu'à **3 réaffectations par dossier** |
| Pénalité d'absence | le siège manquant est suspendu **7 jours** par infraction, plafond cumulé **30 jours** |

Un dossier peut se conclure anticipément lorsque **100% des votes des sièges en place sont rentrés** ; une conclusion par repli exige au moins **2/3 des sièges participants** et au moins **60% de votes valides exprimés**. Sinon, la règle de l'entonnoir s'applique : **au moins 10 votes valides dans les 48 heures**, une **prolongation automatique de 48 heures** lorsque des votes manquent, en conservant les votes déjà émis.

| Issue | Règle |
|---|---|
| Consensus | Les votes correspondant au verdict final le décident ; un accord de niveau 1 de 90%+ peut clore le dossier en avance. |
| Moins de 10 votes après prolongation | le dossier est retiré ; tous les dépôts des signalants et toutes les mises des modérateurs sont remboursés intégralement ; rien n'est appliqué à l'œuvre. |
| Conseil ne pouvant conclure après 3 réaffectations | le dossier est suspendu avec remboursements des dépôts ; il peut être re-signalement après 30 jours. |
| Égalité | se tranche prudemment en `NO_VIOLATION` ; un dossier n'est jamais laissé en suspens. |

Les modérateurs ne votent que dans leur langue certifiée, jamais sur un dossier qu'ils ont signalé, et toujours sous un code anonyme. Un vote valide rembourse sa **mise de 5 INK** ; un vote du côté perdant d'une violation confirmée la perd au profit de la cagnotte.

### 6.6 Le partage en cas de violation : 20% / 80%

Lorsqu'une violation est confirmée, la cagnotte est la somme de ce que le côté perdant a réellement perdu :

- le séquestre de l'histoire de **1,000 INK** perdu (pris même si la période de 90 jours n'est pas terminée) ;
- le **dépôt de recours de 100 INK**, si un recours a été déposé et perdu ;
- **20 INK** de chaque signalant dont la soumission était du mauvais côté du verdict ;
- **5 INK** de chaque modérateur dont le vote était du mauvais côté.

Sur cette cagnotte :

- **20%** vont aux lecteurs dont les signalements étaient corrects, partagés également ; chacun récupère aussi son propre **dépôt de 20 INK**.
- **80%** vont aux modérateurs dont les votes correspondaient au verdict, pondérés par leur niveau de rang — **niveau 1 = 1,000‰, niveau 2 = 1,250‰, niveau 3 = 1,500‰** ; chacun récupère aussi sa **mise de 5 INK**.

Les parts sont calculées en centimes entiers par division à l'arrondi inférieur ; le reste est inscrit à l'excédent de réconciliation avec un code de dossier tel que `RCN-<case>`, de sorte que `paid + surplus = pool` et qu'aucune récompense n'est jamais frappée. Si le recours aboutit à la place (`CLEAN`), rien de l'argent de l'auteur n'est pris : **100%** des dépôts des signalants et des mises perdues des votes incorrects vont aux votes corrects avec les mêmes pondérations par niveau. Les lecteurs qui ont payé pour l'œuvre sont remboursés séparément selon la section 6.8 — intégralement dans le blocage de 90 jours, proportionnellement ensuite ; leur remboursement n'est pas prélevé sur les 20% des signalants.

**Exemple chiffré.** Cagnotte = 1,000 + 100 = 1,100 INK. Cinq signalants corrects partagent 220 INK, soit 44.00 INK chacun, plus leurs dépôts de 20 INK. Six modérateurs corrects — trois de niveau 1, deux de niveau 2, un de niveau 3 — partagent 880 INK avec des poids 3,000 + 2,500 + 1,500 = 7,000 unités de‰. Une unité de poids vaut 125.714…, donc le niveau 1 reçoit 125.71 INK, le niveau 2 157.14 INK et le niveau 3 188.57 INK. Le total distribué est de 879.98 INK et 0.02 INK est enregistré comme excédent de réconciliation.

### 6.7 Recours : 100 INK et 72 heures

Lorsque le niveau 1 accepte une violation, l'auteur reçoit le dossier complet et peut faire recours dans les **72 heures** en déposant **100 INK**. Ne pas faire recours dans la fenêtre confirme la violation et solde le fonds.

Un recours est orienté vers un panel qui n'a pas voté sur le dossier initial — des réviseurs de niveau supérieur lorsque la langue en compte, sinon un panel tiré au hasard parmi des modérateurs certifiés s'étant abstenus. Gagner le recours rembourse les 100 INK et annule la violation ; le dossier se solde en `CLEAN` selon la section 6.6. Le perdre fait perdre les 100 INK au profit de la cagnotte de partage et confirme le résultat initial.

L'auteur peut voir le chemin d'acceptation ou de rejet et la conclusion finale dans le dossier de recours de l'œuvre. Les lecteurs signalants peuvent voir qu'un recours a été déposé, son étape d'orientation et le résultat final.

### 6.8 La récupération de 90 jours

Le blocage de 90 jours sur les revenus de déblocage existe pour pouvoir annuler une violation sans courir après de l'argent déjà retiré.

**Violation constatée dans les 90 jours.** La libération est annulée, les revenus concernés sont récupérés, et chaque lecteur ayant payé l'édition concernée est remboursé exactement de l'INK payé sur son solde disponible, enregistré comme `TRANSLATION_CLAWED_BACK`. Les revenus bloqués restants de l'auteur sont utilisés en premier ; s'ils ne suffisent pas, l'ordre de récupération de la section 6.9 s'applique.

**Violation constatée après 90 jours.** Le contenu est retiré immédiatement. Les remboursements sont payés sur les fonds réellement récupérés pour cette édition, `S`, au prorata de ce que chaque lecteur a payé, `Rᵢ`, par rapport au total payé par tous les lecteurs de cette édition, `T` : `floor(S × Rᵢ / T)`, arrondi vers le bas à 0.01 INK. Tout déficit est enregistré comme dette envers le compte fautif avec l'état `awaiting reconciliation top-up`, et il est payé automatiquement à mesure que de l'INK est récupéré sur ce compte. La dette est visible pour les lecteurs concernés dans le bloc de réconciliation du portefeuille.

Aucun lecteur n'est jamais payé en INK nouvellement créé. Si la cagnotte récupérée ne peut pas couvrir aujourd'hui tous les remboursements, le reste est une obligation nommée et suivie, non une promesse.

### 6.9 Ordre de récupération et dette de réconciliation

Lorsqu'il faut recouvrer le séquestre de 1,000 INK d'un auteur, des remboursements ou des pénalités, INKBAY prélève de la valeur dans un ordre fixe :

1. Le solde disponible du compte.
2. Les revenus encore bloqués dans la fenêtre de 90 jours.
3. Une dette de réconciliation enregistrée contre le compte.
4. La réserve d'exploitation, uniquement pour la part que les trois premiers ne peuvent couvrir.

La dette de réconciliation n'est ni une remise ni de l'argent nouveau : c'est une obligation réglée sur les gains futurs. Chaque écriture porte le code de dossier, le montant, le motif et l'état. Le portefeuille affiche le total en cours dans le bloc `Awaiting reconciliation top-up`.

### 6.10 Conflits d'intérêts et lutte contre la collusion

- Un compte portant un badge Auteur ou Traducteur ne peut ni modérer ni évaluer des dossiers ; ses rangs existants sont mis en pause automatiquement tant qu'un rôle en conflit est actif.
- Un auteur ne peut ni signaler, ni modérer, ni évaluer, ni miser sur sa propre œuvre.
- Un traducteur sous contrat pour une œuvre ne peut ni modérer ni miser sur cette œuvre.
- Un signalant ne peut pas voter sur le dossier qu'il a signalé.
- Les modérateurs et les évaluateurs n'apparaissent que sous des codes anonymes ; le roster complet des signalements n'est visible par les modérateurs certifiés que sous des entrées `Anonymous #N` — les identités des comptes signalants ne sont jamais affichées.
- Les dépôts rendent la collusion coûteuse : un vote erroné perd de l'INK réel, et une violation confirmée redistribue la mise du perdant aux participants corrects.
- Les rôles suivent toujours le compte connecté, jamais une vue simulée dans un chat ou un écran d'aperçu.

---

## 7. Staking d'INK, Boost Score et NFT

### 7.1 Objet

Le staking est un signal de découverte. Un lecteur qui estime qu'une œuvre mérite attention peut bloquer de l'INK derrière elle pour une durée choisie, et le Boost Score de l'œuvre augmente. Le staking n'est pas un contrat d'investissement : il ne verse ni intérêt, ni dividende, ni part de revenus, et il ne crée jamais d'INK.

### 7.2 Mécanique

L'INK misé passe du solde disponible au compartiment `stake_ink` avec une date d'échéance. Les durées vont de 1 à 180 jours. À l'échéance, le principal revient **à 100%** sur le solde disponible. Le retrait anticipé n'est pas proposé ; la durée est l'engagement.

L'éligibilité au staking suit le compte connecté. Les auteurs ne peuvent pas miser sur leurs propres œuvres, et les traducteurs sous contrat ne peuvent pas miser sur les œuvres qu'ils traduisent. Lorsqu'un auteur ouvre la page de sa propre œuvre, l'action de mise est désactivée avec l'explication que l'auto-mise est exclue pour garder honnête le classement Stake ; un traducteur voit l'avis équivalent.

### 7.3 Multiplicateurs de durée

| Durée | Multiplicateur |
|---|---|
| Moins de 60 jours | 1.0× |
| 60 à 89 jours | 1.5× |
| 90 à 179 jours | 2.0× |
| 180 jours ou plus | 3.0× |

### 7.4 Boost Score

`Boost Score = INK misé × multiplicateur de durée`. Le score n'est qu'une entrée de classement. Ce n'est ni un solde, ni un jeton, ni transférable, ni échangeable. Explorer affiche un bloc `Top Stake` et un classement complet des mises, où chaque ligne montre le rang, l'INK misé, le multiplicateur, le Boost Score et l'activité de lecture, de sorte qu'une grosse mise ne peut pas dépasser discrètement une œuvre réellement lue sans que les chiffres soient visibles.

Exemple : 5,000 INK misés pendant 120 jours produisent 5,000 × 2.0 = 10,000 de Boost Score et rendent 5,000 INK à l'échéance.

### 7.5 Règles qui gardent le staking honnête

- Seul l'INK disponible peut être misé ; les revenus bloqués, le séquestre et les dépôts ne le peuvent pas.
- Le même INK ne peut pas soutenir deux œuvres à la fois.
- Miser ne confère ni droit de lecture, ni pouvoir de modération, ni droit de traduction.
- Un verdict de violation ne confisque pas la mise, car la mise n'est pas une garantie de qualité ; elle cesse seulement de compter dans le classement si l'œuvre est retirée.
- Le Boost Score retombe à zéro à l'échéance, lorsque le principal est rendu.

### 7.6 Statut des NFT

Les NFT apparaissent dans le produit comme une carte de statut marquée **En développement**. Il n'existe aujourd'hui aucune action de frappe, d'achat ou de vente, ni aucune émission d'INK liée aux NFT.

La conception envisagée, qui n'est pas encore active, est que la progression du Boost Score d'une œuvre ouvre le droit d'acheter un NFT de cette œuvre. L'achat serait réglé en INK, ne frapperait pas d'INK, ne promettrait ni revenus, ni valeur de revente, ni profit, et serait facultatif. Toute implémentation future sera publiée comme une nouvelle version de ce document avant d'être activée, avec son contrat, sa garde et son analyse juridictionnelle.

---

## 8. Rôles, badges et certificats

### 8.1 Lecteur

Un lecteur n'a besoin d'aucun certificat. Le badge de lecteur enregistre les chapitres lus et la série de lecture en cours, et il se débloque à partir de l'historique de lecture du compte lui-même. La lecture est gratuite là où l'auteur a fixé le prix à zéro, et les chapitres payants exigent un droit acheté avec de l'INK disponible.

### 8.2 Auteur

Le badge d'auteur enregistre le nombre d'œuvres publiées et le séquestre actuellement détenu, à 1,000 INK par œuvre. Publier exige un compte valide lié à Pi, une fiche d'œuvre complète et le séquestre. Les auteurs gèrent leurs propres œuvres et les traductions de leurs propres œuvres, et peuvent faire recours une fois par dossier contre une violation confirmée.

### 8.3 Traducteur

Le badge de traducteur enregistre le nombre de paires de langues dotées d'un certificat `ACTIVE`. Un traducteur ne peut postuler qu'aux paires pour lesquelles il est certifié, ne peut pas postuler à sa propre œuvre et ne peut pas traduire dans une seconde langue une œuvre déjà sous contrat sans contrat distinct.

### 8.4 Évaluateur

L'évaluation de traductions candidates exige trois choses à la fois : un **certificat de langue maternelle** actif pour la langue évaluée, un **certificat d'évaluateur** actif pour cette langue, et un statut d'évaluateur (score de confiance ≥ 70 ; la pondération de niveau 2 exige ≥ 90). Les évaluateurs ne voient jamais l'identité du candidat, et les auteurs ne voient jamais les commentaires des évaluateurs.

### 8.5 Modérateur

Un modérateur détient un certificat dans **exactement une langue** et ne peut jamais voir que des dossiers dans cette langue. La modération est un travail de vacation : les dossiers arrivent par le conseil aveugle, chaque siège porte une échéance de 24 heures, et le **niveau de rang** du modérateur — niveau 1 Apprenti, niveau 2 Confirmé, niveau 3 Élite — s'acquiert par l'historique des décisions, non par la note de l'examen.

| Règle | Valeur |
|---|---|
| Fenêtre glissante | les 15 derniers dossiers tranchés |
| Niveau 1 → niveau 2 | ≥ 15 dossiers, ≥ 80% de concordance avec les verdicts finaux, ≥ 80% de précision glissante, ≥ 90% de votes dans les délais |
| Niveau 2 → niveau 3 | ≥ 35 dossiers au total dont ≥ 15 tranchés au niveau 2, ≥ 88% de concordance, ≥ 86% de précision glissante, ≥ 95% de votes dans les délais |
| Rétrogradation depuis le niveau 3 | précision glissante sous 82% ou concordance globale sous 84% (minimum 10 dossiers au niveau) |
| Rétrogradation depuis le niveau 2 | précision glissante sous 75% ou concordance globale sous 76% (minimum 10 dossiers au niveau) |
| Nouveau défi après rétrogradation | 7 jours |
| Périodes de calme | 14 jours après une violation de règle, 30 jours après une rétrogradation, avant re-promotion |
| Pause automatique | 24 heures lorsque les échéances de vacation sont répétitivement manquées |

Les poids par niveau (1,000/1,250/1,500‰) dimensionnent le partage de récompenses de la section 6.6 et la composition du conseil de la section 6.5. Les conflits d'intérêts mettent les rangs en pause automatiquement : détenir un badge Auteur ou Traducteur verrouille les fonctions de modération jusqu'à ce que le rôle soit cleared.

### 8.6 Paramètres des examens

| Accréditation | Structure | Réussite | Règles spéciales |
|---|---|---|---|
| Langue maternelle | 12 questions / 3 groupes pondérés | 80 | minimum 90 s ; délai de récupération de 72 h ; débloque l'examen d'évaluateur |
| Traducteur (par paire ordonnée) | 13 questions : NOVEL ×5, COMIC ×5, politique ×3 ; poids 35/35/30 ; 7/7/10 points | 80 | catégories critiques (direction, identité, conflit d'intérêts, émission) faisant échouer quel que soit le total ; états `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Évaluateur | 12 questions : 3/5/4 ; poids 30/40/30 | 80 | exige le certificat de langue maternelle de la même langue ; minimum 90 s ; délai de récupération de 72 h |
| Modérateur | 12 questions : règles ×5, économie ×5, grille ×2 ; poids 35/35/30 ; 7/7/15 points ; limite de 45 minutes | 80 | questions critiques honorées ; minimum 90 s ; délai de récupération de 72 h ; **une langue par certificat** ; recensement pour la porte linguistique |

Chaque examen est gratuit. Aucun examen ne paie d'INK et aucun examen ne peut s'acheter. Une tentative échouée attend son délai de récupération, non un paiement.

### 8.7 Séparation des badges et des rôles

Les badges décrivent l'activité ; les certificats décrivent une compétence vérifiée ; les niveaux décrivent la fiabilité en révision. Ce sont trois systèmes distincts et aucun ne peut s'acheter. Détenir un badge Auteur ne fait pas d'un compte un modérateur, détenir le rang de modération niveau 3 n'en fait pas un évaluateur, et détenir un certificat de traducteur n'autorise pas l'évaluation.

---

## 9. Feuille de route

La feuille de route est écrite en étapes vérifiables plutôt qu'en listes de fonctions. Chaque étape nomme ce qui doit être vrai avant que la suivante ne commence.

### Étape 0 — Fondations (terminée dans le client de démonstration)

Modèle de contenu pour `NOVEL` et `COMIC` ; prix des chapitres ; portefeuille avec régions disponible et bloquée ; grand livre en partie double avec clés d'idempotence ; conversion fixe 100 INK = 1 Pi ; interface en douze langues ; profil, réglages et ce livre blanc.

**Terminée lorsque :** chaque variation de solde est une transaction équilibrée du grand livre, les reprises ne dupliquent jamais une transaction, et aucun écran ne peut être amené à afficher un solde que le grand livre ne contient pas.

### Étape 1 — Lecture (terminée dans le client de démonstration)

Explorer, recherche, filtres, pages d'œuvre, lecteur de chapitres, bibliothèque, progression de lecture, réglages de police et de mise en page, filigrane et suppression de la copie, éditions traduites avec leurs propres droits.

**Terminée lorsque :** un lecteur peut aller d'Explorer à un chapitre payant, le débloquer, le lire hors ligne après déblocage et retrouver la même progression sur un second appareil.

### Étape 2 — Économie (terminée dans le client de démonstration, en attente du règlement hébergé)

Séquestre de l'histoire, dépôts de candidature à la traduction, blocage des revenus de 90 jours, affectation 90 / 1 / 9, répartitions de traduction, pourboires, commission d'invitation, dépôt de recours, cagnottes d'évaluation et partage en cas de violation.

**Terminée lorsque :** une année simulée de déblocages, remboursements, récupérations, répartitions et arrondis produit un grand livre qui s'équilibre au centime face à un fichier de réconciliation indépendant.

### Étape 3 — Révision et confiance (largement terminée dans le client de démonstration)

Centre de signalements avec la porte de recensement de 20 modérateurs, file en attente, conseil aveugle avec vacations de 24 heures et entonnoir de votes de 48 heures, règlement pondéré par niveau, recours, flux de signalement de traduction avec l'étape de réponse du traducteur de 72 heures, Centre de révision avec sessions anonymes de 10 jours, échelle de rangs des modérateurs, avertissement de l'auteur et résiliation de contrat, et piste d'audit de chaque action privilégiée.

**Terminée lorsque :** un dossier de violation complet — signalement, activation par recensement, quorum, votes, verdict, recours, remboursement, partage et réconciliation — peut être exécuté de bout en bout dans l'interface et reconstruit à partir de la seule piste d'audit.

### Étape 4 — V1 publique (hébergée)

Règlement Pi réel avec dépôts vérifiés et retraits en file, KYC pour le retrait, API et stockage de contenu hébergés, diffusion par CDN avec liens signés, notifications push, tableaux de bord opérationnels, sauvegarde et restauration à un instant donné, conditions et politique de confidentialité publiées, revue juridictionnelle du modèle INK.

**Terminée lorsque :** un lecteur peut déposer du Pi, débloquer un chapitre, le lire, et un auteur peut retirer les revenus libérés, chaque étape se réconciliant avec la trésorerie Pi et le relevé bancaire ou de l'échange.

### Étape 5 — Échelle

Séparation du service de recherche, réplicas de lecture, cache en périphérie pour les chapitres populaires, partitionnement des journaux d'accès, paiements par lots, QA linguistique élargie, effectifs de modération par langue (la porte de recensement rend visibles par conception les langues sous-dotées), et le programme NFT uniquement si la revue juridique et produit de la section 7.6 est achevée.

**Terminée lorsque :** la plateforme tient ses objectifs de latence et de réconciliation sous charge soutenue, dans toutes les langues figées, sans ajouter une seule nouvelle voie d'émission d'INK.

---

## 10. Sécurité, conformité et risques

### 10.1 Intégrité du grand livre

Les soldes sont dérivés d'un grand livre en ajout seul, jamais stockés comme un nombre modifiable. Chaque opération porte une clé d'idempotence, et la base de données rejette toute transaction dont les écritures ne totalisent pas zéro. Les retraits sont mis en file, signés et réconciliés avec la trésorerie Pi. La réconciliation quotidienne compare les totaux du grand livre, ceux de la trésorerie et les relevés de la passerelle ; un écart alerte un opérateur et gèle les retraits jusqu'à résolution.

### 10.2 Garde et règlement du Pi

Les dépôts exigent un transfert on-chain confirmé correspondant à la référence du compte. Les retraits exigent une destination vérifiée, une demande signée et, au-delà d'un seuil, une seconde approbation. Les 0.01 Pi de frais couvrent le coût réseau et sont enregistrés en Pi. INKBAY ne prête pas, ne réhypothèque pas et n'investit pas le Pi des clients ; la trésorerie le détient pour adosser l'INK en circulation un pour un au taux fixe.

### 10.3 Protection du contenu

Les chapitres sont livrés page par page via des liens signés de courte durée liés au compte et à la session du lecteur. La suppression de la copie, les filigranes par session et les journaux d'accès prennent en charge le traçage forensique des copies divulguées. Les droits sont vérifiés côté serveur pour chaque page, de sorte que masquer un contrôle du client ne donne jamais accès.

### 10.4 Intégrité de la modération

Les identités des modérateurs et des évaluateurs sont masquées ; même le roster de signalements visible par les modérateurs n'expose que des étiquettes `Anonymous #N`. Les conseils sont aveugles : la composition est cachée tant que les votes sont ouverts, et les sièges sont réaffectés automatiquement quand les vacations sont manquées. Les dépôts rendent le faux vote coûteux. Auteurs, traducteurs et signalants sont exclus des dossiers où ils ont un intérêt. Chaque verdict, vote, prolongation, réexamen, retrait et recours est écrit dans une piste d'audit que les personnes qu'elle décrit ne peuvent pas modifier.

### 10.5 Risques économiques

- **Risque de parité.** La parité 100 INK = 1 Pi est une règle de produit, pas un prix de marché. Si le Pi lui-même perd de la valeur, l'INK perd la même valeur.
- **Risque de liquidité.** Les retraits dépendent de la trésorerie et des conditions du réseau Pi. Les files peuvent s'allonger en période de congestion.
- **Insuffisance de remboursement.** Une violation tardive peut dépasser les fonds encore récupérables. Le déficit devient une dette suivie, non de l'argent immédiat.
- **Concentration.** Un petit nombre de gros miseurs peut dominer le classement Boost ; c'est pourquoi le classement publie la mise brute et l'activité de lecture à côté du score.
- **Risque de demande.** Si les lecteurs ne débloquent pas de chapitres, les créateurs ne gagnent rien. Aucune subvention ne le masque.
- **Risque de recensement.** Une langue avec moins de 20 modérateurs certifiés accumule des dossiers en attente au lieu de les trancher. L'arriéré est visible par conception ; le recrutement est le seul levier.

### 10.6 Risques de langue et d'IA

La traduction par IA de l'interface peut mal traduire la terminologie ; c'est pourquoi les douze langues figées sont entièrement traduites, les langues par IA portent un avertissement, les clés manquantes retombent sur l'anglais, et ce livre blanc précise que le texte anglais fait foi. La traduction automatique de contenu est explicitement pénalisée dans la notation des traducteurs et des évaluateurs ; elle ne remplace pas un traducteur certifié.

### 10.7 Risque réglementaire et de plateforme

Le modèle INK peut être traité différemment selon les juridictions, et le Pi lui-même est soumis à sa propre position réglementaire. INKBAY applique donc : garde l'INK non transférable hors des flux documentés, ne verse aucun rendement, ne vend aucun jeton, ne publie aucune attente de profit, exige un KYC pour le retrait, conserve des registres pour l'audit et examine chaque marché avant son lancement. La distribution mobile peut exiger des règles d'achat intégré différentes du règlement Pi direct ; le prix par canal sera publié séparément lorsque nécessaire.

### 10.8 Risque opérationnel

La diffusion de contenu, les webhooks de paiement et les tâches planifiées sont des points de défaillance uniques s'ils ne sont pas surveillés. INKBAY surveille la latence p95, le taux d'échec des webhooks, le retard des tâches et les écarts de réconciliation ; exécute des sauvegardes avec restauration à un instant donné ; et répète la restauration du service depuis une sauvegarde. Une tâche de libération retardée ne change jamais un montant, seulement son moment.

### 10.9 Ce qu'INKBAY ne promet pas

INKBAY ne promet pas que l'INK s'appréciera, que le Pi conservera sa valeur, qu'une œuvre rapportera, qu'une traduction sera retenue, qu'un recours aboutira ni qu'un NFT aura une valeur de revente. Elle ne promet que les règles publiées : un taux fixe, un grand livre équilibré, des dépôts remboursables là où c'est indiqué, des dépôts perdables là où c'est indiqué, et des échéances appliquées.

---

## 11. Annexe des paramètres

| Paramètre | Valeur |
|---|---|
| Parité | 100 INK = 1 Pi |
| Frais de retrait | 0.01 Pi |
| Arrondi | Vers le bas à 0.01 INK ; le reste va à l'Excédent de réconciliation (`RCN-*`) |
| Part du créateur au déblocage | 90% |
| Commission d'invitation | 1% du prix de déblocage, sur la commission de la plateforme, révision de 90 jours |
| Part de la plateforme | 9% net, 10% brut |
| Plage de la part du traducteur | 10%–80% par pas de 1 point, verrouillée après engagement |
| Pourboire | 100% au bénéficiaire, disponible immédiatement |
| Blocage des revenus | 90 jours |
| Séquestre de l'histoire | 1,000 INK par œuvre, 90 jours, perdu en cas de violation même en cours de période |
| Dépôt de candidature à la traduction | 200 INK, file de 30 jours, remboursable jusqu'à l'ouverture d'une session |
| Dépôt de révision d'évaluation | 2 INK par évaluateur en place |
| Cagnotte d'évaluation | 200 + 2N INK pour N évaluateurs en place |
| Session d'évaluation | 10 jours, anonyme, jusqu'à 12 évaluateurs |
| Critères d'évaluation | Fidélité, naturel, forme d'adresse et ton, absence de traduction automatique (1–5 chacun, poids égal) |
| Commentaire d'évaluation | Au moins 20 caractères |
| Écart au consensus | 1.25 points depuis la médiane rend la révision nulle |
| Plancher de confiance de l'évaluateur | 70 pour voter ; 90 pour la pondération de niveau 2 |
| Poids de niveaux d'évaluation | 1,000/1,500‰ |
| Recensement du centre de signalements | ≥ 20 certificats de modérateur `ACTIVE` mono-langue par langue |
| File en attente | aucun dépôt retenu, pas d'expiration, délai de grâce de recharge de 14 jours à l'activation |
| Dépôt de signalement de lecteur | 20 INK |
| Motifs de signalement | Politique de contenu ; droit d'auteur (œuvres originales) ; source falsifiée (œuvres à source web2 revendiquée) ; Autre avec ≥ 8 caractères auto-rédigés |
| Signalements pour ouvrir un dossier | 5 lecteurs distincts en 30 jours (après activation) |
| Mise de vote de modérateur | 5 INK |
| Sièges du conseil | floor(40% / 30% / 10% par niveau de rang) ; repli floor(60% du niveau 1) |
| Vacation du conseil | 24 h par siège, jusqu'à 3 réaffectations, suspension de 7 jours par absence (plafond 30 jours) |
| Conclusion anticipée | 100% des votes des sièges en place ; repli ≥ 2/3 des sièges et ≥ 60% de valides |
| Entonnoir de votes | ≥ 10 votes valides en 48 h, une prolongation de 48 h, sous ce seuil le dossier est retiré avec remboursements complets |
| Blocage du conseil | suspendu, dépôts remboursés, re-signalement possible après 30 jours |
| Égalité | se tranche en `NO_VIOLATION` |
| Poids des niveaux de modérateur | 1,000/1,250/1,500‰ (selon le rang) |
| Partage en cas de violation | 20% aux signalants corrects, 80% aux modérateurs corrects, sur séquestre + recours + dépôts perdus + mises perdues |
| Recours gagné | 100% des dépôts des signalants et des mises perdues aux votes corrects |
| Dépôt et fenêtre de recours | 100 INK, 72 heures |
| Signalement de traduction | pas de dépôt du lecteur ; réponse du traducteur sous 72 h ; action de l'auteur : avertir ou résilier |
| Multiplicateurs de mise | 1.0× / 1.5× / 2.0× / 3.0× à 60 / 90 / 180 jours ; durées de 1 à 180 jours |
| Boost Score | INK misé × multiplicateur |
| Certificat de modérateur | une langue par certificat ; 12 questions ; délai de récupération de 72 h |
| Langues de l'interface | 12 figées, les autres traduites par IA avec repli sur l'anglais |
| Formats de contenu | `NOVEL`, `COMIC` ; pas d'audio |

---

## 12. Glossaire

**INK** — l'unité de compte interne d'INKBAY, fixée à 100 INK par Pi, créée uniquement par dépôt et détruite uniquement par retrait.

**Pi** — la monnaie externe utilisée pour alimenter les dépôts en INK et recevoir les retraits.

**Roman (Novel)** — une œuvre au format texte composée de blocs de texte ordonnés.

**Comic** — une œuvre illustrée composée d'images de page ordonnées avec des superpositions de texte facultatives.

**Édition** — une version linguistique d'une œuvre. L'édition originale et chaque édition traduite ont des chapitres, des prix et des droits distincts.

**Droit de lecture (Entitlement)** — le droit enregistré d'un compte de lire un chapitre précis d'une édition précise.

**Séquestre (Escrow)** — de l'INK détenu par le système pour le compte d'un participant pendant une période et sous une condition définies, comme le séquestre de 1,000 INK de l'histoire ou le dépôt de traduction de 200 INK.

**Compartiment (Bucket)** — une région nommée du solde bloqué, comme `translation_90d`, `story_deposit_90d`, `review_stake` ou `stake_ink`.

**Recensement (Census)** — le nombre de certificats de modérateur `ACTIVE` mono-langue pour une langue ; 20 est la porte à laquelle le Centre de signalements de cette langue peut ouvrir des dossiers.

**File en attente (Pending queue)** — l'étape de rétention des signalements valides dans une langue sous le recensement : aucun dépôt prélevé, pas d'expiration, activée par l'événement qualifiant suivant.

**Conseil aveugle (Blind council)** — le panel de modérateurs pour un dossier, constitué par niveau de rang sans révéler sa composition, chaque siège lié à une vacation de 24 heures.

**Vacation ("My shift")** — la fenêtre de vote de 24 heures d'un siège du conseil ; la manquer réaffecte le siège et le suspend pour les affectations futures.

**Répartition (Split)** — la division publiée de la part créateur d'une édition traduite entre auteur et traducteur.

**`split_unset`** — l'état qui bloque le déblocage lorsqu'une édition traduite n'a pas de contrat avec une répartition publiée.

**Récupération (Clawback)** — l'annulation d'un paiement libéré ou bloqué après une violation confirmée, y compris les remboursements proportionnels lorsque le blocage a déjà expiré.

**Excédent de réconciliation** — le compte qui reçoit les restes arrondis vers le bas, étiqueté avec un code de dossier `RCN-` (`RCN-RV-` pour les sessions d'évaluation).

**Niveau de rang (Rank tier)** — le degré de fiabilité d'un modérateur (Apprenti, Confirmé, Élite) acquis par la justesse et la ponctualité de ses vacations ; il dimensionne les sièges du conseil et les poids de récompenses.

**Niveau d'évaluateur (Reviewer tier)** — le degré équivalent dans les sessions d'évaluation de recrutement, dérivé du score de confiance ; il pondère le paiement (200 + 2N).

**Boost Score** — l'INK misé multiplié par le multiplicateur de durée ; un simple signal de classement.

**Évaluateur natif (Native reviewer)** — un compte détenant un certificat de langue maternelle plus un certificat d'évaluateur pour la même langue.

**Langue figée** — l'une des douze langues d'interface entièrement traduites : `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*Ce document est la version 2.0. Toute modification d'un taux, d'un dépôt, d'un délai, d'un seuil ou d'une affectation est publiée comme une nouvelle version, avec la date d'effet et les types de transactions du grand livre concernés.*
