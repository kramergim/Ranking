// Active ranking season. Change this single value at each season change,
// together with the SQL season transition (supabase/transition_2027).
export const CURRENT_SEASON = 2027;

export const CADET_BIRTH_YEARS = { from: CURRENT_SEASON - 14, to: CURRENT_SEASON - 12 };
export const JUNIOR_BIRTH_YEARS = { from: CURRENT_SEASON - 17, to: CURRENT_SEASON - 15 };
export const SENIOR_MAX_BIRTH_YEAR = CURRENT_SEASON - 18;

// Best results counted per season (mirrors the ranking_season_rules table).
export const MAX_COUNTED_RESULTS = { cadet: 8, junior: 10, senior: 12 };

export const AGE_CATEGORY_HINT =
  `Cadet (${CADET_BIRTH_YEARS.from}-${CADET_BIRTH_YEARS.to}) • ` +
  `Junior (${JUNIOR_BIRTH_YEARS.from}-${JUNIOR_BIRTH_YEARS.to}) • ` +
  `Senior (≤${SENIOR_MAX_BIRTH_YEAR})`;

// Keep only the results of the season a published ranking belongs to.
export const isInSnapshotSeason = (eventDate: string | null, snapshotDate: string | null | undefined): boolean =>
  !eventDate || !snapshotDate || eventDate.slice(0, 4) === snapshotDate.slice(0, 4);

// Age category of a birth year in a given season.
export const ageCategoryForSeason = (birthYear: number, season: number): 'Cadet' | 'Junior' | 'Senior' | null => {
  const age = season - birthYear;
  if (age >= 18) return 'Senior';
  if (age >= 15) return 'Junior';
  if (age >= 12) return 'Cadet';
  return null;
};

// Competition types used by the admin participation page (events.circuit).
export type Circuit = 'TPC' | 'SUISSE' | 'EG' | 'CHAMPIONNAT';
export const CIRCUITS: { value: Circuit; label: string }[] = [
  { value: 'TPC', label: 'TPC' },
  { value: 'SUISSE', label: 'Suisse' },
  { value: 'EG', label: 'E / G' },
  { value: 'CHAMPIONNAT', label: 'Championnat' },
];

// Maximum number of competitions per season. Alert only: no effect on points.
export const PARTICIPATION_LIMITS: Record<
  'Cadet' | 'Junior' | 'Senior',
  Partial<Record<Circuit, number>> & { total: number }
> = {
  Cadet: { TPC: 4, EG: 2, total: 12 },
  Junior: { EG: 10, total: 14 },
  Senior: { total: 16 },
};
