'use client';

import { useState } from 'react';
import { ChevronDown, Info, Calendar, TrendingUp, Award, Shield, AlertTriangle, ListChecks } from 'lucide-react';
import {
  CADET_BIRTH_YEARS,
  CURRENT_SEASON,
  JUNIOR_BIRTH_YEARS,
  MAX_COUNTED_RESULTS,
  PARTICIPATION_LIMITS,
  SENIOR_MAX_BIRTH_YEAR,
} from '@/lib/season';
import PointsAllocationTable from './PointsAllocationTable';

interface CriteriaSection {
  id: string;
  title: string;
  icon: React.ReactNode;
  content: React.ReactNode;
}

export default function SelectionCriteria() {
  const [openSection, setOpenSection] = useState<string | null>(null);

  const toggleSection = (id: string) => {
    setOpenSection(openSection === id ? null : id);
  };

  const sections: CriteriaSection[] = [
    {
      id: 'eligibility',
      title: 'Eligibility Requirements',
      icon: <Shield className="w-5 h-5" />,
      content: (
        <div className="space-y-4">
          <div>
            <h4 className="font-semibold text-gray-900 mb-3">Age Categories</h4>
            <div className="space-y-2">
              <div className="flex items-start gap-3 bg-blue-50/50 rounded-lg p-3">
                <Calendar className="w-4 h-4 text-blue-600 mt-0.5 flex-shrink-0" />
                <div>
                  <p className="font-medium text-gray-900">Cadets</p>
                  <p className="text-sm text-gray-600">Born between 1 January {CADET_BIRTH_YEARS.from} and 31 December {CADET_BIRTH_YEARS.to}</p>
                </div>
              </div>
              <div className="flex items-start gap-3 bg-blue-50/50 rounded-lg p-3">
                <Calendar className="w-4 h-4 text-blue-600 mt-0.5 flex-shrink-0" />
                <div>
                  <p className="font-medium text-gray-900">Juniors</p>
                  <p className="text-sm text-gray-600">Born between 1 January {JUNIOR_BIRTH_YEARS.from} and 31 December {JUNIOR_BIRTH_YEARS.to}</p>
                </div>
              </div>
              <div className="flex items-start gap-3 bg-blue-50/50 rounded-lg p-3">
                <Calendar className="w-4 h-4 text-blue-600 mt-0.5 flex-shrink-0" />
                <div>
                  <p className="font-medium text-gray-900">Seniors</p>
                  <p className="text-sm text-gray-600">Born before 1 January {SENIOR_MAX_BIRTH_YEAR + 1}</p>
                </div>
              </div>
            </div>
          </div>

          <div>
            <h4 className="font-semibold text-gray-900 mb-3">Additional Requirements</h4>
            <ul className="space-y-2">
              <li className="flex items-start gap-2">
                <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                <span className="text-sm text-gray-700">Swiss nationality required</span>
              </li>
              <li className="flex items-start gap-2">
                <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                <span className="text-sm text-gray-700">Valid Kukkiwon Poom/Dan certificate required</span>
              </li>
              <li className="flex items-start gap-2">
                <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                <span className="text-sm text-gray-700">Compliance with international minimum performance</span>
              </li>
            </ul>
          </div>
        </div>
      ),
    },
    {
      id: 'points',
      title: 'Points System',
      icon: <TrendingUp className="w-5 h-5" />,
      content: (
        <div className="space-y-4">
          <div className="bg-blue-50/50 rounded-lg p-4">
            <h4 className="font-semibold text-gray-900 mb-2">How Points Work</h4>
            <p className="text-sm text-gray-700 leading-relaxed mb-3">
              Points are awarded based on performance in international competitions. Tournament coefficients
              (1-6 based on importance) are used to weight results accordingly.
            </p>
            <div className="space-y-2">
              <p className="text-sm font-semibold text-gray-900">Point Attribution Rules:</p>
              <ul className="space-y-1.5 ml-2">
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700">Placement points awarded based on final ranking in the competition</span>
                </li>
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700">Additional points awarded for each match won</span>
                </li>
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700"><span className="font-semibold">Minimum 2 wins required</span> for medals to count toward points</span>
                </li>
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700">Byes are counted as wins only for seeded athletes who win their subsequent match</span>
                </li>
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700"><span className="font-semibold">Age categories:</span> G tournaments count for all age categories, and Cadet competitions also count for Juniors. In the calendar, a white square shows a category that is not listed but whose results count too. Major championships count only for the listed category</span>
                </li>
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-blue-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700"><span className="font-semibold">Equal points:</span> the best result at the highest coefficient decides. If still equal, athletes share the same rank</span>
                </li>
              </ul>
            </div>
          </div>

          {/* Points Allocation Table */}
          <PointsAllocationTable />
        </div>
      ),
    },
    {
      id: 'limits',
      title: `Competition Limits ${CURRENT_SEASON}`,
      icon: <ListChecks className="w-5 h-5" />,
      content: (
        <div className="space-y-4">
          <div className="bg-blue-50/50 rounded-lg p-4">
            <h4 className="font-semibold text-gray-900 mb-2">1. Results that count in the ranking</h4>
            <p className="text-sm text-gray-700 leading-relaxed">
              From {CURRENT_SEASON}, only the <span className="font-semibold">best results of the season</span> count.
              The results with the most points are selected automatically. The others stay visible on the athlete
              profile and are marked &quot;Not counted&quot;.
            </p>
          </div>

          <div className="overflow-x-auto">
            <table className="min-w-full bg-white rounded-lg overflow-hidden shadow-sm text-sm">
              <thead className="bg-gray-50 border-b border-gray-200 text-xs text-gray-700 uppercase tracking-wider">
                <tr>
                  <th className="px-3 py-3 text-left font-semibold">Category</th>
                  <th className="px-3 py-3 text-center font-semibold">Best results counted</th>
                  <th className="px-3 py-3 text-center font-semibold">Max. competitions per season</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100 text-gray-700">
                <tr>
                  <td className="px-3 py-3 font-medium text-gray-900">
                    Cadets
                    <span className="block text-xs font-normal text-gray-500">of which max. {PARTICIPATION_LIMITS.Cadet.TPC} TPC and {PARTICIPATION_LIMITS.Cadet.EG} E/G</span>
                  </td>
                  <td className="px-3 py-3 text-center font-semibold">{MAX_COUNTED_RESULTS.cadet}</td>
                  <td className="px-3 py-3 text-center font-semibold">{PARTICIPATION_LIMITS.Cadet.total}</td>
                </tr>
                <tr>
                  <td className="px-3 py-3 font-medium text-gray-900">
                    Juniors
                    <span className="block text-xs font-normal text-gray-500">of which max. {PARTICIPATION_LIMITS.Junior.EG} E/G</span>
                  </td>
                  <td className="px-3 py-3 text-center font-semibold">{MAX_COUNTED_RESULTS.junior}</td>
                  <td className="px-3 py-3 text-center font-semibold">{PARTICIPATION_LIMITS.Junior.total}</td>
                </tr>
                <tr>
                  <td className="px-3 py-3 font-medium text-gray-900">
                    Seniors
                    <span className="block text-xs font-normal text-gray-500">all levels</span>
                  </td>
                  <td className="px-3 py-3 text-center font-semibold">{MAX_COUNTED_RESULTS.senior}</td>
                  <td className="px-3 py-3 text-center font-semibold">{PARTICIPATION_LIMITS.Senior.total}</td>
                </tr>
              </tbody>
            </table>
          </div>

          <div className="bg-blue-50/50 rounded-lg p-4">
            <h4 className="font-semibold text-gray-900 mb-2">2. Maximum number of competitions</h4>
            <p className="text-sm text-gray-700 leading-relaxed">
              The maximum protects the long-term development and health of the athletes. Clubs plan the season within
              these limits. Going over the maximum does not remove points.
            </p>
          </div>

          <div className="bg-gray-50 rounded-lg p-4 border border-gray-200/50">
            <p className="text-sm text-gray-700 leading-relaxed">
              <span className="font-semibold">Example:</span> a Cadet with points in 10 competitions keeps the{' '}
              {MAX_COUNTED_RESULTS.cadet} best results. The two lowest are not added to the total.
            </p>
          </div>
        </div>
      ),
    },
    {
      id: 'carryover',
      title: 'Carry-Over Rules',
      icon: <TrendingUp className="w-5 h-5" />,
      content: (
        <div className="space-y-4">
          <div className="bg-green-50/50 rounded-lg p-4">
            <h4 className="font-semibold text-gray-900 mb-2">Standard Carry-Over</h4>
            <p className="text-sm text-gray-700">
              <span className="font-semibold">40% of points</span> from the previous year are carried over to the new season.
              Only points won in tournaments are considered, without the HUB bonus and without the carry-over of the year before.
            </p>
          </div>

          <div className="bg-yellow-50/50 rounded-lg p-4 border border-yellow-200/50">
            <h4 className="font-semibold text-gray-900 mb-2">New Age Category Rules</h4>
            <div>
              <p className="text-sm text-gray-700 mb-2">
                For athletes entering a new age category:
              </p>
              <ul className="space-y-2">
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-yellow-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700">Only <span className="font-semibold">20% of previous points</span> are carried over</span>
                </li>
                <li className="flex items-start gap-2">
                  <div className="w-1.5 h-1.5 bg-yellow-600 rounded-full mt-2 flex-shrink-0"></div>
                  <span className="text-sm text-gray-700">Carry-over applies only after earning at least <span className="font-semibold">5 points in total</span> in tournaments of Coefficient 2 or higher in the new year</span>
                </li>
              </ul>
            </div>
          </div>
        </div>
      ),
    },
    {
      id: 'exceptional',
      title: 'Exceptional Circumstances (Force Majeure)',
      icon: <AlertTriangle className="w-5 h-5" />,
      content: (
        <div className="space-y-4">
          <div className="bg-orange-50/50 rounded-lg p-4 border border-orange-200/50">
            <p className="text-sm text-gray-700 leading-relaxed mb-3">
              Swiss Taekwondo may qualify an athlete outside the standard points-based process in exceptional circumstances.
            </p>
            <div className="space-y-2">
              <div className="flex items-start gap-2">
                <Info className="w-4 h-4 text-orange-600 mt-0.5 flex-shrink-0" />
                <p className="text-sm text-gray-700">
                  <span className="font-semibold">Example:</span> Injury during the qualification period that prevented competition participation
                </p>
              </div>
              <div className="flex items-start gap-2">
                <Info className="w-4 h-4 text-orange-600 mt-0.5 flex-shrink-0" />
                <p className="text-sm text-gray-700">
                  All decisions are taken fairly and in the best interest of the sport and athlete development
                </p>
              </div>
            </div>
          </div>
        </div>
      ),
    },
    {
      id: 'obligations',
      title: 'Obligations & Code of Conduct',
      icon: <Award className="w-5 h-5" />,
      content: (
        <div className="space-y-4">
          <div>
            <h4 className="font-semibold text-gray-900 mb-3">Athlete Responsibilities</h4>
            <div className="space-y-3">
              <div className="bg-purple-50/50 rounded-lg p-3 border border-purple-200/50">
                <p className="text-sm font-semibold text-gray-900 mb-1">Mandatory Training Camps</p>
                <p className="text-sm text-gray-700">
                  Selected athletes must participate in official preparatory training camps organized by Swiss Taekwondo
                </p>
              </div>
              <div className="bg-purple-50/50 rounded-lg p-3 border border-purple-200/50">
                <p className="text-sm font-semibold text-gray-900 mb-1">Code of Ethics</p>
                <p className="text-sm text-gray-700">
                  All athletes must commit to the Swiss Taekwondo Code of Ethics. Any violation may result in disqualification from qualification
                </p>
              </div>
            </div>
          </div>

          <div className="bg-gray-50/50 rounded-lg p-4 border border-gray-200/50">
            <h4 className="font-semibold text-gray-900 mb-2">Federation Rights</h4>
            <p className="text-sm text-gray-700 leading-relaxed">
              Swiss Taekwondo reserves the right to adjust qualification criteria or competition calendars
              due to exceptional circumstances or regulatory changes. All adjustments will be communicated
              transparently to athletes and coaches.
            </p>
          </div>
        </div>
      ),
    },
  ];

  return (
    <div className="mb-12">
      <div className="bg-white/70 backdrop-blur-lg rounded-2xl shadow-lg border border-white/40 overflow-hidden">
        {/* Header */}
        <div className="bg-gradient-to-r from-red-950 via-red-900 to-rose-950 p-6">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 bg-white/20 backdrop-blur-md rounded-xl flex items-center justify-center">
              <Info className="w-5 h-5 text-white" />
            </div>
            <div>
              <h2 className="text-2xl font-bold text-white">
                Qualification Criteria & Eligibility
              </h2>
              <p className="text-white/90 text-sm mt-1">
                Official guidelines for athlete qualification to major events
              </p>
            </div>
          </div>
        </div>

        {/* Accordion Sections */}
        <div className="divide-y divide-gray-200">
          {sections.map((section) => (
            <div key={section.id}>
              <button
                onClick={() => toggleSection(section.id)}
                className="w-full px-6 py-4 flex items-center justify-between hover:bg-blue-50/30 transition-colors text-left"
              >
                <div className="flex items-center gap-3">
                  <div className="w-8 h-8 bg-blue-100 rounded-lg flex items-center justify-center text-blue-600">
                    {section.icon}
                  </div>
                  <span className="font-semibold text-gray-900">{section.title}</span>
                </div>
                <ChevronDown
                  className={`w-5 h-5 text-gray-500 transition-transform ${
                    openSection === section.id ? 'rotate-180' : ''
                  }`}
                />
              </button>
              {openSection === section.id && (
                <div className="px-6 pb-6 pt-2 bg-gray-50/30">
                  {section.content}
                </div>
              )}
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
