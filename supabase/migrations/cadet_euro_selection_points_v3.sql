-- =====================================================
-- CADET EURO SELECTION — v3 : POINTS DE LA CATÉGORIE CIBLE SEULE
-- =====================================================
-- Ajoute une colonne target_category_points à cadet_selection_points :
-- les points gagnés dans la catégorie de poids SÉLECTIONNÉE uniquement,
-- en plus du total cumulé (cible + voisines + hub) déjà renvoyé.
--
-- La signature de retour change -> on doit DROP puis recréer la fonction.
-- Reste 100 % additif vis-à-vis des objets d'origine du projet.
-- À exécuter APRÈS cadet_euro_selection_points.sql.
-- =====================================================

DROP FUNCTION IF EXISTS cadet_selection_points(TEXT, TEXT, INTEGER);

CREATE OR REPLACE FUNCTION cadet_selection_points(
  p_gender TEXT,
  p_target_weight TEXT,
  p_year INTEGER DEFAULT NULL
)
RETURNS TABLE (
  athlete_id UUID,
  athlete_name TEXT,
  club TEXT,
  weight_category TEXT,             -- catégorie de poids actuelle de l'athlète
  target_category_points NUMERIC,   -- points dans la catégorie SÉLECTIONNÉE uniquement
  competition_points NUMERIC,       -- points dans les 3 catégories (cible + voisines)
  hub_bonus_points NUMERIC,         -- +5 si Performance Hub, sinon 0
  total_points NUMERIC,             -- competition_points + hub_bonus_points
  is_eligible BOOLEAN,              -- total_points >= 45
  rank_position BIGINT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH params AS (
    SELECT
      COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER) AS year,
      regexp_replace(lower(p_target_weight), '\s|kg', '', 'g') AS norm_target
  ),
  target AS (
    SELECT position
    FROM cadet_weight_ladder
    WHERE gender = p_gender
      AND weight_category = p_target_weight
  ),
  -- Catégorie cible + voisine au-dessus + voisine en dessous (normalisées)
  window_cats AS (
    SELECT regexp_replace(lower(wl.weight_category), '\s|kg', '', 'g') AS norm_cat
    FROM cadet_weight_ladder wl, target t
    WHERE wl.gender = p_gender
      AND wl.position BETWEEN t.position - 1 AND t.position + 1
  ),
  points AS (
    SELECT
      r.athlete_id,
      SUM(r.points_earned) AS competition_points,
      SUM(
        CASE
          WHEN regexp_replace(lower(r.weight_category), '\s|kg', '', 'g') = params.norm_target
          THEN r.points_earned ELSE 0
        END
      ) AS target_category_points
    FROM results r
    JOIN events e ON e.id = r.event_id
    CROSS JOIN params
    WHERE r.points_earned IS NOT NULL
      AND r.age_category ILIKE 'cadet%'
      AND EXTRACT(YEAR FROM e.event_date) = params.year
      AND regexp_replace(lower(r.weight_category), '\s|kg', '', 'g')
          IN (SELECT norm_cat FROM window_cats)
    GROUP BY r.athlete_id
  ),
  computed AS (
    SELECT
      a.id AS athlete_id,
      (a.first_name || ' ' || a.last_name) AS athlete_name,
      a.club,
      a.weight_category,
      COALESCE(p.target_category_points, 0) AS target_category_points,
      COALESCE(p.competition_points, 0) AS competition_points,
      CASE
        WHEN a.hub_level IS NOT NULL
             AND a.hub_level <> ''
             AND a.hub_level <> '-'
             AND a.hub_level NOT LIKE '%--%'
        THEN 5 ELSE 0
      END AS hub_bonus_points
    FROM points p
    JOIN athletes a ON a.id = p.athlete_id
    WHERE a.gender = p_gender
      AND a.is_active = true
  )
  SELECT
    c.athlete_id,
    c.athlete_name,
    c.club,
    c.weight_category,
    c.target_category_points,
    c.competition_points,
    c.hub_bonus_points,
    (c.competition_points + c.hub_bonus_points) AS total_points,
    (c.competition_points + c.hub_bonus_points) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.competition_points + c.hub_bonus_points) DESC,
               c.target_category_points DESC,
               c.athlete_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

COMMENT ON FUNCTION cadet_selection_points(TEXT, TEXT, INTEGER) IS 'Classement de sélection Cadets pour une catégorie cible : points dans la catégorie cible seule (target_category_points), points cumulés des 3 catégories, bonus Hub, total et éligibilité (>= 45).';

GRANT EXECUTE ON FUNCTION cadet_selection_points(TEXT, TEXT, INTEGER) TO anon, authenticated;

-- =====================================================
-- FIN v3
-- =====================================================
