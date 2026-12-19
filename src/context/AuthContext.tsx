import { createContext, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import type { Session, User } from '@supabase/supabase-js';
import { supabase } from '@/lib/supabase';

export interface Profile {
  id: string;
  name: string;
  avatar: string | null;
  interests: string[];
  daily_goal_minutes: number;
  reminder_time: string;
  onboarded: boolean;
  xp: number;
  created_at: string;
  updated_at: string;
}

interface AuthContextValue {
  session: Session | null;
  user: User | null;
  profile: Profile | null;
  loading: boolean;
  signUp: (email: string, password: string, name: string, returnTo?: string) => Promise<{ error: string | null; needsConfirmation: boolean }>;
  signIn: (email: string, password: string) => Promise<{ error: string | null }>;
  signInWithGoogle: () => Promise<{ error: string | null }>;
  resetPassword: (email: string) => Promise<{ error: string | null }>;
  updatePassword: (password: string) => Promise<{ error: string | null }>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
  updateProfile: (patch: Partial<Profile>) => Promise<{ error: string | null }>;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);

const SESSION_BACKUP_KEY = 'sada:auth-session';
const MANUAL_SIGNOUT_KEY = 'sada:manual-signout';
const PROFILE_CACHE_KEY = 'sada:profile-cache';
const LEGACY_SESSION_BACKUP_KEY = 'nammy:auth-session';
const LEGACY_MANUAL_SIGNOUT_KEY = 'nammy:manual-signout';
const LEGACY_PROFILE_CACHE_KEY = 'nammy:profile-cache';
const MANUAL_SIGNOUT_WINDOW_MS = 15000;

/**
 * Light migration: prefer the new key; if it is absent, adopt the old value
 * once and write it under the new name. The legacy key stays untouched as a
 * fallback. Clearing data must remove BOTH keys, otherwise a signed-out user
 * would be restored from the old copy on the next boot.
 */
function readStored(key: string, legacyKey: string): string | null {
  try {
    const current = localStorage.getItem(key);
    if (current !== null) return current;
    const legacy = localStorage.getItem(legacyKey);
    if (legacy === null) return null;
    localStorage.setItem(key, legacy);
    return legacy;
  } catch {
    // Storage may be blocked; the in-memory session still works.
    return null;
  }
}

function removeStored(key: string, legacyKey: string) {
  try {
    localStorage.removeItem(key);
    localStorage.removeItem(legacyKey);
  } catch {
    // Storage may be blocked; the in-memory session still works.
  }
}

function saveSessionBackup(session: Session | null) {
  try {
    if (session) localStorage.setItem(SESSION_BACKUP_KEY, JSON.stringify(session));
    else removeStored(SESSION_BACKUP_KEY, LEGACY_SESSION_BACKUP_KEY);
  } catch {
    // Storage may be blocked; the in-memory session still works.
  }
}

function readSessionBackup(): Session | null {
  try {
    const raw = readStored(SESSION_BACKUP_KEY, LEGACY_SESSION_BACKUP_KEY);
    return raw ? (JSON.parse(raw) as Session) : null;
  } catch {
    return null;
  }
}

function readProfileCache(): Profile | null {
  try {
    const raw = readStored(PROFILE_CACHE_KEY, LEGACY_PROFILE_CACHE_KEY);
    return raw ? (JSON.parse(raw) as Profile) : null;
  } catch {
    return null;
  }
}

function saveProfileCache(profile: Profile | null) {
  try {
    if (profile) localStorage.setItem(PROFILE_CACHE_KEY, JSON.stringify(profile));
    else removeStored(PROFILE_CACHE_KEY, LEGACY_PROFILE_CACHE_KEY);
  } catch {
    // Storage may be blocked — the in-memory profile still works.
  }
}

function wasManualSignOut() {
  try {
    const at = Number(readStored(MANUAL_SIGNOUT_KEY, LEGACY_MANUAL_SIGNOUT_KEY) || 0);
    return Date.now() - at < MANUAL_SIGNOUT_WINDOW_MS;
  } catch {
    return false;
  }
}

function withTimeout<T>(promise: Promise<T>, ms: number, fallback: T): Promise<T> {
  return new Promise((resolve, reject) => {
    const timer = window.setTimeout(() => resolve(fallback), ms);
    promise.then(
      (value) => { window.clearTimeout(timer); resolve(value); },
      (error) => { window.clearTimeout(timer); reject(error); },
    );
  });
}

type AuthErrorLike = { status?: number; message?: string } | null;

/** Supabase auth calls have no fetch timeout; a dead network must not freeze boot. */
async function validateUser(user: User): Promise<AuthErrorLike> {
  try {
    const result = await withTimeout(
      supabase.auth.getUser(),
      3500,
      { data: { user }, error: null } as Awaited<ReturnType<typeof supabase.auth.getUser>>,
    );
    return result.error;
  } catch {
    return null;
  }
}

// A cached token can outlive its account (for example when an account is
// deleted). Only definite auth rejections clear it — a network failure must
// keep the offline session usable.
function isInvalidAuthError(error: AuthErrorLike): boolean {
  if (!error) return false;
  if (error.status === 401 || error.status === 403) return true;
  return /user not found|invalid jwt|jwt|session not found|invalid refresh token|refresh token/i.test(
    error.message || ''
  );
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [profile, setProfile] = useState<Profile | null>(readProfileCache);
  const [loading, setLoading] = useState(true);
  const manualSignOutRef = useRef(false);
  const sessionRef = useRef<Session | null>(null);
  const profileFetchRef = useRef<{ id: string; at: number } | null>(null);

  const publishSession = (nextSession: Session | null) => {
    sessionRef.current = nextSession;
    setSession(nextSession);
  };

  const invalidateSession = async () => {
    try {
      await supabase.auth.signOut();
    } catch {
      // Offline sign-out is best-effort; local state is cleared below.
    }
    saveSessionBackup(null);
    saveProfileCache(null);
    publishSession(null);
    setProfile(null);
  };

  const restoreSession = async (backup: Session) => {
    const { data: setData, error } = await supabase.auth.setSession({
      access_token: backup.access_token,
      refresh_token: backup.refresh_token,
    });
    if (error) throw error;

    let active = setData.session ?? backup;
    const userError = await validateUser(active.user);
    if (isInvalidAuthError(userError)) throw userError;

    if (!active.expires_at || active.expires_at * 1000 < Date.now() + 60000) {
      const { data: refreshed, error: refreshError } = await supabase.auth.refreshSession();
      if (refreshError || !refreshed.session) throw refreshError || new Error('refresh failed');
      active = refreshed.session;
    }
    saveSessionBackup(active);
    publishSession(active);
    await fetchProfile(active.user.id);
    return active;
  };

  // Supabase fires INITIAL_SESSION right after getSession(). Both paths used
  // to fetch the same profile; a short guard removes the duplicate request.
  const fetchProfile = async (userId: string, force = false) => {
    const now = Date.now();
    if (!force && profileFetchRef.current?.id === userId && now - profileFetchRef.current.at < 4000) {
      return profile;
    }
    profileFetchRef.current = { id: userId, at: now };
    const { data, error } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', userId)
      .maybeSingle();

    if (error) {
      console.error('Error fetching profile:', error);
      return null;
    }
    const next = data as Profile | null;
    setProfile(next);
    if (next) saveProfileCache(next);
    return next;
  };

  // Hard boot watchdog: no hanging auth/network call may keep the app on the
  // loading screen forever. Sign-in/sign-out manage their own loading state.
  useEffect(() => {
    const timer = window.setTimeout(() => setLoading(false), 5000);
    return () => window.clearTimeout(timer);
  }, []);

  useEffect(() => {
    supabase.auth.getSession().then(async ({ data }) => {
      let activeSession = data.session;
      if (activeSession) {
        if (!activeSession.expires_at || activeSession.expires_at * 1000 < Date.now() + 60000) {
          const { data: refreshed, error: refreshError } = await supabase.auth.refreshSession();
          if (refreshError) {
            if (isInvalidAuthError(refreshError)) {
              await invalidateSession();
              setLoading(false);
              return;
            }
          } else if (refreshed.session) {
            activeSession = refreshed.session;
          }
        }

        const userError = await validateUser(activeSession.user);
        if (isInvalidAuthError(userError)) {
          await invalidateSession();
          setLoading(false);
          return;
        }

        const cached = readProfileCache();
        const hasUsableCache = cached?.id === activeSession.user.id;
        saveSessionBackup(activeSession);
        publishSession(activeSession);

        // A cached profile lets the first screen paint immediately. The fresh
        // profile still syncs in the background so nothing stays stale.
        if (hasUsableCache) {
          setLoading(false);
          void fetchProfile(activeSession.user.id);
        } else {
          await withTimeout(fetchProfile(activeSession.user.id), 3500, null);
          setLoading(false);
        }
        return;
      }

      const backup = readSessionBackup();
      if (backup && !wasManualSignOut()) {
        setLoading(true);
        try {
          await withTimeout(restoreSession(backup), 6000, undefined);
        } catch (error) {
          if (isInvalidAuthError(error as AuthErrorLike)) {
            await invalidateSession();
          } else {
            // Keep the backup for a later retry. Never surface a network outage
            // as a definite account sign-out or erase a valid session.
            saveSessionBackup(backup);
          }
        }
      } else {
        saveProfileCache(null);
      }
      setLoading(false);
    }).catch(() => {
      // A storage/auth failure must never leave the app spinning forever.
      saveProfileCache(null);
      setLoading(false);
    });

    const { data: authListener } = supabase.auth.onAuthStateChange((event, newSession) => {
      // Supabase clears its own storage on a hard SIGNED_OUT. That can happen
      // when a token refresh is rejected even though the user did not log out.
      // Keep a separate backup and restore it unless this was an explicit sign-out.
      if (event === 'SIGNED_OUT' && !manualSignOutRef.current && !wasManualSignOut()) {
        const backup = readSessionBackup();
        if (!backup) {
          publishSession(null);
          setProfile(null);
          saveProfileCache(null);
          setLoading(false);
          return;
        }
        void (async () => {
          setLoading(true);
          try {
            await withTimeout(restoreSession(backup), 6000, undefined);
          } catch (error) {
            if (isInvalidAuthError(error as AuthErrorLike)) {
              await invalidateSession();
            } else {
              saveSessionBackup(backup);
            }
          } finally {
            setLoading(false);
          }
        })();
        return;
      }

      if (newSession) saveSessionBackup(newSession);
      publishSession(newSession);
      if (newSession?.user) {
        void fetchProfile(newSession.user.id);
      } else {
        setProfile(null);
      }
    });

    const refreshOnResume = () => {
      if (document.visibilityState !== 'visible' || !sessionRef.current) return;
      const current = sessionRef.current;
      if (current.expires_at && current.expires_at * 1000 >= Date.now() + 60000) return;

      void supabase.auth.refreshSession().then(({ data, error }) => {
        if (error) {
          if (isInvalidAuthError(error)) void invalidateSession();
          return;
        }
        if (data.session) {
          saveSessionBackup(data.session);
          publishSession(data.session);
        }
      });
    };
    document.addEventListener('visibilitychange', refreshOnResume);
    window.addEventListener('focus', refreshOnResume);

    return () => {
      document.removeEventListener('visibilitychange', refreshOnResume);
      window.removeEventListener('focus', refreshOnResume);
      authListener.subscription.unsubscribe();
    };
  // This provider owns one auth listener for its mounted lifetime.
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const signUp = async (email: string, password: string, name: string, returnTo?: string) => {
    const options: { data: { name: string }; emailRedirectTo?: string } = {
      data: { name },
    };
    if (returnTo) {
      const destination = new URL(returnTo, window.location.origin);
      if (destination.origin === window.location.origin && destination.pathname === '/challenges') {
        const redirectUrl = new URL('/auth', window.location.origin);
        redirectUrl.searchParams.set('returnTo', `${destination.pathname}${destination.search}`);
        options.emailRedirectTo = redirectUrl.toString();
      }
    }
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options,
    });
    if (error) return { error: error.message, needsConfirmation: false };

    const needsConfirmation = !data.session;
    if (data.session) {
      // Supabase may fire the auth event after the caller has already navigated.
      // Publish the new session ourselves so ProtectedRoute never bounces back
      // to /auth on the first successful sign-up.
      saveSessionBackup(data.session);
      setLoading(true);
      if (data.user) await withTimeout(fetchProfile(data.user.id), 3500, null);
      publishSession(data.session);
      setLoading(false);
    }
    return { error: null, needsConfirmation };
  };

  const signIn = async (email: string, password: string) => {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) return { error: error.message };
    if (!data.session) return { error: 'تعذّر إنشاء جلسة تسجيل الدخول. حاول مرة أخرى.' };

    saveSessionBackup(data.session);
    setLoading(true);
    if (data.user) await withTimeout(fetchProfile(data.user.id), 3500, null);
    publishSession(data.session);
    setLoading(false);
    return { error: null };
  };

  const signInWithGoogle = async () => {
    const redirectTo = `${window.location.origin}/auth`;
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: { redirectTo },
    });
    return { error: error?.message || null };
  };

  const resetPassword = async (email: string) => {
    const redirectTo = `${window.location.origin}/auth?mode=reset`;
    const { error } = await supabase.auth.resetPasswordForEmail(email, { redirectTo });
    return { error: error?.message || null };
  };

  const updatePassword = async (password: string) => {
    const { error } = await supabase.auth.updateUser({ password });
    return { error: error?.message || null };
  };


  const signOut = async () => {
    manualSignOutRef.current = true;
    try {
      localStorage.setItem(MANUAL_SIGNOUT_KEY, String(Date.now()));
    } catch {
      // Ignore storage failures — the ref below still covers this tab.
    }
    try {
      const { error } = await supabase.auth.signOut();
      if (error) console.error('Remote sign-out failed; clearing the local session', error);
    } catch (error) {
      console.error('Remote sign-out failed; clearing the local session', error);
    } finally {
      saveSessionBackup(null);
      saveProfileCache(null);
      setProfile(null);
      publishSession(null);
      window.setTimeout(() => { manualSignOutRef.current = false; }, 1000);
    }
  };

  const refreshProfile = async () => {
    if (session?.user) {
      await fetchProfile(session.user.id, true);
    }
  };

  const updateProfile = async (patch: Partial<Profile>) => {
    const id = session?.user?.id;
    if (!id) return { error: 'لازم تسجّل دخول أولاً' };

    const { data, error } = await supabase
      .from('profiles')
      .update({ ...patch, updated_at: new Date().toISOString() })
      .eq('id', id)
      .select('*')
      .maybeSingle();

    if (error) return { error: error.message };
    if (data) setProfile(data as Profile);
    else await fetchProfile(id);
    return { error: null };
  };

  return (
    <AuthContext.Provider
      value={{
        session,
        user: session?.user ?? null,
        profile,
        loading,
        signUp,
        signIn,
        signInWithGoogle,
        resetPassword,
        updatePassword,
        signOut,
        refreshProfile,
        updateProfile,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
