-- =====================================================================
-- PASSAGE 2027 — ÉTAPE 2 : SIMULATION (LECTURE SEULE)
-- =====================================================================
-- Montre, pour chaque athlète, ce que donnera le passage à 2027.
-- Ne modifie rien. Peut être lancé autant de fois que tu veux.
--
-- Règlement appliqué :
--   * base du report = points gagnés en tournoi en 2026 (sans bonus HUB,
--     sans le report 2025)
--   * même catégorie d'âge qu'en 2026          -> 40 % tout de suite
--   * 1re année dans la nouvelle catégorie     -> 0 au départ, puis 20 %
--     dès 5 points gagnés en 2027 en tournois de coefficient 2 ou plus
-- =====================================================================
WITH pts AS (
  SELECT r.athlete_id, SUM(r.points_earned) AS p2026, COUNT(*) AS nb
  FROM results r JOIN events e ON e.id = r.event_id
  WHERE EXTRACT(YEAR FROM e.event_date) = 2026 AND r.points_earned IS NOT NULL
  GROUP BY r.athlete_id
), a AS (
  SELECT x.*, EXTRACT(YEAR FROM x.date_of_birth)::INT AS ne, COALESCE(p.p2026,0) AS p2026, COALESCE(p.nb,0) AS nb
  FROM athletes x LEFT JOIN pts p ON p.athlete_id = x.id
  WHERE x.is_active = true
), c AS (
  SELECT a.*,
    CASE WHEN ne BETWEEN 2012 AND 2014 THEN 'Cadet' WHEN ne BETWEEN 2009 AND 2011 THEN 'Junior' WHEN ne <= 2008 THEN 'Senior' ELSE 'Trop jeune' END AS cat26,
    CASE WHEN ne BETWEEN 2013 AND 2015 THEN 'Cadet' WHEN ne BETWEEN 2010 AND 2012 THEN 'Junior' WHEN ne <= 2009 THEN 'Senior' ELSE 'Trop jeune' END AS cat27,
    ne IN (2009, 2012, 2015) AS premiere_annee
  FROM a
)
SELECT * FROM (
  SELECT '0. A REGLER AVANT' AS cas, 'Classement de décembre 2026 pas encore créé' AS athlete, NULL::INT AS naissance,
         NULL::TEXT AS categorie_2026, NULL::TEXT AS categorie_2027, NULL::NUMERIC AS points_2026, NULL::NUMERIC AS report_au_depart,
         NULL::NUMERIC AS report_apres_5_points, NULL::TEXT AS poids_actuel, NULL::TEXT AS remarque
  WHERE NOT EXISTS (SELECT 1 FROM ranking_snapshots WHERE snapshot_year = 2026 AND snapshot_month = 12)
  UNION ALL
  SELECT '0. A REGLER AVANT', 'Aucun résultat saisi : ' || e.name || ' (' || to_char(e.event_date,'DD.MM.YYYY') || ')',
         NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Saisir les résultats s''il y avait des Suisses, sinon ignorer'
  FROM events e
  WHERE EXTRACT(YEAR FROM e.event_date) = 2026 AND e.event_date <= CURRENT_DATE
    AND NOT EXISTS (SELECT 1 FROM results r WHERE r.event_id = e.id)
  UNION ALL
  SELECT '0. A REGLER AVANT', 'Résultat sans points : ' || c.first_name || ' ' || c.last_name || ' - ' || e.name,
         NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Ouvrir le résultat dans l''admin et l''enregistrer à nouveau'
  FROM results r JOIN events e ON e.id = r.event_id JOIN c ON c.id = r.athlete_id
  WHERE EXTRACT(YEAR FROM e.event_date) = 2026 AND r.points_earned IS NULL
  UNION ALL
  SELECT CASE WHEN ne IS NULL THEN '0. A REGLER AVANT'
              WHEN premiere_annee THEN '1. CHANGE DE CATEGORIE' ELSE '2. MEME CATEGORIE' END,
         regexp_replace(first_name || ' ' || last_name, '\s+', ' ', 'g'), ne, cat26, cat27, p2026,
         CASE WHEN premiere_annee THEN 0 ELSE ROUND(p2026 * 0.4, 2) END,
         CASE WHEN premiere_annee THEN ROUND(p2026 * 0.2, 2) END,
         weight_category,
         CASE WHEN ne IS NULL THEN 'Date de naissance manquante'
              WHEN premiere_annee THEN 'Vérifier la catégorie de poids pour 2027' END
  FROM c
) z
ORDER BY cas, categorie_2027 NULLS FIRST, points_2026 DESC NULLS LAST, athlete;
