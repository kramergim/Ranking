import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { requireAuth } from '@/lib/auth/serverAuth';
import {
  CIRCUITS,
  CURRENT_SEASON,
  Circuit,
  PARTICIPATION_LIMITS,
  ageCategoryForSeason,
} from '@/lib/season';

export const metadata = { title: 'Participation | Admin' };
export const dynamic = 'force-dynamic';

const CATEGORIES = ['Cadet', 'Junior', 'Senior'] as const;
const PAGE_SIZE = 1000;

interface Row {
  id: string;
  name: string;
  club: string;
  counts: Record<string, number>;
  total: number;
  status: 'over' | 'max' | 'ok';
}

const cellClass = (count: number, limit?: number) => {
  if (!limit) return 'text-gray-700';
  if (count > limit) return 'bg-red-100 text-red-800 font-bold';
  if (count === limit) return 'bg-orange-100 text-orange-800 font-semibold';
  return 'text-green-700';
};

const STATUS = {
  over: { label: 'Dépassé', className: 'bg-red-100 text-red-800' },
  max: { label: 'Au maximum', className: 'bg-orange-100 text-orange-800' },
  ok: { label: 'OK', className: 'bg-green-100 text-green-800' },
};

export default async function ParticipationPage({
  searchParams,
}: {
  searchParams: { saison?: string };
}) {
  await requireAuth(['admin', 'selector']);
  const supabase = createClient();
  const season = Number(searchParams.saison) || CURRENT_SEASON;

  const { data: events, error: eventsError } = await supabase
    .from('events')
    .select('id, name, event_date, circuit')
    .gte('event_date', `${season}-01-01`)
    .lte('event_date', `${season}-12-31`)
    .order('event_date', { ascending: true });

  if (eventsError) {
    return (
      <div>
        <h1 className="text-3xl font-bold text-gray-900 mb-6">Participation</h1>
        <p className="text-red-600">
          Chargement impossible. Vérifie que le script « 5_types_competitions.sql » a été exécuté.
        </p>
      </div>
    );
  }

  const circuitByEvent = new Map((events || []).map((e: any) => [e.id, e.circuit as Circuit | null]));
  const eventIds = Array.from(circuitByEvent.keys());

  const results: any[] = [];
  let resultsError = false;
  for (let from = 0; eventIds.length > 0; from += PAGE_SIZE) {
    const { data, error } = await supabase
      .from('results')
      .select('id, athlete_id, event_id, athletes!inner (first_name, last_name, club, date_of_birth, is_active)')
      .in('event_id', eventIds)
      .order('id', { ascending: true })
      .range(from, from + PAGE_SIZE - 1);
    if (error) {
      resultsError = true;
      break;
    }
    results.push(...(data || []));
    if (!data || data.length < PAGE_SIZE) break;
  }

  // One competition counts once per athlete, even with two weight categories.
  const byAthlete = new Map<string, { athlete: any; events: Set<string> }>();
  results.forEach((r) => {
    const athlete = Array.isArray(r.athletes) ? r.athletes[0] : r.athletes;
    if (!athlete?.is_active) return;
    if (!byAthlete.has(r.athlete_id)) byAthlete.set(r.athlete_id, { athlete, events: new Set() });
    byAthlete.get(r.athlete_id)!.events.add(r.event_id);
  });

  const rows: Record<string, Row[]> = { Cadet: [], Junior: [], Senior: [] };
  byAthlete.forEach(({ athlete, events: played }, id) => {
    const category = athlete.date_of_birth
      ? ageCategoryForSeason(Number(athlete.date_of_birth.slice(0, 4)), season)
      : null;
    if (!category) return;
    const limits = PARTICIPATION_LIMITS[category];
    const counts: Record<string, number> = {};
    played.forEach((eventId) => {
      const circuit = circuitByEvent.get(eventId) || 'NONE';
      counts[circuit] = (counts[circuit] || 0) + 1;
    });
    const checks: [number, number | undefined][] = [
      [played.size, limits.total],
      ...CIRCUITS.map((c): [number, number | undefined] => [counts[c.value] || 0, limits[c.value]]),
    ];
    rows[category].push({
      id,
      name: `${athlete.first_name} ${athlete.last_name}`.replace(/\s+/g, ' '),
      club: athlete.club || '',
      counts,
      total: played.size,
      status: checks.some(([n, max]) => max !== undefined && n > max)
        ? 'over'
        : checks.some(([n, max]) => max !== undefined && n === max)
          ? 'max'
          : 'ok',
    });
  });
  const order = { over: 0, max: 1, ok: 2 };
  CATEGORIES.forEach((c) =>
    rows[c].sort((a, b) => order[a.status] - order[b.status] || b.total - a.total || a.name.localeCompare(b.name))
  );

  const unclassified = (events || []).filter((e: any) => !e.circuit);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap justify-between items-center gap-3">
        <div>
          <h1 className="text-3xl font-bold text-gray-900">Participation {season}</h1>
          <p className="text-sm text-gray-600 mt-1">
            Nombre de compétitions par athlète, d'après les résultats saisis. Alerte uniquement : aucun point retiré.
          </p>
        </div>
        <div className="flex gap-2">
          {[CURRENT_SEASON - 1, CURRENT_SEASON].map((s) => (
            <Link
              key={s}
              href={`/admin/participation?saison=${s}`}
              className={`px-4 py-2 rounded-lg text-sm font-medium border ${
                s === season ? 'bg-blue-600 text-white border-blue-600' : 'bg-white text-gray-700 border-gray-300'
              }`}
            >
              {s}
            </Link>
          ))}
        </div>
      </div>

      {resultsError && (
        <p className="rounded-lg bg-red-50 p-4 text-sm text-red-800">
          Erreur lors du chargement des résultats : les compteurs ci-dessous sont incomplets.
        </p>
      )}

      {unclassified.length > 0 && (
        <div className="rounded-lg bg-orange-50 border border-orange-200 p-4 text-sm text-orange-900">
          <p className="font-semibold mb-1">Compétitions sans type (comptées dans le total seulement)</p>
          {unclassified.map((e: any) => (
            <Link key={e.id} href={`/admin/events/${e.id}/edit`} className="underline mr-4">
              {e.name}
            </Link>
          ))}
        </div>
      )}

      {CATEGORIES.map((category) => {
        const limits = PARTICIPATION_LIMITS[category];
        return (
          <section key={category} className="bg-white rounded-lg shadow overflow-hidden">
            <h2 className="px-6 py-4 text-lg font-bold text-gray-900 border-b">
              {category} <span className="text-sm font-normal text-gray-500">({rows[category].length} athlètes)</span>
            </h2>
            {rows[category].length === 0 ? (
              <p className="px-6 py-6 text-sm text-gray-500">Aucun résultat saisi pour {season}.</p>
            ) : (
              <div className="overflow-x-auto">
                <table className="min-w-full text-sm">
                  <thead className="bg-gray-50 text-gray-600 text-left">
                    <tr>
                      <th className="px-6 py-3">Athlète</th>
                      <th className="px-4 py-3">Club</th>
                      {CIRCUITS.map((c) => (
                        <th key={c.value} className="px-4 py-3 text-center whitespace-nowrap">
                          {c.label}
                          {limits[c.value] ? ` (max ${limits[c.value]})` : ''}
                        </th>
                      ))}
                      <th className="px-4 py-3 text-center whitespace-nowrap">Total (max {limits.total})</th>
                      <th className="px-4 py-3">Statut</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-gray-100">
                    {rows[category].map((row) => (
                      <tr key={row.id}>
                        <td className="px-6 py-3 font-medium text-gray-900 whitespace-nowrap">{row.name}</td>
                        <td className="px-4 py-3 text-gray-600">{row.club}</td>
                        {CIRCUITS.map((c) => (
                          <td
                            key={c.value}
                            className={`px-4 py-3 text-center ${cellClass(row.counts[c.value] || 0, limits[c.value])}`}
                          >
                            {row.counts[c.value] || 0}
                          </td>
                        ))}
                        <td className={`px-4 py-3 text-center ${cellClass(row.total, limits.total)}`}>{row.total}</td>
                        <td className="px-4 py-3">
                          <span className={`px-2 py-1 rounded text-xs font-semibold ${STATUS[row.status].className}`}>
                            {STATUS[row.status].label}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>
        );
      })}
    </div>
  );
}
