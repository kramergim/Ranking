import { redirect } from 'next/navigation';

// The Cadet selection points ranking now lives inside the Qualifications page
// (/selections). This route is kept only so previously shared links keep working.
export default function CadetSelectionRedirect() {
  redirect('/selections#cadets');
}
