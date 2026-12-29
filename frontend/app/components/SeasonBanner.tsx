'use client';

import { useEffect, useState } from 'react';
import { usePathname } from 'next/navigation';
import { Info, X } from 'lucide-react';
import CarryOverInfoPopup from '@/app/(public)/rankings/CarryOverInfoPopup';
import { CURRENT_SEASON } from '@/lib/season';

// Set to false to stop showing the banner.
const SHOW_SEASON_BANNER = true;
const STORAGE_KEY = 'season-banner-last-shown';

// Shown once per day and per browser, on the first public page of the day.
export default function SeasonBanner() {
  const pathname = usePathname();
  const [visible, setVisible] = useState(false);
  const [showRules, setShowRules] = useState(false);
  const isPublicPage = !pathname?.startsWith('/admin') && !pathname?.startsWith('/auth');

  useEffect(() => {
    if (!SHOW_SEASON_BANNER || !isPublicPage) return;
    const today = new Date().toLocaleDateString('en-CA');
    try {
      if (localStorage.getItem(STORAGE_KEY) === today) return;
      localStorage.setItem(STORAGE_KEY, today);
    } catch {
      // Storage unavailable (private mode): show the banner anyway
    }
    setVisible(true);
  }, [isPublicPage]);

  if (!isPublicPage) return null;

  return (
    <>
      {visible && (
        <div className="bg-yellow-50 border-b border-yellow-200" role="status">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-3 flex items-start gap-3">
            <Info className="w-5 h-5 text-yellow-700 flex-shrink-0 mt-0.5" />
            <p className="flex-1 text-sm text-gray-800">
              <span className="font-semibold">Season {CURRENT_SEASON} has started.</span> Points restart: only a part of
              last year&apos;s points is carried over, 40% in the same age category and 20% after moving up, once
              unlocked.{' '}
              <button
                onClick={() => setShowRules(true)}
                className="font-semibold text-red-900 underline hover:text-red-950"
              >
                See the rules
              </button>
            </p>
            <button
              onClick={() => setVisible(false)}
              className="p-1 text-gray-500 hover:text-gray-800"
              aria-label="Close banner"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>
      )}
      {showRules && <CarryOverInfoPopup onClose={() => setShowRules(false)} />}
    </>
  );
}
