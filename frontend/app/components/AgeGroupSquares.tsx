import { AGE_GROUPS } from '@/lib/season';

// Colours of the Cadets / Juniors / Seniors columns in the KSD Event Calendar
const COLORS: Record<string, string> = {
  C: 'bg-[#FCE4D6] text-[#9C4A14] border-[#EDB592]',
  J: 'bg-[#DDEBF7] text-[#1F4E79] border-[#9DC3E6]',
  S: 'bg-[#E4DFEC] text-[#5B3F8C] border-[#B8A6D4]',
};
// Not listed for this age group, but its results count in the ranking
const LIGHT_COLORS: Record<string, string> = {
  C: 'bg-white text-[#9C4A14] border-dashed border-[#EDB592]',
  J: 'bg-white text-[#1F4E79] border-dashed border-[#9DC3E6]',
  S: 'bg-white text-[#5B3F8C] border-dashed border-[#B8A6D4]',
};
const SQUARE =
  'inline-flex items-center justify-center w-6 h-6 md:w-7 md:h-7 rounded-md border text-xs md:text-sm font-bold';

interface AgeGroupSquaresProps {
  groups?: string | null;
  alsoCounts?: string;
}

// One coloured square per age group: C (Cadets), J (Juniors), S (Seniors).
export default function AgeGroupSquares({ groups, alsoCounts = '' }: AgeGroupSquaresProps) {
  const shown = AGE_GROUPS.filter((g) => groups?.includes(g.code) || alsoCounts.includes(g.code));
  if (shown.length === 0) return null;

  return (
    <div className="inline-flex items-center gap-1.5">
      {shown.map((g) => {
        const listed = groups?.includes(g.code);
        const label = listed ? g.label : `${g.label}: results count too`;
        return (
          <span
            key={g.code}
            role="img"
            title={label}
            aria-label={label}
            className={`${SQUARE} ${(listed ? COLORS : LIGHT_COLORS)[g.code]}`}
          >
            {g.code}
          </span>
        );
      })}
    </div>
  );
}

export function AgeGroupLegend() {
  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2 text-xs md:text-sm text-gray-600">
      {AGE_GROUPS.map((g) => (
        <span key={g.code} className="inline-flex items-center gap-1.5">
          <span aria-hidden className={`${SQUARE} ${COLORS[g.code]}`}>
            {g.code}
          </span>
          {g.label}
        </span>
      ))}
      <span className="inline-flex items-center gap-1.5">
        <span aria-hidden className={`${SQUARE} bg-white border-dashed border-gray-400`} />
        Not listed, but results count too
      </span>
    </div>
  );
}
