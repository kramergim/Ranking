import { AGE_GROUPS } from '@/lib/season';

// Colours of the Cadets / Juniors / Seniors columns in the KSD Event Calendar
const COLORS: Record<string, string> = {
  C: 'bg-[#FCE4D6] text-[#9C4A14] border-[#EDB592]',
  J: 'bg-[#DDEBF7] text-[#1F4E79] border-[#9DC3E6]',
  S: 'bg-[#E4DFEC] text-[#5B3F8C] border-[#B8A6D4]',
};

// One coloured square per age group: C (Cadets), J (Juniors), S (Seniors).
export default function AgeGroupSquares({ groups, legend = false }: { groups?: string | null; legend?: boolean }) {
  const shown = AGE_GROUPS.filter((g) => legend || groups?.includes(g.code));
  if (shown.length === 0) return null;

  return (
    <div className={`inline-flex items-center ${legend ? 'flex-wrap gap-x-4 gap-y-2' : 'gap-1.5'}`}>
      {shown.map((g) => (
        <span key={g.code} className="inline-flex items-center gap-1.5">
          <span
            title={g.label}
            aria-label={legend ? undefined : g.label}
            aria-hidden={legend}
            className={`inline-flex items-center justify-center w-6 h-6 md:w-7 md:h-7 rounded-md border text-xs md:text-sm font-bold ${COLORS[g.code]}`}
          >
            {g.code}
          </span>
          {legend && <span className="text-xs md:text-sm text-gray-600">{g.label}</span>}
        </span>
      ))}
    </div>
  );
}
