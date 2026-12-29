-- =====================================================================
-- POIDS 2027 : 9 athlètes dont le poids n'existe pas dans la catégorie
-- =====================================================================
-- Corrige le profil ET le classement « 2026 - Carry Over » (janvier 2027).
-- Points, rangs et autres classements inchangés. Relançable.
-- Si un athlète n'est pas trouvé, rien n'est modifié.
-- =====================================================================
BEGIN;
DO $$
DECLARE v_m JSONB; v_pb TEXT;
BEGIN
  WITH liste(nom, naissance, poids) AS (VALUES
    ('Melin Öztekin',      2012, '-52kg'),
    ('Leyla Dacic',        2010, '-68kg'),
    ('Zerina Shaini',      2010, '+68kg'),
    ('Lijana Rustemi',     2012, '+68kg'),
    ('Deniz Kilic',        2009, '-46kg'),
    ('Sofija Zivkovic',    2009, '+73kg'),
    ('Angelina Studer',    2009, '+73kg'),
    ('Laura Heldner',      2001, '-73kg'),
    ('Lukas Margaranovic', 2009, '-74kg')
  ), a AS (
    SELECT id, EXTRACT(YEAR FROM date_of_birth)::INT AS ne,
           regexp_replace(translate(lower(first_name || ' ' || last_name),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') AS n1,
           regexp_replace(translate(lower(last_name || ' ' || first_name),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') AS n2
    FROM athletes
  )
  SELECT jsonb_agg(jsonb_build_object('nom', l.nom, 'poids', l.poids, 'id', a.id)) INTO v_m
  FROM liste l LEFT JOIN a ON a.ne = l.naissance
   AND regexp_replace(translate(lower(l.nom),'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ','aaaaaaceeeeiiiinooooouuuuyy'),'[^a-z]','','g') IN (a.n1, a.n2);

  SELECT string_agg(nom, ', ') INTO v_pb
  FROM (SELECT x->>'nom' AS nom FROM jsonb_array_elements(v_m) x GROUP BY 1 HAVING COUNT(x->>'id') <> 1) q;
  IF v_pb IS NOT NULL THEN RAISE EXCEPTION 'STOP, introuvable ou en double : %. Rien n''a été modifié.', v_pb; END IF;

  UPDATE athletes a SET weight_category = x->>'poids'
  FROM jsonb_array_elements(v_m) x WHERE a.id = (x->>'id')::UUID;

  PERFORM set_config('app.bypass_snapshot_lock', 'on', true);  -- autorise la correction, uniquement ici
  UPDATE ranking_snapshot_data d SET weight_category = x->>'poids', athlete_weight_category = x->>'poids'
  FROM jsonb_array_elements(v_m) x, ranking_snapshots s
  WHERE d.athlete_id = (x->>'id')::UUID AND s.id = d.snapshot_id AND s.snapshot_year = 2027 AND s.snapshot_month = 1;
END $$;
COMMIT;

SELECT a.first_name || ' ' || a.last_name AS athlete, a.age_category AS categorie, a.weight_category AS poids_profil,
       d.weight_category AS poids_carry_over, d.total_points AS points,
       CASE WHEN a.weight_category = d.weight_category THEN 'OK' ELSE 'A VERIFIER' END AS controle
FROM ranking_snapshots s JOIN ranking_snapshot_data d ON d.snapshot_id = s.id JOIN athletes a ON a.id = d.athlete_id
WHERE s.snapshot_year = 2027 AND s.snapshot_month = 1
ORDER BY (a.weight_category IS NOT DISTINCT FROM d.weight_category), a.age_category, athlete;
