# Passage de la saison 2026 à 2027

À exécuter dans l'éditeur SQL de Supabase, dans cet ordre :

| Étape | Fichier / action | Effet |
|---|---|---|
| 1 | `1_sauvegarde.sql` | Copie tout, ne modifie rien. Toutes les lignes doivent afficher OK |
| 1b | `1b_fin_saison_2026.sql` | Euro Cadets, poids de la dernière compétition, archivage des athlètes sans résultat 2026 |
| A | Admin du site | Créer le classement de décembre, date du 31.12.2026 |
| 2 | `2_simulation.sql` | Lecture seule : montre le passage 2027 pour chaque athlète |
| 3 | `3_transition.sql` | Report des points, catégories 2027, top 8/10/12 |
| B | Admin du site | Créer Lenny Hondzo s'il n'existe pas |
| 4 | `4_hub_2027.sql` | HUB 2027 : 34 athlètes, +5 points |
| 5 | `5_types_competitions.sql` | Type de chaque compétition, pour la page Participation |
| C | Terminal | Publier les pages (commit + push) |
| 6 | `6_dates_de_naissance.sql` | Seule l'année de naissance reste publique. APRÈS le push |
| D | Admin du site | Corriger les poids signalés, puis créer le classement de janvier 2027 |
| ! | `9_retour_arriere.sql` | Seulement en cas de problème : remet l'état de la dernière sauvegarde 2026 |

## Règlement appliqué
- Base du report : points gagnés en tournoi en 2026, sans bonus HUB ni report 2025.
- Même catégorie d'âge : 40 % dès janvier.
- 1re année dans la nouvelle catégorie : 0 au départ, puis 20 % dès 5 points cumulés en 2027 en tournois de coefficient 2 ou plus.
- Bonus HUB : +5 pour la liste 2027 uniquement.
- Résultats comptés dès 2027 : 8 (Cadets), 10 (Juniors), 12 (Seniors), championnats compris. La condition des 5 points regarde tous les résultats.
- Participation (alerte seulement) : Cadets 4 TPC, 2 E/G, 12 au total ; Juniors 10 E/G, 14 au total ; Seniors 16 au total.

## Bon à savoir
- Après l'étape 3, le classement de décembre 2026 ne peut plus être recalculé.
- Aucun classement 2027 ne peut être créé tant que l'étape 4 n'a pas trouvé les 34 athlètes.
- Un athlète archivé se réactive dans sa fiche (case « actif »).
- Le retour arrière ne supprime pas les résultats de l'Euro Cadets.
- Le nombre de résultats comptés se change dans la table `ranking_season_rules`, les maximums de participation dans `frontend/lib/season.ts`.
- La vue interne `ranking_live` (non utilisée par le site) n'applique pas le top 8/10/12.
