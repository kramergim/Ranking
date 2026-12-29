-- =====================================================================
-- PASSAGE 2027 — ÉTAPE 1b : CLÔTURE DE LA SAISON 2026
-- =====================================================================
-- À lancer après 1_sauvegarde.sql et AVANT de créer le classement de décembre.
--   1. ajoute les 5 résultats des Championnats d'Europe Cadets 2026
--   2. met dans chaque profil le poids de la dernière compétition 2026
--   3. archive (statut Inactif) les athlètes sans aucun résultat en 2026
-- Aucun athlète ni résultat n'est supprimé, aucun résultat existant n'est
-- modifié. Relançable sans doublon. En cas d'erreur, rien n'est modifié.
-- =====================================================================
BEGIN;

DO $$
DECLARE v_event UUID; v_n INT; v_pb TEXT; v_m JSONB;
BEGIN
  IF to_regclass('sauvegarde.lots') IS NULL THEN
    RAISE EXCEPTION 'STOP : aucune sauvegarde trouvée. Lance d''abord 1_sauvegarde.sql. Rien n''a été modifié.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM sauvegarde.lots WHERE cree_le > now() - INTERVAL '24 hours') THEN
    RAISE EXCEPTION 'STOP : la dernière sauvegarde a plus de 24 h. Relance 1_sauvegarde.sql. Rien n''a été modifié.';
  END IF;
  IF to_regclass('public.ranking_season') IS NOT NULL THEN
    EXECUTE 'SELECT current_season FROM public.ranking_season' INTO v_n;
    IF v_n >= 2027 THEN RAISE EXCEPTION 'STOP : le passage à 2027 est déjà fait. Rien n''a été modifié.'; END IF;
  END IF;

  SELECT COUNT(*), (ARRAY_AGG(id))[1] INTO v_n, v_event FROM events
  WHERE name = 'European Cadet Championships' AND EXTRACT(YEAR FROM event_date) = 2026;
  IF v_n <> 1 THEN
    RAISE EXCEPTION 'STOP : % compétition(s) "European Cadet Championships" 2026 trouvée(s) au lieu d''une. Rien n''a été modifié.', v_n;
  END IF;

  -- nom comparé sans accents ni majuscules, dans les deux sens, + année de naissance
  WITH euro(nom, naissance, poids, place, victoires) AS (VALUES
  ('Hosseyn Hafaz',     2012, '-45kg', 17, 0),
  ('Mohamed Zuberi',    2014, '-41kg',  9, 0),
  ('Melin Öztekin',     2012, '-51kg',  5, 2),
  ('Helena Stefanovic', 2014, '-47kg', 17, 0),
  ('Sara Lukic',        2014, '-37kg', 17, 0)
  ), a AS (
    SELECT id, EXTRACT(YEAR FROM date_of_birth)::INT AS ne,
           regexp_replace(translate(lower(first_name || ' ' || last_name),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') AS n1,
           regexp_replace(translate(lower(last_name || ' ' || first_name),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') AS n2
    FROM athletes WHERE is_active
  )
  SELECT jsonb_agg(jsonb_build_object('nom', e.nom, 'poids', e.poids, 'place', e.place, 'victoires', e.victoires, 'id', a.id))
  INTO v_m
  FROM euro e LEFT JOIN a ON a.ne = e.naissance
   AND regexp_replace(translate(lower(e.nom),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') IN (a.n1, a.n2);

  SELECT string_agg(nom, ', ') INTO v_pb
  FROM (SELECT x->>'nom' AS nom FROM jsonb_array_elements(v_m) x GROUP BY 1 HAVING COUNT(x->>'id') <> 1) q;
  IF v_pb IS NOT NULL THEN
    RAISE EXCEPTION 'STOP, athlète introuvable ou en double : %. Rien n''a été modifié.', v_pb;
  END IF;

  INSERT INTO results (athlete_id, event_id, age_category, weight_category, final_rank, matches_won)
  SELECT (x->>'id')::UUID, v_event, 'Cadet', x->>'poids', (x->>'place')::INT, (x->>'victoires')::INT
  FROM jsonb_array_elements(v_m) x
  WHERE NOT EXISTS (SELECT 1 FROM results r WHERE r.athlete_id = (x->>'id')::UUID AND r.event_id = v_event);

  -- poids de la dernière compétition 2026 (même date : celle qui finit le plus tard ;
  -- si deux poids restent possibles, le profil n'est pas touché)
  WITH d AS (
    SELECT r.athlete_id, regexp_replace(replace(lower(r.weight_category), ' ', ''), 'kg$', '') || 'kg' AS poids,
           RANK() OVER (PARTITION BY r.athlete_id ORDER BY e.event_date DESC, (to_jsonb(e)->>'end_date') DESC NULLS LAST) AS rg
    FROM results r JOIN events e ON e.id = r.event_id
    WHERE EXTRACT(YEAR FROM e.event_date) = 2026 AND r.weight_category ~* '^\s*[-+]\s*\d+\s*(kg)?\s*$'
  ), u AS (
    SELECT athlete_id, MIN(poids) AS poids FROM d WHERE rg = 1 GROUP BY athlete_id HAVING COUNT(DISTINCT poids) = 1
  )
  UPDATE athletes a SET weight_category = u.poids
  FROM u WHERE u.athlete_id = a.id AND a.is_active AND a.weight_category IS DISTINCT FROM u.poids;

  -- archivage ; Lenny Hondzo est au HUB 2027 et reste donc actif
  UPDATE athletes a SET is_active = false
  WHERE a.is_active
    AND NOT EXISTS (SELECT 1 FROM results r JOIN events e ON e.id = r.event_id
                    WHERE r.athlete_id = a.id AND EXTRACT(YEAR FROM e.event_date) = 2026)
    AND NOT (lower(a.first_name || a.last_name) LIKE '%lenny%' AND lower(a.first_name || a.last_name) LIKE '%hondzo%');
END $$;
COMMIT;

-- ---------- Compte rendu (comparaison avec la dernière sauvegarde) ----------
WITH s AS (
  SELECT (l.ligne->>'id')::UUID AS id, l.ligne->>'weight_category' AS poids, (l.ligne->>'is_active')::BOOLEAN AS actif
  FROM sauvegarde.lignes l WHERE l.table_name = 'athletes' AND l.lot_id = (SELECT MAX(id) FROM sauvegarde.lots)
), a AS (
  SELECT x.id, regexp_replace(x.first_name || ' ' || x.last_name, '\s+', ' ', 'g') AS nom, x.gender, x.weight_category, x.is_active,
         EXTRACT(YEAR FROM x.date_of_birth)::INT AS ne
  FROM athletes x
), officiel(cat, g, liste) AS (VALUES
  ('Cadet','M','-33 -37 -41 -45 -49 -53 -57 -61 -65 +65'), ('Cadet','F','-29 -33 -37 -41 -44 -47 -51 -55 -59 +59'),
  ('Junior','M','-45 -48 -51 -55 -59 -63 -68 -73 -78 +78'), ('Junior','F','-42 -44 -46 -49 -52 -55 -59 -63 -68 +68'),
  ('Senior','M','-54 -58 -63 -68 -74 -80 -87 +87'), ('Senior','F','-46 -49 -53 -57 -62 -67 -73 +73')
), c AS (
  SELECT a.*, CASE WHEN ne BETWEEN 2013 AND 2015 THEN 'Cadet' WHEN ne BETWEEN 2010 AND 2012 THEN 'Junior' WHEN ne <= 2009 THEN 'Senior' END AS cat27 FROM a
)
SELECT * FROM (
  SELECT '0. ATTENTION' AS action, 'Classement de décembre 2026 déjà créé avant cette étape' AS athlete, NULL::TEXT AS avant, NULL::TEXT AS apres,
         'Il ne contient pas ces changements : à recréer' AS remarque
  WHERE EXISTS (SELECT 1 FROM ranking_snapshots WHERE snapshot_year = 2026 AND snapshot_month = 12)
  UNION ALL
  SELECT '1. EURO CADETS', a.nom, r.weight_category || ', place ' || r.final_rank, r.matches_won || ' victoire(s), ' || COALESCE(r.points_earned::TEXT, '?') || ' points',
         CASE WHEN NOT EXISTS (SELECT 1 FROM (VALUES ('-45kg',17,0),('-41kg',9,0),('-51kg',5,2),('-47kg',17,0),('-37kg',17,0)) v(p,f,w)
                               WHERE (v.p,v.f,v.w) = (r.weight_category,r.final_rank,r.matches_won))
              THEN 'Résultat déjà présent et différent : à vérifier' END
  FROM results r JOIN events e ON e.id = r.event_id JOIN a ON a.id = r.athlete_id
  WHERE e.name = 'European Cadet Championships' AND EXTRACT(YEAR FROM e.event_date) = 2026
  UNION ALL
  SELECT '2. POIDS MODIFIE', c.nom, s.poids, c.weight_category,
         CASE WHEN replace(c.weight_category,'kg','') <> ALL (string_to_array(o.liste,' ')) THEN 'N''existe pas en ' || c.cat27 || ' 2027 : à corriger' END
  FROM c JOIN s USING (id) LEFT JOIN officiel o ON o.cat = c.cat27 AND o.g = c.gender
  WHERE c.is_active AND s.poids IS DISTINCT FROM c.weight_category
  UNION ALL
  SELECT '3. POIDS INCHANGE, A CORRIGER', c.nom, s.poids, c.weight_category, 'N''existe pas en ' || c.cat27 || ' 2027'
  FROM c JOIN s USING (id) JOIN officiel o ON o.cat = c.cat27 AND o.g = c.gender
  WHERE c.is_active AND s.poids IS NOT DISTINCT FROM c.weight_category
    AND (c.weight_category IS NULL OR replace(lower(c.weight_category),'kg','') <> ALL (string_to_array(o.liste,' ')))
  UNION ALL
  SELECT '4. ARCHIVE', a.nom, 'Actif', 'Inactif', 'Aucun résultat en 2026'
  FROM a JOIN s USING (id) WHERE s.actif AND NOT a.is_active
) z ORDER BY action, athlete;
