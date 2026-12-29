-- =====================================================================
-- PASSAGE 2027 — ÉTAPE 4 : HUB 2027 (34 athlètes)
-- =====================================================================
-- Source : "Swiss Taekwondo HUB - National Team 2027".
-- Donne +5 points à ces athlètes et retire le bonus HUB à tous les autres.
-- Noms écrits comme sur le site ; contrôle avec l'année de naissance.
-- Athlète absent de la base : il est signalé, les autres sont mis à jour,
-- mais les classements 2027 restent bloqués jusqu'à ce que la liste soit
-- complète (créer l'athlète dans l'admin, puis relancer ce script).
-- =====================================================================
BEGIN;
DO $$
DECLARE v_pb TEXT; v_m JSONB;
BEGIN
  IF to_regclass('public.ranking_season') IS NULL THEN
    RAISE EXCEPTION 'STOP : lance d''abord 3_transition.sql. Rien n''a été modifié.';
  END IF;
  IF current_ranking_season() <> 2027 THEN
    RAISE EXCEPTION 'STOP : la saison active n''est pas 2027. Rien n''a été modifié.';
  END IF;

  WITH liste_hub(nom, naissance, niveau) AS (VALUES
  ('Petruzziello Dario', 2011, 'High Performance'),
  ('Davud Güllü', 2010, 'High Performance'),
  ('Kubilay Kaan Üzmez', 2011, 'High Performance'),
  ('Melin Öztekin', 2012, 'High Performance'),
  ('Sophie Lewis', 2010, 'High Performance'),
  ('Akedjro Aissa', 2013, 'Development'),
  ('Reusser Freya', 2013, 'Development'),
  ('Helena Stefanovic', 2014, 'Development'),
  ('Zuberi Mohamed', 2014, 'Development'),
  ('Djuric Sanja', 2013, 'Development'),
  ('Lukic Sara', 2014, 'Development'),
  ('Elena Stevanovic', 2010, 'Development'),
  ('Hosseyn Hafaz', 2012, 'Development'),
  ('Leyla Dacic', 2010, 'Development'),
  ('Lion Simic', 2011, 'Development'),
  ('Medina Zejneli', 2011, 'Development'),
  ('Abdullah Peyrew', 2011, 'Development'),
  ('Quimek Ruiz', 2011, 'Development'),
  ('Dionis Memeti', 2008, 'Development'),
  ('Laura Heldner', 2001, 'Development'),
  ('Nathan Roulier', 2009, 'Development'),
  ('Nour Bourhalla', 2008, 'Development'),
  ('Oscar Casella', 2008, 'Development'),
  ('Sofija Zivkovic', 2009, 'Development'),
  ('Warrwick Galland', 2004, 'Development'),
  ('Lenny Hondzo', 2015, 'Foundation'),
  ('Zenuni Onid', 2013, 'Foundation'),
  ('Stevan Ristic', 2014, 'Foundation'),
  ('Una Skojkovic', 2013, 'Foundation'),
  ('Younes Awad', 2014, 'Foundation'),
  ('Eble Constantino', 2010, 'Foundation'),
  ('Nemanja Ristic', 2010, 'Foundation'),
  ('Rania Bourhalla', 2011, 'Foundation'),
  ('Manal Korchi', 2008, 'Foundation')
  ), a AS (
    SELECT id, EXTRACT(YEAR FROM date_of_birth)::INT AS ne,
           regexp_replace(translate(lower(first_name || ' ' || last_name),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') AS n1,
           regexp_replace(translate(lower(last_name || ' ' || first_name),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') AS n2
    FROM athletes
  )
  SELECT jsonb_agg(jsonb_build_object('nom', h.nom, 'niveau', h.niveau, 'id', a.id)) INTO v_m
  FROM liste_hub h
  LEFT JOIN a ON a.ne = h.naissance AND regexp_replace(translate(lower(h.nom),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') IN (a.n1, a.n2);

  SELECT string_agg(nom, ', ') INTO v_pb FROM (SELECT nom FROM (SELECT x->>'nom' AS nom, x->>'niveau' AS niveau, (x->>'id')::UUID AS id FROM jsonb_array_elements(v_m) x) m GROUP BY nom HAVING COUNT(id) > 1) q;
  IF v_pb IS NOT NULL THEN RAISE EXCEPTION 'STOP, athlète en double dans la base : %. Rien n''a été modifié.', v_pb; END IF;

  UPDATE athletes a SET hub_level = (SELECT m.niveau FROM (SELECT x->>'nom' AS nom, x->>'niveau' AS niveau, (x->>'id')::UUID AS id FROM jsonb_array_elements(v_m) x) m WHERE m.id = a.id)
  WHERE a.hub_level IS DISTINCT FROM (SELECT m.niveau FROM (SELECT x->>'nom' AS nom, x->>'niveau' AS niveau, (x->>'id')::UUID AS id FROM jsonb_array_elements(v_m) x) m WHERE m.id = a.id);
  UPDATE athletes a SET is_active = true WHERE NOT COALESCE(a.is_active, false) AND a.id IN (SELECT m.id FROM (SELECT x->>'nom' AS nom, x->>'niveau' AS niveau, (x->>'id')::UUID AS id FROM jsonb_array_elements(v_m) x) m WHERE m.id IS NOT NULL);
  UPDATE ranking_season SET hub_confirmed = NOT EXISTS (SELECT 1 FROM (SELECT x->>'nom' AS nom, x->>'niveau' AS niveau, (x->>'id')::UUID AS id FROM jsonb_array_elements(v_m) x) m WHERE m.id IS NULL) WHERE id;

  -- pour le compte rendu
  PERFORM set_config('app.hub_absents', COALESCE((SELECT string_agg(nom, ', ') FROM (SELECT x->>'nom' AS nom, x->>'niveau' AS niveau, (x->>'id')::UUID AS id FROM jsonb_array_elements(v_m) x) m WHERE m.id IS NULL), ''), false);
END $$;
COMMIT;

SELECT * FROM (
  SELECT '0. A CREER, puis relancer ce script' AS statut, current_setting('app.hub_absents', true) AS athlete, NULL::TEXT AS categorie, NULL::TEXT AS niveau, NULL::INT AS bonus
  WHERE current_setting('app.hub_absents', true) <> ''
  UNION ALL
  SELECT '1. HUB 2027 (' || COUNT(*) OVER () || ' athlètes)', regexp_replace(first_name || ' ' || last_name, '\s+', ' ', 'g'), age_category, hub_level, 5
  FROM athletes WHERE hub_level IS NOT NULL
) z ORDER BY statut, categorie, niveau, athlete;
