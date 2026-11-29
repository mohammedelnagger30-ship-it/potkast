import { createClient } from '@supabase/supabase-js';

// Publishable client config is safe in the bundle (RLS is the real boundary).
// The fallback keeps CI/local builds bootable when Vite env vars are absent.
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
