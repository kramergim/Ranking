-- =====================================================
-- CADET EURO SELECTION — POINTS PAR CATÉGORIES ADJACENTES
-- =====================================================
-- Besoin : afficher, pour les Cadets, un classement de points de
-- qualification par catégorie de poids cible. Pour une cible donnée,
-- un athlète cumule ses points de l'année en cours (catégorie Cadets)
-- gagnés dans {catégorie cible, voisine au-dessus, voisine en dessous},
-- + 5 points s'il fait partie du Performance Hub.
-- Seuil d'éligibilité : total >= 45 points.
--
-- 100 % ADDITIF : ce fichier ne modifie AUCUN objet existant
-- (ni ranking_live, ni les snapshots, ni le système de sélection).
-- Il ne fait que CRÉER une table de référence + une fonction.
--
-- Points volontairement NON gérés ici (traités manuellement, à part) :
--   - la nationalité suisse (aucun champ dans la base)
--   - la borne « au plus tard au German Open » (on compte tout 2026)
-- =====================================================

-- -----------------------------------------------------
-- 1. Table de référence : ordre officiel des catégories
--    de poids Cadets, par genre (pour connaître les voisines).
-- -----------------------------------------------------

CREATE TABLE IF NOT EXISTS cadet_weight_ladder (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  gender TEXT NOT NULL CHECK (gender IN ('M', 'F')),
  position INTEGER NOT NULL,          -- ordre de la plus légère (1) à la plus lourde
  weight_category TEXT NOT NULL,      -- libellé, ex. '-41kg', '+65kg'
  UNIQUE (gender, position),
  UNIQUE (gender, weight_category)
);

COMMENT ON TABLE cadet_weight_ladder IS 'Ordre officiel des catégories de poids Cadets par genre (pour le calcul des catégories adjacentes en sélection Euro).';

-- Garçons : -33, -37, -41, -45, -49, -53, -57, -61, -65, +65
INSERT INTO cadet_weight_ladder (gender, position, weight_category) VALUES
  ('M', 1,  '-33kg'),
  ('M', 2,  '-37kg'),
  ('M', 3,  '-41kg'),
  ('M', 4,  '-45kg'),
  ('M', 5,  '-49kg'),
  ('M', 6,  '-53kg'),
  ('M', 7,  '-57kg'),
  ('M', 8,  '-61kg'),
  ('M', 9,  '-65kg'),
  ('M', 10, '+65kg')
ON CONFLICT (gender, weight_category) DO NOTHING;

-- Filles : -29, -33, -37, -41, -44, -47, -51, -55, -59, +59
INSERT INTO cadet_weight_ladder (gender, position, weight_category) VALUES
  ('F', 1,  '-29kg'),
  ('F', 2,  '-33kg'),
  ('F', 3,  '-37kg'),
  ('F', 4,  '-41kg'),
  ('F', 5,  '-44kg'),
  ('F', 6,  '-47kg'),
  ('F', 7,  '-51kg'),
  ('F', 8,  '-55kg'),
  ('F', 9,  '-59kg'),
  ('F', 10, '+59kg')
ON CONFLICT (gender, weight_category) DO NOTHING;

-- Lecture publique de la table de référence (données non sensibles) :
-- nécessaire pour peupler le sélecteur de catégories côté page publique.
ALTER TABLE cadet_weight_ladder ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS cadet_weight_ladder_select ON cadet_weight_ladder;
CREATE POLICY cadet_weight_ladder_select
  ON cadet_weight_ladder FOR SELECT
  USING (true);

GRANT SELECT ON cadet_weight_ladder TO anon, authenticated;

-- -----------------------------------------------------
-- 2. Fonction de calcul du classement de sélection Cadets
--    Paramètres :
--      p_gender        : 'M' ou 'F'
--      p_target_weight : catégorie de poids cible (ex. '-41kg')
--      p_year          : année (défaut = année civile en cours)
--
--    SECURITY DEFINER : la fonction lit results/athletes (protégés par
--    RLS) mais n'expose au public QUE les lignes agrégées ci-dessous.
--    Le calcul reste donc public sans assouplir la RLS des tables brutes.
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION cadet_selection_points(
  p_gender TEXT,
  p_target_weight TEXT,
  p_year INTEGER DEFAULT NULL
)
RETURNS TABLE (
  athlete_id UUID,
  athlete_name TEXT,
  club TEXT,
  weight_category TEXT,          -- catégorie de poids actuelle de l'athlète
  competition_points NUMERIC,    -- points gagnés dans les 3 catégories (année en cours)
  hub_bonus_points NUMERIC,      -- +5 si Performance Hub, sinon 0
  total_points NUMERIC,          -- competition_points + hub_bonus_points
  is_eligible BOOLEAN,           -- total_points >= 45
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
  target AS (
    SELECT position
    FROM cadet_weight_ladder
    WHERE gender = p_gender
      AND weight_category = p_target_weight
  ),
  -- Catégorie cible + voisine au-dessus + voisine en dessous
  window_cats AS (
    SELECT regexp_replace(lower(wl.weight_category), '\s|kg', '', 'g') AS norm_cat
    FROM cadet_weight_ladder wl, target t
    WHERE wl.gender = p_gender
      AND wl.position BETWEEN t.position - 1 AND t.position + 1
  ),
  -- Points de l'année, en catégorie Cadets, dans les 3 catégories de poids.
  -- Comparaison normalisée ('-41kg' == '-41') pour être robuste aux libellés.
  points AS (
    SELECT
      r.athlete_id,
      SUM(r.points_earned) AS competition_points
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
    c.competition_points,
    c.hub_bonus_points,
    (c.competition_points + c.hub_bonus_points) AS total_points,
    (c.competition_points + c.hub_bonus_points) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.competition_points + c.hub_bonus_points) DESC,
               c.athlete_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

COMMENT ON FUNCTION cadet_selection_points(TEXT, TEXT, INTEGER) IS 'Classement de sélection Cadets pour une catégorie de poids cible : somme des points de l''année (catégorie Cadets) dans la cible + les 2 catégories voisines, + bonus Performance Hub. is_eligible = total >= 45.';

GRANT EXECUTE ON FUNCTION cadet_selection_points(TEXT, TEXT, INTEGER) TO anon, authenticated;

-- =====================================================
-- FIN
-- =====================================================
-- Exemple d'utilisation :
--   SELECT * FROM cadet_selection_points('M', '-41kg');
--   -- somme des points 2026 en -37kg, -41kg, -45kg (catégorie Cadets)
-- =====================================================
