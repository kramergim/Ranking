-- =====================================================================
-- ÉTAPE 13 : FIGER LA CATÉGORIE ET LE POIDS DES SÉLECTIONS
-- =====================================================================
-- Une sélection garde pour toujours la catégorie d'âge et le poids du
-- moment. Aujourd'hui elle affiche ceux du profil, qui changent.
--   * sélections existantes : valeurs combattues au championnat, sinon à la
--     dernière compétition avant celui-ci, sinon celles du profil
--   * prochaines sélections : figées automatiquement à l'ajout de l'athlète
-- Aucune sélection n'est ajoutée ni retirée. Relançable.
-- =====================================================================
BEGIN;
ALTER TABLE selection_decisions ADD COLUMN IF NOT EXISTS age_category TEXT, ADD COLUMN IF NOT EXISTS weight_category TEXT;

CREATE OR REPLACE FUNCTION freeze_selection_category() RETURNS TRIGGER
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  SELECT COALESCE(NEW.age_category, a.age_category), COALESCE(NEW.weight_category, a.weight_category)
  INTO NEW.age_category, NEW.weight_category FROM athletes a WHERE a.id = NEW.athlete_id;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS trigger_freeze_selection_category ON selection_decisions;
CREATE TRIGGER trigger_freeze_selection_category BEFORE INSERT ON selection_decisions
  FOR EACH ROW EXECUTE FUNCTION freeze_selection_category();

UPDATE selection_decisions d
SET age_category = q.age_category, weight_category = q.weight_category
FROM (
  SELECT d2.id, COALESCE(r.age_category, a.age_category) AS age_category, COALESCE(r.weight_category, a.weight_category) AS weight_category
  FROM selection_decisions d2
  JOIN selection_events se ON se.id = d2.selection_event_id
  JOIN athletes a ON a.id = d2.athlete_id
  LEFT JOIN LATERAL (
    SELECT r1.age_category, r1.weight_category
    FROM results r1 JOIN events e ON e.id = r1.event_id
    WHERE r1.athlete_id = d2.athlete_id AND e.event_date <= se.event_date
      AND EXTRACT(YEAR FROM e.event_date) = EXTRACT(YEAR FROM se.event_date)
    ORDER BY e.event_date DESC, e.coefficient DESC LIMIT 1) r ON true
) q
WHERE q.id = d.id AND d.age_category IS NULL;

-- Lecture publique : sélections publiées seulement, sans les notes internes
CREATE OR REPLACE VIEW public_selection_categories AS
SELECT d.selection_event_id, d.athlete_id, d.age_category, d.weight_category
FROM selection_decisions d JOIN selection_events se ON se.id = d.selection_event_id
WHERE se.is_published = true;
GRANT SELECT ON public_selection_categories TO anon, authenticated;
COMMIT;

SELECT se.name AS selection, a.first_name || ' ' || a.last_name AS athlete, d.age_category AS categorie_figee, d.weight_category AS poids_fige,
       a.age_category AS categorie_actuelle, a.weight_category AS poids_actuel
FROM selection_decisions d JOIN selection_events se ON se.id = d.selection_event_id JOIN athletes a ON a.id = d.athlete_id
ORDER BY se.event_date DESC, athlete;
