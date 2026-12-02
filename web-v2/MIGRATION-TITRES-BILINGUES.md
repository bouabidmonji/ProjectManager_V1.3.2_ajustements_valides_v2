# Migration des intitulés bilingues des projets

Avant de déployer la version de l'application qui gère les intitulés français et arabes, exécuter une seule fois le script suivant sur la base PostgreSQL de l'application :

```sql
\i web-v2/schema-project-bilingual-titles.sql
```

Le script est idempotent : il ajoute les colonnes `title_fr` et `title_ar` si elles n'existent pas et copie l'intitulé historique `title` dans `title_ar` lorsque celui-ci est vide. Il ne modifie ni les identifiants, ni les données financières, ni les autres informations des projets.

Les intitulés français existants ne sont pas traduits automatiquement : `title_fr` reste vide jusqu'à sa saisie par un administrateur. Dans l'intervalle, l'application affiche l'autre intitulé disponible afin que le projet reste identifiable.

Pour chaque nouveau projet, renseigner les deux intitulés. Pour compléter les projets existants, ouvrir leur fiche en mode modification et renseigner les deux champs dans la section d'identification.
