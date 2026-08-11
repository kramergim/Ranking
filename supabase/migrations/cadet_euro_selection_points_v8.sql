-- =====================================================
-- CADET EURO SELECTION — v8 : CUTOFF ALBANIAN OPEN (2 OCTOBRE 2026)
-- =====================================================
-- Applique la borne officielle : seules les compétitions jusqu'au
-- 2 octobre 2026 inclus (Albanian Open) comptent pour la qualification.
-- Le cutoff est un paramètre avec valeur par défaut : les appels
-- existants du frontend ne changent pas, et il reste modifiable
-- (ex. pour une future campagne de sélection).
--
-- Met à jour les 3 fonctions : cadet_selection_points,
-- cadet_points_overview, cadet_athlete_competitions.
-- À exécuter APRÈS les migrations v1..v7.
-- =====================================================

-- -----------------------------------------------------
-- 1. cadet_selection_points (classement par catégorie cible)
-- -----------------------------------------------------

DROP FUNCTION IF EXISTS cadet_selection_points(TEXT, TEXT, INTEGER);

CREATE OR REPLACE FUNCTION cadet_selection_points(
  p_gender TEXT,
  p_target_weight TEXT,
  p_year INTEGER DEFAULT NULL,
  p_cutoff DATE DEFAULT DATE '2026-10-02'
)
RETURNS TABLE (
  athlete_id UUID,
  athlete_name TEXT,
  club TEXT,
  weight_category TEXT,
  target_category_points NUMERIC,
  competition_points NUMERIC,
  hub_bonus_points NUMERIC,
  total_points NUMERIC,
  gold_medals INTEGER,
  silver_medals INTEGER,
  bronze_medals INTEGER,
  is_eligible BOOLEAN,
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
      ) AS target_category_points,
      COUNT(*) FILTER (WHERE r.final_rank = 1)::INTEGER AS gold_medals,
      COUNT(*) FILTER (WHERE r.final_rank = 2)::INTEGER AS silver_medals,
      COUNT(*) FILTER (WHERE r.final_rank = 3)::INTEGER AS bronze_medals
    FROM results r
    JOIN events e ON e.id = r.event_id
    CROSS JOIN params
    WHERE r.points_earned IS NOT NULL
      AND r.age_category ILIKE 'cadet%'
      AND EXTRACT(YEAR FROM e.event_date) = params.year
      AND (p_cutoff IS NULL OR e.event_date <= p_cutoff)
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
      COALESCE(p.gold_medals, 0) AS gold_medals,
      COALESCE(p.silver_medals, 0) AS silver_medals,
      COALESCE(p.bronze_medals, 0) AS bronze_medals,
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
    c.gold_medals,
    c.silver_medals,
    c.bronze_medals,
    (c.competition_points + c.hub_bonus_points) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.competition_points + c.hub_bonus_points) DESC,
               c.target_category_points DESC,
               c.athlete_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

GRANT EXECUTE ON FUNCTION cadet_selection_points(TEXT, TEXT, INTEGER, DATE) TO anon, authenticated;

-- -----------------------------------------------------
-- 2. cadet_points_overview (vue globale, athlète évalué sur sa catégorie)
-- -----------------------------------------------------

DROP FUNCTION IF EXISTS cadet_points_overview(TEXT, INTEGER);

CREATE OR REPLACE FUNCTION cadet_points_overview(
  p_gender TEXT,
  p_year INTEGER DEFAULT NULL,
  p_cutoff DATE DEFAULT DATE '2026-10-02'
)
RETURNS TABLE (
  athlete_id UUID,
  athlete_name TEXT,
  club TEXT,
  weight_category TEXT,
  target_category_points NUMERIC,
  competition_points NUMERIC,
  hub_bonus_points NUMERIC,
  total_points NUMERIC,
  gold_medals INTEGER,
  silver_medals INTEGER,
  bronze_medals INTEGER,
  is_eligible BOOLEAN,
  rank_position BIGINT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH params AS (
    SELECT COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER) AS year
  ),
  ladder AS (
    SELECT wl.position,
           regexp_replace(lower(wl.weight_category), '\s|kg', '', 'g') AS norm_cat
    FROM cadet_weight_ladder wl
    WHERE wl.gender = p_gender
  ),
  ath AS (
    SELECT a.id,
           (a.first_name || ' ' || a.last_name) AS full_name,
           a.club AS club_name,
           a.weight_category AS current_cat,
           a.hub_level,
           l.position AS own_position,
           regexp_replace(lower(COALESCE(a.weight_category, '')), '\s|kg', '', 'g') AS norm_own
    FROM athletes a
    LEFT JOIN ladder l
      ON l.norm_cat = regexp_replace(lower(COALESCE(a.weight_category, '')), '\s|kg', '', 'g')
    WHERE a.gender = p_gender
      AND a.is_active = true
  ),
  res AS (
    SELECT r.athlete_id AS aid,
           regexp_replace(lower(r.weight_category), '\s|kg', '', 'g') AS norm_res,
           r.points_earned,
           r.final_rank
    FROM results r
    JOIN events e ON e.id = r.event_id
    CROSS JOIN params
    WHERE r.points_earned IS NOT NULL
      AND r.age_category ILIKE 'cadet%'
      AND EXTRACT(YEAR FROM e.event_date) = params.year
      AND (p_cutoff IS NULL OR e.event_date <= p_cutoff)
  ),
  scoped AS (
    SELECT ath.id AS aid,
           res.points_earned,
           res.final_rank,
           (res.norm_res = ath.norm_own) AS in_own_cat
    FROM ath
    JOIN res ON res.aid = ath.id
    LEFT JOIN ladder lr ON lr.norm_cat = res.norm_res
    WHERE ath.own_position IS NULL
       OR (lr.position IS NOT NULL
           AND lr.position BETWEEN ath.own_position - 1 AND ath.own_position + 1)
  ),
  agg AS (
    SELECT s.aid,
           SUM(s.points_earned) AS competition_points,
           SUM(CASE WHEN s.in_own_cat THEN s.points_earned ELSE 0 END) AS target_pts,
           COUNT(*) FILTER (WHERE s.final_rank = 1)::INTEGER AS gold_medals,
           COUNT(*) FILTER (WHERE s.final_rank = 2)::INTEGER AS silver_medals,
           COUNT(*) FILTER (WHERE s.final_rank = 3)::INTEGER AS bronze_medals
    FROM scoped s
    GROUP BY s.aid
  ),
  computed AS (
    SELECT ath.id AS aid,
           ath.full_name,
           ath.club_name,
           ath.current_cat,
           COALESCE(g.target_pts, 0) AS target_pts,
           COALESCE(g.competition_points, 0) AS comp_pts,
           COALESCE(g.gold_medals, 0) AS gold_medals,
           COALESCE(g.silver_medals, 0) AS silver_medals,
           COALESCE(g.bronze_medals, 0) AS bronze_medals,
           CASE
             WHEN ath.hub_level IS NOT NULL
                  AND ath.hub_level <> ''
                  AND ath.hub_level <> '-'
                  AND ath.hub_level NOT LIKE '%--%'
             THEN 5 ELSE 0
           END AS hub_pts
    FROM agg g
    JOIN ath ON ath.id = g.aid
  )
  SELECT
    c.aid,
    c.full_name,
    c.club_name,
    c.current_cat,
    c.target_pts,
    c.comp_pts,
    c.hub_pts::NUMERIC,
    (c.comp_pts + c.hub_pts) AS total_points,
    c.gold_medals,
    c.silver_medals,
    c.bronze_medals,
    (c.comp_pts + c.hub_pts) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.comp_pts + c.hub_pts) DESC,
               c.target_pts DESC,
               c.full_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

GRANT EXECUTE ON FUNCTION cadet_points_overview(TEXT, INTEGER, DATE) TO anon, authenticated;

-- -----------------------------------------------------
-- 3. cadet_athlete_competitions (détail par athlète)
-- -----------------------------------------------------

DROP FUNCTION IF EXISTS cadet_athlete_competitions(UUID, INTEGER);

CREATE OR REPLACE FUNCTION cadet_athlete_competitions(
  p_athlete_id UUID,
  p_year INTEGER DEFAULT NULL,
  p_cutoff DATE DEFAULT DATE '2026-10-02'
)
RETURNS TABLE (
  event_name TEXT,
  event_date DATE,
  event_level TEXT,
  age_category TEXT,
  weight_category TEXT,
  final_rank INTEGER,
  matches_won INTEGER,
  points_earned NUMERIC,
  coefficient NUMERIC,
  calculation_explanation TEXT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH params AS (
    SELECT COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER) AS year
  )
  SELECT
    e.name AS event_name,
    e.event_date,
    e.level AS event_level,
    r.age_category,
    r.weight_category,
    r.final_rank,
    r.matches_won,
    r.points_earned,
    e.coefficient,
    r.calculation_explanation
  FROM results r
  JOIN events e ON e.id = r.event_id
  CROSS JOIN params
  WHERE r.athlete_id = p_athlete_id
    AND r.points_earned IS NOT NULL
    AND r.age_category ILIKE 'cadet%'
    AND EXTRACT(YEAR FROM e.event_date) = params.year
    AND (p_cutoff IS NULL OR e.event_date <= p_cutoff)
  ORDER BY e.event_date DESC;
$$;

GRANT EXECUTE ON FUNCTION cadet_athlete_competitions(UUID, INTEGER, DATE) TO anon, authenticated;

-- =====================================================
-- FIN v8 — passer p_cutoff => NULL pour désactiver la borne,
-- ou une autre date pour une future campagne de sélection.
-- =====================================================
