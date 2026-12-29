// Live points ranking shown on the Qualifications page while a selection for a
// major event is running. null = hidden. The points stay in the database.
//
// To open one, replace null, for example:
//   {
//     eventName: 'European Championships',
//     year: 2027,                      // season whose points count
//     cutoff: '2027-10-01',            // last day taken into account
//     lastCompetition: 'Albanian Open (1 October)',
//     threshold: 45,                   // points needed to be eligible
//   }
// Works for Cadets today. Juniors and Seniors need their own criteria first.
export interface CadetSelection {
  eventName: string;
  year: number;
  cutoff: string;
  lastCompetition: string;
  threshold: number;
}

export const ACTIVE_CADET_SELECTION: CadetSelection | null = null;
