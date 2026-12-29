import { CARRY_OVER_UNLOCK_POINTS, PendingCarryOver } from '@/lib/season';

const format = (n: number) => (Math.round(n * 10) / 10).toString();

// Carry-over an athlete can still unlock in the first year of an age category.
export default function PendingCarryOverCard({ pending }: { pending: PendingCarryOver }) {
  const { amount, earned, remaining } = pending;
  const unlocked = remaining === 0;

  return (
    <div className="bg-yellow-50 border border-yellow-200 rounded-2xl p-5 text-left">
      <div className="flex items-baseline justify-between gap-3 mb-1">
        <p className="font-bold text-gray-900">{unlocked ? 'Carry-over unlocked' : 'Carry-over to unlock'}</p>
        <p className="text-xl font-black text-yellow-800 whitespace-nowrap">+{format(amount)} pts</p>
      </div>
      <p className="text-sm text-gray-700">
        {unlocked ? (
          <>These points from last year will be added in the next ranking.</>
        ) : (
          <>
            <span className="font-semibold">
              {format(remaining)} more {remaining === 1 ? 'point' : 'points'} needed
            </span>{' '}
            in tournaments of coefficient 2 or higher.
          </>
        )}
      </p>
      <div className="mt-3 flex items-center gap-3">
        <div className="flex-1 h-2 bg-yellow-200/70 rounded-full overflow-hidden">
          <div
            className="h-full bg-yellow-500 rounded-full"
            style={{ width: `${Math.min(100, (earned / CARRY_OVER_UNLOCK_POINTS) * 100)}%` }}
          />
        </div>
        <span className="text-xs font-semibold text-gray-600">
          {format(Math.min(earned, CARRY_OVER_UNLOCK_POINTS))} / {CARRY_OVER_UNLOCK_POINTS}
        </span>
      </div>
    </div>
  );
}
