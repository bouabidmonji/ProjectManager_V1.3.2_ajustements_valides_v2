# Migration du référentiel budgétaire communal

## Objectif
Intégrer dans les fiches projets la nomenclature du tableau C communiqué par la commune :
- chapitre budgétaire = catégorie ;
- paragraphe = sous-catégorie ;
- les paragraphes secondaires sont conservés dans le code hiérarchique du paragraphe lorsqu'ils existent ; l'extrait transmis ne comporte pas de niveau supplémentaire distinct.

Les codes des sous-catégories sont construits sous la forme `06.613/02` afin d'être uniques dans le référentiel applicatif. Le numéro officiel du paragraphe reste `02` dans les métadonnées.

## Scripts et ordre d'exécution
Sur une sauvegarde de la base PostgreSQL, exécuter :
1. `schema-app-settings.sql` si le référentiel de paramètres n'est pas déjà installé ;
2. `schema-budget-nomenclature.sql` pour charger les 18 chapitres et les paragraphes fournis et créer les outils de contrôle des anciennes classifications ;
3. `schema-reallocations.sql` pour les colonnes de qualification des autres sources et la conservation des preuves de consentement du bailleur.

Ces scripts sont conçus pour être relancés sans dupliquer les codes. Ils sont additifs : ils ne suppriment ni ne remplacent les valeurs historiques des projets.

## Protection des données existantes
- Les champs `projects.category` et `projects.subcategory` des anciens projets ne sont pas réécrits automatiquement.
- Les anciennes valeurs restent dans `app_settings` et dans les fiches, sans conversion hasardeuse.
- `project_budget_classification_pending` donne les anciennes classifications ou les rattachements incohérents à examiner.
- `project_budget_legacy_mapping` conserve les correspondances validées entre anciennes valeurs et codes budgétaires.
- Les budgets, paiements, suivis, documents, géométries et historiques ne sont pas recalculés par ces scripts.

## Projets nouveaux
Le formulaire demande un chapitre et propose les paragraphes qui lui sont rattachés. Le serveur vérifie la cohérence chapitre/paragraphe avant création.

## Origine des « Autres sources »
La fiche financière permet de qualifier les autres sources :
- `transferred_fund` : fonds transféré (ministère ou autre bailleur) ;
- `other_non_transferred` : autre source non transférée ;
- `unknown` : à qualifier.

Si un projet comporte un montant dans « Autres sources » et que son origine reste inconnue, le serveur bloque sa réaffectation. Pour les fonds transférés, chaque ligne de réaffectation exige le nom du bailleur, la référence et la date de son consentement. Le PV du conseil et sa date restent obligatoires pour chaque lot de réaffectation.

## Limites avant production
- Les anciens projets doivent être examinés à partir de la vue de contrôle ; aucune correspondance n'est déduite automatiquement à partir d'un libellé libre.
- Les projets ayant des montants dans « Autres sources » doivent être qualifiés dans leur fiche financière avant toute réaffectation.
- Les migrations doivent être exécutées et testées sur une copie de la base avant la base opérationnelle.
- Aucun script SQL n'a été exécuté sur la base municipale dans le cadre de ce commit.

## Classification analytique des investissements
Exécuter également `schema-investment-classification.sql` après sauvegarde de PostgreSQL.
Cette migration ajoute deux champs indépendants de la nomenclature budgétaire :
- `investment_family` : infrastructure, embellissement ou matériel ;
- `investment_category` : routes, éclairage public, assainissement ou eau potable, uniquement pour Infrastructure.

Aucune classification n'est attribuée automatiquement aux projets existants. Ils restent visibles dans la ligne « Projets à classer » du graphique, avec leur montant actualisé, jusqu'à leur qualification manuelle dans la fiche projet. La classification peut être renseignée par les profils administrateur et service technique.

## Bibliothèque documentaire étendue
Après `schema-documents.sql` et `schema-payment-documents.sql`, exécuter `schema-document-library-extensions.sql`.
Cette migration supprime la liste figée des types de documents dans la contrainte SQL. Les types actifs ajoutés dans Paramètres (rubriques technique et financière) deviennent utilisables sans nouvelle modification du schéma. Les documents déjà déposés sont conservés.
La bibliothèque du menu Documents rassemble les pièces techniques, financières et les justificatifs de paiement. Les justificatifs de paiement restent rattachés à leur paiement d'origine.
