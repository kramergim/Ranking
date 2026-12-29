-- =====================================================================
-- ÉTAPE 5 : TYPE DE COMPÉTITION (page « Participation »)
-- =====================================================================
-- Ajoute un type à chaque compétition 2026 et 2027 : TPC, SUISSE, EG
-- (tournois E et G) ou CHAMPIONNAT. N'a AUCUN effet sur les points.
-- Un type déjà choisi dans l'admin n'est jamais remplacé.
-- =====================================================================
BEGIN;
ALTER TABLE events ADD COLUMN IF NOT EXISTS circuit TEXT;
ALTER TABLE events DROP CONSTRAINT IF EXISTS events_circuit_check;
ALTER TABLE events ADD CONSTRAINT events_circuit_check CHECK (circuit IN ('TPC','SUISSE','EG','CHAMPIONNAT'));

UPDATE events SET circuit = CASE
    WHEN coefficient >= 5 OR (name ~* 'championship' AND name !~* 'swiss') THEN 'CHAMPIONNAT'
    WHEN level ~ '^[EG]\d' THEN 'EG'
    WHEN name ~* 'insubria|strasbourg|kaiserwinkel|bodensee|euregio' THEN 'TPC'      -- à confirmer
    WHEN name ~* 'schaffhausen|winterthur|cup trophy|twist|wattwil|geneva|krasniqi|swiss' THEN 'SUISSE'
  END
WHERE circuit IS NULL AND EXTRACT(YEAR FROM event_date) IN (2026, 2027);
COMMIT;

SELECT EXTRACT(YEAR FROM event_date)::INT AS saison, COALESCE(circuit, 'A CLASSER') AS type, name AS competition,
       to_char(event_date, 'DD.MM.YYYY') AS date, level AS niveau, coefficient
FROM events WHERE EXTRACT(YEAR FROM event_date) IN (2026, 2027)
ORDER BY 1 DESC, 2, event_date;
