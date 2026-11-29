import { createClient } from '@supabase/supabase-js';

// The publishable key and project URL are safe to ship in the client bundle
// (Supabase RLS is the real security boundary). Keeping them as fallbacks means
// a CI build without Vite env vars can still boot instead of throwing
// "supabaseUrl is required" at module load and freezing the splash screen.
const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
  || 'https://qmbblyzathrfvyqtisur.supabase.co';
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY
  || 'sb_publishable_kjKBayc9CPDKiZmkG_jSSw_63vi_chU';

export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
});
