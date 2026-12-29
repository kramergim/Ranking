-- =====================================================================
-- ÉTAPE 6 : DATES DE NAISSANCE — SEULE L'ANNÉE RESTE PUBLIQUE
-- =====================================================================
-- À lancer APRÈS la publication des pages modifiées (commit + push).
-- Les visiteurs non connectés ne peuvent plus lire la date de naissance
-- complète, l'e-mail, le téléphone ni le numéro de licence des athlètes.
-- Rien ne change pour l'admin. Aucune donnée n'est supprimée.
-- =====================================================================
BEGIN;
DO $$
DECLARE v_cols TEXT;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='athletes' AND column_name='birth_year') THEN
    RAISE EXCEPTION 'STOP : la colonne birth_year manque. Rien n''a été modifié.';
  END IF;
  IF EXISTS (SELECT 1 FROM athletes WHERE date_of_birth IS NOT NULL AND birth_year IS DISTINCT FROM EXTRACT(YEAR FROM date_of_birth)::INT) THEN
    UPDATE athletes SET birth_year = EXTRACT(YEAR FROM date_of_birth)::INT
    WHERE date_of_birth IS NOT NULL AND birth_year IS DISTINCT FROM EXTRACT(YEAR FROM date_of_birth)::INT;
  END IF;

  SELECT string_agg(quote_ident(column_name), ', ' ORDER BY ordinal_position) INTO v_cols
  FROM information_schema.columns
  WHERE table_schema='public' AND table_name='athletes'
    AND column_name NOT IN ('date_of_birth','email','phone','license_number');
  REVOKE SELECT ON athletes FROM anon;
  EXECUTE format('GRANT SELECT (%s) ON athletes TO anon', v_cols);

  -- vues internes (non utilisées par le site public) qui contiennent aussi la date complète
  IF to_regclass('public.ranking_live') IS NOT NULL THEN REVOKE SELECT ON ranking_live FROM anon; END IF;
  IF to_regclass('public.athlete_category_info') IS NOT NULL THEN REVOKE SELECT ON athlete_category_info FROM anon; END IF;
END $$;

-- Section Cadets de la page Qualifications : 1er janvier de l'année de naissance
CREATE OR REPLACE FUNCTION cadet_athlete_info(p_athlete_id UUID)
RETURNS TABLE (full_name TEXT, club TEXT, gender TEXT, age_category TEXT, weight_category TEXT,
               photo_url TEXT, hub_level TEXT, date_of_birth DATE)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT a.first_name || ' ' || a.last_name, a.club, a.gender, a.age_category, a.weight_category,
         a.photo_url, a.hub_level, date_trunc('year', a.date_of_birth)::DATE
  FROM athletes a WHERE a.id = p_athlete_id;
$$;
COMMIT;

SELECT column_name AS donnee,
       CASE WHEN has_column_privilege('anon', 'public.athletes', column_name, 'SELECT') THEN 'publique' ELSE 'protégée' END AS acces
FROM information_schema.columns WHERE table_schema='public' AND table_name='athletes' ORDER BY 2 DESC, ordinal_position;
