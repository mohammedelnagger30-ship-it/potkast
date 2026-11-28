import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/context/AuthContext';

/** Live unread count shared by the header badge and the notification centre. */
export function useUnreadNotifications(): number {
  const { user } = useAuth();
  const [count, setCount] = useState(0);

  useEffect(() => {
    if (!user) { setCount(0); return; }
    let active = true;

    const refresh = async () => {
      const { count: unread, error } = await supabase
        .from('notifications')
        .select('*', { count: 'exact', head: true })
        .eq('user_id', user.id)
        .eq('read', false);
      if (active && !error) setCount(unread || 0);
    };

    void refresh();
    const channel = supabase
      .channel(`unread:${user.id}`)
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'notifications', filter: `user_id=eq.${user.id}` },
        () => { void refresh(); },
      )
      .subscribe();

    const onDevicePush = () => { void refresh(); };
    window.addEventListener('sada:push-received', onDevicePush);
    window.addEventListener('focus', onDevicePush);

    return () => {
      active = false;
      window.removeEventListener('sada:push-received', onDevicePush);
      window.removeEventListener('focus', onDevicePush);
      void supabase.removeChannel(channel);
    };
  }, [user]);

  return count;
}
