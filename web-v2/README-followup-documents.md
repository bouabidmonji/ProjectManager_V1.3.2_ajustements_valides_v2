# Pièces jointes des suivis techniques

## Fonctionnalité
Chaque enregistrement de suivi technique peut recevoir jusqu'à 10 fichiers :
- PV et comptes rendus au format PDF ;
- photographies JPG/JPEG, PNG ou WEBP.

La taille maximale est de 20 Mo par fichier. Les fichiers sont stockés hors du répertoire public dans le répertoire défini par `DOCUMENT_STORAGE_DIR` (par défaut `web-v2/storage/documents`). Ils sont liés à un enregistrement précis de `project_followups`, et non simplement au projet. Les anciennes lignes de suivi restent inchangées.

Les utilisateurs autorisés à enregistrer un suivi (administrateur et profil technique) peuvent déposer les pièces jointes. Les administrateurs, profils techniques et lecteurs peuvent les consulter.

## Migration de base de données
Après sauvegarde de la base PostgreSQL, exécuter une seule fois le script :

`schema-followup-documents.sql`

Le script crée uniquement la table additive `project_followup_documents` et son index. Il ne modifie ni ne supprime les suivis existants.

## Sauvegarde
Sauvegarder également le répertoire de stockage des documents. La base contient les métadonnées et les noms de stockage, tandis que les fichiers physiques sont conservés dans ce répertoire.
