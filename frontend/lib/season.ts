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

// Carry-over for athletes in their first year of an age category:
// 20% of last year's points, unlocked by 5 points in coefficient 2+ events.
export const FIRST_YEAR_CARRY_OVER_RATE = 0.2;
export const CARRY_OVER_UNLOCK_POINTS = 5;

export const isFirstYearInCategory = (birthYear: number, season: number): boolean =>
  [12, 15, 18].includes(season - birthYear);

export interface PendingCarryOver {
  amount: number;
  earned: number;
  remaining: number;
}

export const getPendingCarryOver = (params: {
  birthYear: number | null;
  snapshotDate: string | null | undefined;
  lastYearPoints: number;
  carryOverPoints: number;
  results: { event_coefficient: number; points_earned: number }[];
}): PendingCarryOver | null => {
  const { birthYear, snapshotDate, lastYearPoints, carryOverPoints, results } = params;
  if (!birthYear || !snapshotDate || Number(snapshotDate.slice(0, 4)) !== CURRENT_SEASON) return null;
  if (!isFirstYearInCategory(birthYear, CURRENT_SEASON) || !(lastYearPoints > 0) || carryOverPoints > 0) return null;
  const earned = results
    .filter((r) => Number(r.event_coefficient) >= 2)
    .reduce((sum, r) => sum + Number(r.points_earned || 0), 0);
  return {
    amount: Math.round(lastYearPoints * FIRST_YEAR_CARRY_OVER_RATE * 10) / 10,
    earned,
    remaining: Math.max(0, CARRY_OVER_UNLOCK_POINTS - earned),
  };
};

// Age groups of a competition (events.age_groups: 'C', 'CJ', 'CJS'...).
export const AGE_GROUPS = [
  { code: 'C', label: 'Cadets' },
  { code: 'J', label: 'Juniors' },
  { code: 'S', label: 'Seniors' },
];

// Age groups that are not listed for a competition but whose results count too
// (white dashed square in the calendar). From 2027:
//   - G tournaments: every age group
//   - Cadet competitions: Juniors
// Major championships are excluded: only the listed age groups compete there.
export const getAlsoCountingGroups = (event: {
  year?: number | null;
  level?: string | null;
  circuit?: string | null;
  coefficient?: number | null;
  age_groups?: string | null;
}): string => {
  const listed = event.age_groups || '';
  const isMajor = event.circuit === 'CHAMPIONNAT' || Number(event.coefficient || 0) >= 5;
  if (!listed || isMajor || (event.year || 0) < 2027) return '';

  const isGTournament = event.circuit === 'EG' && /^G\d/.test(event.level || '');
  const counting = isGTournament ? 'CJS' : listed.includes('C') ? 'J' : '';
  return AGE_GROUPS.map((g) => g.code)
    .filter((code) => counting.includes(code) && !listed.includes(code))
    .join('');
};
