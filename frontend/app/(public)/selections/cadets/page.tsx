'use client';

import { useState, useEffect } from 'react';
import { createPortal } from 'react-dom';
import { supabase } from '@/lib/supabase/client';
import {
  Award,
  Info,
  CheckCircle2,
  X,
  Trophy,
  Medal,
  Calendar,
  User,
  Users,
  Target,
  Weight,
  Hash,
} from 'lucide-react';

// Eligibility threshold (points) defined by the selection regulations.
const ELIGIBILITY_THRESHOLD = 45;
const ALL = 'ALL';

interface LadderRow {
  gender: string;
  position: number;
  weight_category: string;
}

interface SelectionRow {
  athlete_id: string;
  athlete_name: string;
  club: string | null;
  weight_category: string | null;
  target_category_points?: number;
  competition_points: number;
  hub_bonus_points: number;
  total_points: number;
  gold_medals?: number;
  silver_medals?: number;
  bronze_medals?: number;
  is_eligible: boolean;
  rank_position: number;
}

interface CompetitionRow {
  event_name: string;
  event_date: string;
  event_level: string | null;
  age_category: string | null;
  weight_category: string | null;
  final_rank: number;
  matches_won: number;
  points_earned: number;
  coefficient: number;
  calculation_explanation: string | null;
}

interface AthleteInfo {
  full_name: string;
  club: string | null;
  gender: string | null;
  age_category: string | null;
  weight_category: string | null;
  photo_url: string | null;
  hub_level: string | null;
  date_of_birth: string | null;
}

const ordinal = (n: number) => (n === 1 ? 'st' : n === 2 ? 'nd' : n === 3 ? 'rd' : 'th');

const fmt = (n: number) => (Number.isInteger(n) ? String(n) : n.toFixed(1));

const formatDate = (d: string) =>
  new Date(d).toLocaleDateString('en-US', { day: 'numeric', month: 'long', year: 'numeric' });

// Medal counts (gold / silver / bronze) with coloured icons and ×N counts.
function MedalsCell({
  gold,
  silver,
  bronze,
  light,
}: {
  gold: number;
  silver: number;
  bronze: number;
  light?: boolean;
}) {
  if (!gold && !silver && !bronze) {
    return <span className={`text-sm ${light ? 'text-white/40' : 'text-gray-300'}`}>—</span>;
  }
  const items: { count: number; color: string; label: string }[] = [
    { count: gold, color: 'text-yellow-500', label: 'Gold' },
    { count: silver, color: 'text-gray-400', label: 'Silver' },
    { count: bronze, color: 'text-amber-700', label: 'Bronze' },
  ];
  return (
    <div className="flex items-center justify-center gap-2">
      {items
        .filter((m) => m.count > 0)
        .map((m) => (
          <span key={m.label} title={m.label} className="inline-flex items-center gap-0.5">
            <Medal className={`w-4 h-4 ${m.color}`} />
            <span className={`text-xs font-semibold ${light ? 'text-white' : 'text-gray-700'}`}>
              {m.count}×
            </span>
          </span>
        ))}
    </div>
  );
}

export default function CadetSelectionPage() {
  const [gender, setGender] = useState<'M' | 'F'>('M');
  const [ladder, setLadder] = useState<LadderRow[]>([]);
  const [targetWeight, setTargetWeight] = useState<string>(ALL);
  const [rows, setRows] = useState<SelectionRow[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [selected, setSelected] = useState<SelectionRow | null>(null);

  const isAll = targetWeight === ALL;

  // Load the weight-category ladder once.
  useEffect(() => {
    const loadLadder = async () => {
      const { data, error } = await supabase
        .from('cadet_weight_ladder')
        .select('gender, position, weight_category')
        .order('gender', { ascending: true })
        .order('position', { ascending: true });

      if (error) {
        console.error('Error loading weight ladder:', error);
        setError('Error loading weight categories.');
        return;
      }
      setLadder(data || []);
    };
    loadLadder();
  }, []);

  const weightsForGender = ladder.filter((l) => l.gender === gender);

  // Keep the selected weight valid when gender changes (default: All).
  useEffect(() => {
    if (!isAll) {
      const stillValid = weightsForGender.some((w) => w.weight_category === targetWeight);
      if (!stillValid) setTargetWeight(ALL);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [gender, ladder]);

  // Load the ranking whenever gender / target changes.
  useEffect(() => {
    const loadRanking = async () => {
      setLoading(true);
      setError(null);
      try {
        const { data, error } = isAll
          ? await supabase.rpc('cadet_points_overview', { p_gender: gender })
          : await supabase.rpc('cadet_selection_points', {
              p_gender: gender,
              p_target_weight: targetWeight,
            });
        if (error) throw error;
        setRows((data as SelectionRow[]) || []);
      } catch (err: any) {
        console.error('Error loading cadet points:', err);
        setError('Error loading the ranking.');
        setRows([]);
      } finally {
        setLoading(false);
      }
    };
    loadRanking();
  }, [gender, targetWeight, isAll]);

  const eligibleCount = rows.filter((r) => r.is_eligible).length;

  return (
    <div className="min-h-screen">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 md:py-12">
        {/* Header */}
        <div className="mb-6 md:mb-8">
          <div className="bg-white/70 backdrop-blur-xl rounded-3xl p-4 sm:p-6 md:p-10 shadow-xl border border-white/30">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 sm:w-12 sm:h-12 bg-red-600/10 rounded-xl flex items-center justify-center">
                <Award className="w-5 h-5 sm:w-6 sm:h-6 text-red-600" />
              </div>
              <h1 className="text-xl sm:text-2xl md:text-4xl font-bold text-gray-900">
                Cadet Selection — Points Ranking
              </h1>
            </div>
            <p className="text-sm md:text-base text-gray-600 max-w-3xl">
              Points collected this year toward the target weight category. An athlete adds up the
              points won in the selected category, plus the category directly above and directly
              below, plus 5 points if part of the Performance Hub. Select{' '}
              <span className="font-semibold">All categories</span> to see every athlete.
            </p>
          </div>
        </div>

        {/* Controls */}
        <div className="bg-white/70 backdrop-blur-xl rounded-2xl shadow-xl border border-white/30 p-4 md:p-6 mb-6">
          <div className="flex flex-col sm:flex-row gap-4 sm:items-end">
            {/* Gender */}
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-2">Gender</label>
              <div className="inline-flex rounded-xl bg-gray-100 p-1">
                <button
                  onClick={() => setGender('M')}
                  className={`px-4 py-2 text-sm font-semibold rounded-lg transition-colors ${
                    gender === 'M' ? 'bg-white text-red-600 shadow-sm' : 'text-gray-600'
                  }`}
                >
                  Boys
                </button>
                <button
                  onClick={() => setGender('F')}
                  className={`px-4 py-2 text-sm font-semibold rounded-lg transition-colors ${
                    gender === 'F' ? 'bg-white text-red-600 shadow-sm' : 'text-gray-600'
                  }`}
                >
                  Girls
                </button>
              </div>
            </div>

            {/* Weight category */}
            <div className="flex-1 max-w-xs">
              <label className="block text-sm font-semibold text-gray-700 mb-2">
                Weight category
              </label>
              <select
                value={targetWeight}
                onChange={(e) => setTargetWeight(e.target.value)}
                className="w-full px-4 py-2 rounded-xl border border-gray-300 bg-white text-gray-900 focus:ring-2 focus:ring-red-500 focus:border-red-500"
              >
                <option value={ALL}>All categories</option>
                {weightsForGender.map((w) => (
                  <option key={w.weight_category} value={w.weight_category}>
                    {w.weight_category}
                  </option>
                ))}
              </select>
            </div>

            {/* Summary badge */}
            <div className="sm:ml-auto">
              {isAll ? (
                <div className="inline-flex items-center gap-2 px-4 py-2 bg-gray-50 border border-gray-200 rounded-xl">
                  <Trophy className="w-4 h-4 text-gray-500" />
                  <span className="text-sm font-semibold text-gray-700">
                    {rows.length} athlete{rows.length > 1 ? 's' : ''}
                  </span>
                </div>
              ) : (
                <div className="inline-flex items-center gap-2 px-4 py-2 bg-green-50 border border-green-200 rounded-xl">
                  <CheckCircle2 className="w-4 h-4 text-green-700" />
                  <span className="text-sm font-semibold text-green-800">
                    {eligibleCount} eligible (≥ {ELIGIBILITY_THRESHOLD} pts)
                  </span>
                </div>
              )}
            </div>
          </div>
        </div>

        {/* Table */}
        {loading ? (
          <div className="bg-white/70 backdrop-blur-xl rounded-2xl shadow-xl border border-white/30 p-8 md:p-12 text-center">
            <div className="inline-block w-10 h-10 border-4 border-red-600 border-t-transparent rounded-full animate-spin mb-4"></div>
            <p className="text-gray-700 text-sm md:text-lg">Loading ranking...</p>
          </div>
        ) : error ? (
          <div className="bg-red-50/70 backdrop-blur-lg border border-red-200 rounded-2xl p-6">
            <p className="text-red-800 text-sm md:text-lg">{error}</p>
          </div>
        ) : rows.length === 0 ? (
          <div className="bg-white/60 backdrop-blur-lg rounded-2xl p-8 md:p-12 text-center border border-white/40 shadow-lg">
            <p className="text-gray-600 text-sm md:text-lg">
              No athlete with points in this selection yet.
            </p>
          </div>
        ) : (
          <div className="bg-white/80 backdrop-blur-lg shadow-xl overflow-hidden rounded-2xl border border-white/40">
            <div className="overflow-x-auto">
              <table className="min-w-full">
                <thead>
                  <tr className="bg-white/50 border-b border-white/40">
                    <th className="px-4 py-3 text-left text-xs font-bold text-gray-700 uppercase tracking-wider">#</th>
                    <th className="px-4 py-3 text-left text-xs font-bold text-gray-700 uppercase tracking-wider">Athlete</th>
                    <th className="px-4 py-3 text-center text-xs font-bold text-gray-700 uppercase tracking-wider">Medals</th>
                    <th className="px-4 py-3 text-center text-xs font-bold text-gray-700 uppercase tracking-wider whitespace-nowrap">Current cat.</th>
                    {!isAll && (
                      <th className="px-4 py-3 text-center text-xs font-bold text-red-700 uppercase tracking-wider whitespace-nowrap">In category</th>
                    )}
                    <th className="px-4 py-3 text-center text-xs font-bold text-gray-700 uppercase tracking-wider whitespace-nowrap">
                      {isAll ? 'Comp. pts' : '+1/-1 cats'}
                    </th>
                    <th className="px-4 py-3 text-center text-xs font-bold text-gray-700 uppercase tracking-wider">Hub</th>
                    <th className="px-4 py-3 text-center text-xs font-bold text-gray-700 uppercase tracking-wider">Total</th>
                    {!isAll && (
                      <th className="px-4 py-3 text-center text-xs font-bold text-gray-700 uppercase tracking-wider">Status</th>
                    )}
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                  {rows.map((r) => (
                    <tr
                      key={r.athlete_id}
                      onClick={() => setSelected(r)}
                      className={`cursor-pointer ${
                        !isAll && r.is_eligible
                          ? 'bg-green-50/40 hover:bg-green-50/80'
                          : 'hover:bg-gray-50/70'
                      }`}
                    >
                      <td className="px-4 py-3 text-sm font-semibold text-gray-500">{r.rank_position}</td>
                      <td className="px-4 py-3 whitespace-nowrap text-sm font-medium text-gray-900 underline decoration-gray-300 underline-offset-2">
                        {r.athlete_name}
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap">
                        <MedalsCell
                          gold={r.gold_medals ?? 0}
                          silver={r.silver_medals ?? 0}
                          bronze={r.bronze_medals ?? 0}
                        />
                      </td>
                      <td className="px-4 py-3 text-center text-sm text-gray-600">{r.weight_category || '—'}</td>
                      {!isAll && (
                        <td className="px-4 py-3 text-center text-sm font-semibold text-red-700">
                          {fmt(r.target_category_points ?? 0)}
                        </td>
                      )}
                      <td className="px-4 py-3 text-center text-sm text-gray-700">
                        {isAll
                          ? fmt(r.competition_points)
                          : fmt(r.competition_points - (r.target_category_points ?? 0))}
                      </td>
                      <td className="px-4 py-3 text-center text-sm text-gray-500">
                        {r.hub_bonus_points > 0 ? `+${fmt(r.hub_bonus_points)}` : '—'}
                      </td>
                      <td className="px-4 py-3 text-center text-sm font-bold text-gray-900">{fmt(r.total_points)}</td>
                      {!isAll && (
                        <td className="px-4 py-3 text-center">
                          {r.is_eligible ? (
                            <span className="inline-flex items-center gap-1 px-2.5 py-1 text-xs font-semibold rounded-full bg-green-100 text-green-800 border border-green-200">
                              <CheckCircle2 className="w-3.5 h-3.5" />
                              Eligible
                            </span>
                          ) : (
                            <span className="inline-flex px-2.5 py-1 text-xs font-medium rounded-full bg-gray-100 text-gray-500 border border-gray-200">
                              —
                            </span>
                          )}
                        </td>
                      )}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}

        {/* Explanatory note */}
        <div className="mt-8 bg-yellow-50/70 border border-yellow-200/60 rounded-2xl p-4 flex items-start gap-3">
          <Info className="w-5 h-5 text-yellow-700 mt-0.5 flex-shrink-0" />
          <div className="text-sm text-gray-700 leading-relaxed space-y-1">
            <p>
              <span className="font-semibold">How to read this ranking:</span> only points won this
              year in the Cadet category count. Previous-year points (carry-over) do not count. The
              total reads simply: <span className="font-semibold">In category</span> (selected weight
              category) + <span className="font-semibold">+1/-1 cats</span> (the two neighbouring
              categories) + <span className="font-semibold">Hub</span> ={' '}
              <span className="font-semibold">Total</span>.
            </p>
            <p>
              Reaching <span className="font-semibold">{ELIGIBILITY_THRESHOLD} points</span> makes an
              athlete <span className="font-semibold">eligible</span> for selection. The final
              selection is then decided by the Kyorugi Sport Department among the eligible athletes.
            </p>
          </div>
        </div>
      </div>

      {/* Athlete detail drawer */}
      {selected && (
        <AthleteDrawer
          athlete={selected}
          isAll={isAll}
          rankContext={isAll ? 'All categories' : targetWeight}
          onClose={() => setSelected(null)}
        />
      )}
    </div>
  );
}

// ---------------------------------------------------------------------------
// Drawer: athlete profile — same aesthetic as the public rankings panel.
// ---------------------------------------------------------------------------
function AthleteDrawer({
  athlete,
  isAll,
  rankContext,
  onClose,
}: {
  athlete: SelectionRow;
  isAll: boolean;
  rankContext: string;
  onClose: () => void;
}) {
  const [info, setInfo] = useState<AthleteInfo | null>(null);
  const [comps, setComps] = useState<CompetitionRow[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const [infoRes, compsRes] = await Promise.all([
          supabase.rpc('cadet_athlete_info', { p_athlete_id: athlete.athlete_id }),
          supabase.rpc('cadet_athlete_competitions', { p_athlete_id: athlete.athlete_id }),
        ]);
        if (infoRes.error) throw infoRes.error;
        if (compsRes.error) throw compsRes.error;
        setInfo(((infoRes.data as AthleteInfo[]) || [])[0] || null);
        setComps((compsRes.data as CompetitionRow[]) || []);
      } catch (err: any) {
        console.error('Error loading athlete detail:', err);
        setError('Error loading athlete details.');
        setComps([]);
      } finally {
        setLoading(false);
      }
    };
    load();
  }, [athlete.athlete_id]);

  // Close on escape key
  useEffect(() => {
    const handleEscape = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', handleEscape);
    return () => window.removeEventListener('keydown', handleEscape);
  }, [onClose]);

  // Lock body scroll when drawer is open
  useEffect(() => {
    document.body.style.overflow = 'hidden';
    return () => {
      document.body.style.overflow = 'unset';
    };
  }, []);

  // Points collected per weight category.
  const byCategory = comps.reduce<Record<string, number>>((acc, c) => {
    const key = c.weight_category || '—';
    acc[key] = (acc[key] || 0) + c.points_earned;
    return acc;
  }, {});
  const categoryEntries = Object.entries(byCategory).sort((a, b) => b[1] - a[1]);

  const inCategoryPts = athlete.target_category_points ?? 0;
  const neighbourPts = athlete.competition_points - inCategoryPts;

  const formatEventCategory = (c: CompetitionRow): string | null => {
    const parts = [c.age_category, c.weight_category].filter(Boolean);
    return parts.length > 0 ? parts.join(' · ') : null;
  };

  const drawerContent = (
    <>
      {/* Backdrop with fade-in animation */}
      <div
        className="fixed inset-0 bg-black/50 z-[9998] backdrop-blur-sm animate-in fade-in duration-200"
        onClick={onClose}
        aria-hidden="true"
      />

      {/* Panel - Slide-over drawer */}
      <div
        className="fixed inset-y-0 right-0 z-[9999] w-full sm:max-w-md md:max-w-lg lg:max-w-xl bg-white shadow-2xl overflow-y-auto animate-in slide-in-from-right duration-300"
        role="dialog"
        aria-modal="true"
        aria-labelledby="cadet-athlete-title"
      >
        {/* Header - Sticky */}
        <div className="sticky top-0 bg-gradient-to-r from-red-950 via-red-900 to-rose-950 text-white px-6 py-5 flex items-center justify-between z-10 shadow-xl backdrop-blur-xl">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 bg-white/20 backdrop-blur-md rounded-xl flex items-center justify-center">
              <User className="w-5 h-5 text-white" />
            </div>
            <h2 id="cadet-athlete-title" className="text-xl font-bold">
              Athlete Profile
            </h2>
          </div>
          <button
            onClick={onClose}
            className="p-2 hover:bg-white/20 rounded-xl transition-all"
            aria-label="Close athlete profile"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Content */}
        <div className="p-6 md:p-8 space-y-8">
          {loading ? (
            <div className="text-center py-16">
              <div className="inline-block w-12 h-12 border-4 border-red-600 border-t-transparent rounded-full animate-spin mb-4"></div>
              <p className="text-gray-700 text-lg">Loading...</p>
            </div>
          ) : error ? (
            <div className="bg-red-50/70 backdrop-blur-lg border border-red-200 rounded-2xl p-6 shadow-lg">
              <p className="text-red-800 text-lg">{error}</p>
            </div>
          ) : (
            <>
              {/* HERO: Total Points - Glass Panel on Gradient */}
              <div className="relative overflow-hidden rounded-3xl shadow-2xl">
                <div className="absolute inset-0 bg-gradient-to-br from-red-950 via-red-900 to-rose-950"></div>

                <div className="relative bg-white/10 backdrop-blur-xl p-8 md:p-10 text-white border border-white/20">
                  <div className="text-center mb-6">
                    <p className="text-white/80 text-sm font-medium uppercase tracking-wide mb-2">
                      Total Points
                    </p>
                    <p className="text-7xl md:text-8xl font-black mb-2 tracking-tight">
                      {fmt(athlete.total_points)}
                    </p>
                    <div className="inline-flex items-center gap-2 bg-white/20 backdrop-blur-md px-4 py-2 rounded-full border border-white/30">
                      <Hash className="w-4 h-4" />
                      <span className="font-bold">Rank {athlete.rank_position}</span>
                      <span className="text-white/80">in {rankContext}</span>
                    </div>
                  </div>

                  {/* Points Summary */}
                  <div className="grid grid-cols-2 gap-4 mt-6 pt-6 border-t border-white/30">
                    <div className="text-center">
                      <p className="text-white/80 text-sm mb-1">
                        {isAll ? 'Competition' : 'In Category'}
                      </p>
                      <p className="text-3xl font-bold">
                        {fmt(isAll ? athlete.competition_points : inCategoryPts)}
                      </p>
                    </div>
                    <div className="text-center">
                      <p className="text-white/80 text-sm mb-1">
                        {isAll ? 'HUB Bonus' : '+1/-1 Categories'}
                      </p>
                      <p className="text-3xl font-bold">
                        {isAll ? fmt(athlete.hub_bonus_points) : fmt(neighbourPts)}
                      </p>
                    </div>
                  </div>

                  {/* Points Breakdown - Calculation */}
                  <div className="mt-4 pt-4 border-t border-white/20">
                    <p className="text-white/50 text-xs uppercase tracking-wider mb-2 text-center">
                      Calculation
                    </p>
                    <div className="flex flex-wrap items-center justify-center gap-2 text-xs">
                      {isAll ? (
                        <span className="inline-flex items-center gap-1 bg-white/10 px-2 py-1 rounded-full">
                          <span className="text-white/60">Competition</span>
                          <span className="font-semibold text-white">
                            {fmt(athlete.competition_points)}
                          </span>
                        </span>
                      ) : (
                        <>
                          <span className="inline-flex items-center gap-1 bg-white/10 px-2 py-1 rounded-full">
                            <span className="text-white/60">In cat.</span>
                            <span className="font-semibold text-white">{fmt(inCategoryPts)}</span>
                          </span>
                          <span className="text-white/40">+</span>
                          <span className="inline-flex items-center gap-1 bg-white/10 px-2 py-1 rounded-full">
                            <span className="text-white/60">+1/-1 cats</span>
                            <span className="font-semibold text-white">{fmt(neighbourPts)}</span>
                          </span>
                        </>
                      )}
                      {athlete.hub_bonus_points > 0 && (
                        <>
                          <span className="text-white/40">+</span>
                          <span className="inline-flex items-center gap-1 bg-yellow-500/20 px-2 py-1 rounded-full">
                            <span className="text-yellow-200/80">HUB</span>
                            <span className="font-semibold text-yellow-100">
                              {fmt(athlete.hub_bonus_points)}
                            </span>
                          </span>
                        </>
                      )}
                      <span className="text-white/40">=</span>
                      <span className="inline-flex items-center gap-1 bg-white/20 px-2 py-1 rounded-full">
                        <span className="font-bold text-white">{fmt(athlete.total_points)}</span>
                      </span>
                    </div>
                  </div>

                  {/* Medals */}
                  <div className="mt-4 pt-4 border-t border-white/20 flex flex-col items-center gap-2">
                    <p className="text-white/50 text-xs uppercase tracking-wider">Medals this year</p>
                    <MedalsCell
                      gold={athlete.gold_medals ?? 0}
                      silver={athlete.silver_medals ?? 0}
                      bronze={athlete.bronze_medals ?? 0}
                      light
                    />
                  </div>
                </div>
              </div>

              {/* Athlete Identity Card */}
              <div className="bg-white/70 backdrop-blur-lg border border-white/40 rounded-2xl p-6 md:p-8 shadow-xl">
                {/* Photo and Name Section */}
                <div className="flex items-start gap-6 mb-8 pb-6 border-b border-white/40">
                  <div className="flex-shrink-0">
                    {info?.photo_url ? (
                      // eslint-disable-next-line @next/next/no-img-element
                      <img
                        src={info.photo_url}
                        alt={athlete.athlete_name}
                        className="w-24 h-24 md:w-32 md:h-32 rounded-2xl object-cover border-4 border-blue-100 shadow-lg"
                      />
                    ) : (
                      <div className="w-24 h-24 md:w-32 md:h-32 rounded-2xl bg-gradient-to-br from-gray-100 to-gray-200 border-4 border-gray-100 shadow-lg flex items-center justify-center">
                        <User className="w-12 h-12 md:w-16 md:h-16 text-gray-400" />
                      </div>
                    )}
                  </div>

                  <div className="flex-1 min-w-0">
                    <h3 className="text-2xl md:text-3xl font-bold text-gray-900 mb-2">
                      {athlete.athlete_name}
                    </h3>
                    <p className="text-gray-500 text-sm mb-2">{info?.club || 'Not specified'}</p>
                    {info?.hub_level && (
                      <div className="inline-flex items-center gap-2 bg-yellow-100 text-yellow-800 px-3 py-1.5 rounded-lg font-bold text-sm border border-yellow-200 shadow-sm">
                        <Award className="w-4 h-4" />
                        {info.hub_level}
                      </div>
                    )}
                  </div>
                </div>

                <div className="grid md:grid-cols-2 gap-6">
                  <div className="flex items-start gap-3">
                    <div className="w-10 h-10 bg-gray-100 rounded-xl flex items-center justify-center flex-shrink-0">
                      <Calendar className="w-5 h-5 text-gray-600" />
                    </div>
                    <div className="flex-1">
                      <p className="text-sm text-gray-500 font-medium">Date of Birth</p>
                      <p className="text-base font-semibold text-gray-900">
                        {info?.date_of_birth ? formatDate(info.date_of_birth) : 'Not specified'}
                      </p>
                    </div>
                  </div>

                  <div className="flex items-start gap-3">
                    <div className="w-10 h-10 bg-blue-100 rounded-xl flex items-center justify-center flex-shrink-0">
                      <User className="w-5 h-5 text-blue-600" />
                    </div>
                    <div className="flex-1">
                      <p className="text-sm text-gray-500 font-medium">Age Category</p>
                      <p className="text-base font-semibold text-gray-900">
                        {info?.age_category || '-'}
                      </p>
                    </div>
                  </div>

                  <div className="flex items-start gap-3">
                    <div className="w-10 h-10 bg-purple-100 rounded-xl flex items-center justify-center flex-shrink-0">
                      <Weight className="w-5 h-5 text-purple-600" />
                    </div>
                    <div className="flex-1">
                      <p className="text-sm text-gray-500 font-medium">Weight Category</p>
                      <p className="text-base font-semibold text-gray-900">
                        {info?.weight_category || '-'}
                      </p>
                    </div>
                  </div>

                  <div className="flex items-start gap-3">
                    <div className="w-10 h-10 bg-green-100 rounded-xl flex items-center justify-center flex-shrink-0">
                      <User className="w-5 h-5 text-green-600" />
                    </div>
                    <div className="flex-1">
                      <p className="text-sm text-gray-500 font-medium">Gender</p>
                      <p className="text-base font-semibold text-gray-900">
                        {info?.gender === 'M' ? 'Male' : info?.gender === 'F' ? 'Female' : '-'}
                      </p>
                    </div>
                  </div>
                </div>
              </div>

              {/* Points by Category */}
              <div className="bg-white/70 backdrop-blur-lg border border-white/40 rounded-2xl p-6 md:p-8 shadow-xl">
                <h4 className="text-lg font-bold text-gray-900 mb-4 flex items-center gap-2">
                  <Trophy className="w-5 h-5 text-red-600" />
                  Points by Category
                </h4>
                {categoryEntries.length === 0 ? (
                  <p className="text-sm text-gray-500">No points this year.</p>
                ) : (
                  <div className="space-y-2">
                    {categoryEntries.map(([cat, pts]) => (
                      <div
                        key={cat}
                        className="flex items-center justify-between bg-gray-50/70 backdrop-blur-sm rounded-xl px-4 py-3 border border-gray-100"
                      >
                        <span className="text-sm font-semibold text-gray-800">{cat}</span>
                        <span className="text-sm font-bold text-gray-900">{fmt(pts)} pts</span>
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* Tournament Results */}
              <div>
                <div className="flex items-center justify-between mb-6">
                  <h4 className="text-2xl font-bold text-gray-900">Tournament Results</h4>
                  <span className="inline-flex items-center px-3 py-1 rounded-lg bg-white/60 backdrop-blur-sm border border-white/40 text-gray-700 font-semibold text-sm shadow-md">
                    {comps.length} {comps.length > 1 ? 'tournaments' : 'tournament'}
                  </span>
                </div>

                {comps.length === 0 ? (
                  <div className="text-center py-12 bg-white/50 backdrop-blur-lg rounded-2xl border border-white/40 shadow-lg">
                    <Trophy className="w-12 h-12 text-gray-300 mx-auto mb-3" />
                    <p className="text-gray-500 font-medium">No results recorded</p>
                  </div>
                ) : (
                  <div className="space-y-4">
                    {comps.map((c, i) => (
                      <div
                        key={i}
                        className="bg-white/70 backdrop-blur-lg border border-white/40 rounded-2xl p-5 md:p-6 hover:bg-white/80 hover:shadow-xl transition-all duration-200"
                      >
                        {/* Event Header */}
                        <div className="flex items-start justify-between mb-4">
                          <div className="flex-1">
                            <h5 className="font-bold text-gray-900 text-lg mb-2">{c.event_name}</h5>
                            <div className="flex flex-wrap items-center gap-x-3 gap-y-2 text-sm text-gray-500">
                              <span className="flex items-center gap-2">
                                <Calendar className="w-4 h-4" />
                                {formatDate(c.event_date)}
                              </span>
                              {formatEventCategory(c) && (
                                <span className="inline-flex items-center gap-1.5 bg-indigo-50 text-indigo-700 border border-indigo-200/60 px-2.5 py-1 rounded-lg font-semibold text-xs">
                                  <Users className="w-3.5 h-3.5" />
                                  {formatEventCategory(c)}
                                </span>
                              )}
                            </div>
                          </div>
                          {c.coefficient && (
                            <div className="bg-purple-100 text-purple-800 px-3 py-2 rounded-xl font-bold text-sm">
                              Coef {fmt(c.coefficient)}
                            </div>
                          )}
                        </div>

                        {/* Result Stats - Grid */}
                        <div className="grid grid-cols-3 gap-4">
                          <div className="bg-yellow-50/70 backdrop-blur-sm border border-yellow-200/50 rounded-xl p-3 text-center shadow-sm">
                            <Trophy className="w-5 h-5 text-yellow-600 mx-auto mb-1" />
                            <p className="text-xs text-yellow-700 font-medium mb-1">Place</p>
                            <p className="font-black text-yellow-900 text-xl">
                              {c.final_rank}
                              {ordinal(c.final_rank)}
                            </p>
                          </div>

                          <div className="bg-green-50/70 backdrop-blur-sm border border-green-200/50 rounded-xl p-3 text-center shadow-sm">
                            <Target className="w-5 h-5 text-green-600 mx-auto mb-1" />
                            <p className="text-xs text-green-700 font-medium mb-1">Wins</p>
                            <p className="font-black text-green-900 text-xl">{c.matches_won}</p>
                          </div>

                          <div className="bg-blue-50/70 backdrop-blur-sm border border-blue-200/50 rounded-xl p-3 text-center shadow-sm">
                            <Award className="w-5 h-5 text-blue-600 mx-auto mb-1" />
                            <p className="text-xs text-blue-700 font-medium mb-1">Points</p>
                            <p className="font-black text-blue-900 text-xl">{fmt(c.points_earned)}</p>
                          </div>
                        </div>

                        {/* Calculation Explanation */}
                        {c.calculation_explanation && (
                          <div className="mt-4 bg-white/50 backdrop-blur-sm border border-white/40 rounded-xl p-3 shadow-sm">
                            <p className="text-xs text-gray-600 font-medium mb-1">Points Calculation:</p>
                            <p className="text-sm text-gray-700">{c.calculation_explanation}</p>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </>
          )}
        </div>
      </div>
    </>
  );

  return typeof window !== 'undefined' ? createPortal(drawerContent, document.body) : null;
}
