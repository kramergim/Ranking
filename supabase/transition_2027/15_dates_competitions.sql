-- =====================================================================
-- ÉTAPE 15 : CALENDRIER 2027, DATES ET CATÉGORIES (retours du département)
-- =====================================================================
-- * dates du calendrier de Peer, Wattwil Open 2026 : 12 septembre
-- * Insubria et Italy Open : date retirée, le site affiche « Date to be confirmed »
--   (de même pour Geneva Open et les deux Krasniqi Open, au lieu du 31 décembre)
-- * Insubria et Poissy : aussi pour les Juniors (C / J)
-- * Portugal Open et Albanian Open : affichés S, les résultats des Cadets et Juniors comptent aussi
-- Une date que tu as déjà corrigée dans l'admin n'est pas remplacée.
-- Points et classements inchangés. Relançable.
-- =====================================================================
BEGIN;
-- Début et fin
UPDATE events SET event_date = '2027-05-13', start_date = '2027-05-13', end_date = '2027-05-15'
WHERE year = 2027 AND name LIKE 'WT President%' AND start_date IS NULL;
UPDATE events SET event_date = '2026-09-12', start_date = '2026-09-12', end_date = '2026-09-12'
WHERE year = 2026 AND name = 'Wattwil Open' AND start_date = '2026-09-19' AND end_date = '2026-09-12';

-- Fin seulement
UPDATE events e SET end_date = v.fin::DATE
FROM (VALUES ('Zurich Twist Open','2027-05-29','2027-05-30'), ('Luxembourg Open','2027-06-05','2027-06-06'),
             ('European Games 2027','2027-06-17','2027-06-20'), ('European Junior Championships','2027-10-13','2027-10-15'),
             ('European Cadet Championships','2027-11-11','2027-11-13')) v(nom, debut, fin)
WHERE e.name = v.nom AND e.year = 2027 AND e.start_date = v.debut::DATE AND (e.end_date IS NULL OR e.end_date = e.start_date);

-- Date à confirmer : la date interne reste en 2027 pour garder la bonne saison
UPDATE events SET start_date = NULL, end_date = NULL
WHERE year = 2027 AND name IN ('Insubria', 'Italy Open') AND start_date = '2027-02-20';
UPDATE events SET start_date = NULL, end_date = NULL,
       description = regexp_replace(description, '\s*(·\s*)?Date TBD \(provisional date, to be updated\)', '')
WHERE year = 2027 AND name IN ('Geneva Open', 'Krasniqi Open', 'Krasniqi Open E2') AND start_date = '2027-12-31';

-- Catégories d'âge (la description suit automatiquement)
UPDATE events SET age_groups = 'CJ' WHERE year = 2027 AND name IN ('Insubria', 'Poissy Open E2') AND age_groups = 'C';
UPDATE events SET age_groups = 'S', description = 'Results of Cadets and Juniors count too'
WHERE year = 2027 AND name IN ('Portugal Open', 'Albanian Open') AND (age_groups = 'CJS' OR description IN ('Age category: Seniors', 'Age category: Seniors · Results of Juniors count too'));
COMMIT;

SELECT name AS competition, COALESCE(to_char(start_date,'DD.MM.YYYY'), 'A confirmer') AS debut, to_char(end_date,'DD.MM.YYYY') AS fin,
       age_groups AS categories, CASE WHEN end_date < start_date THEN 'A CORRIGER' ELSE 'OK' END AS controle, description
FROM events WHERE year = 2027 OR name = 'Wattwil Open' OR end_date < start_date
ORDER BY start_date NULLS LAST, name;
