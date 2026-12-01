# Paramétrage des sources de financement et de l'investissement

Après sauvegarde PostgreSQL, exécuter une seule fois `schema-investment-settings.sql`.

Le script ajoute les valeurs initiales des trois référentiels dans `app_settings` :
- `other_funding_origin` : origine des autres sources de financement ;
- `investment_family` : famille d'investissement ;
- `investment_category` : catégorie d'investissement.

Les valeurs peuvent ensuite être ajoutées, renommées ou désactivées dans Paramétrage. Les codes déjà utilisés par les projets sont conservés. Les libellés sont bilingues français/arabe.

Le montant du marché adjugé est désormais modifiable dans la fiche financière via `awarded_amount`, champ déjà pris en charge par l'API et la base.
