import { useState, useRef, useEffect, useCallback } from 'react';
import { Card, CardHeader, Badge } from '@/components/ui';
import { Gift, Sparkles, Zap, Lightbulb, Target, Shield } from 'lucide-react';
import { supabase } from '@/lib/supabase';
import { localDateKey } from '@/lib/appDate';
import { useAuth } from '@/context/AuthContext';
import type { WheelSpin } from '@/types/features';
import { formatCount } from '@/lib/formatNumber';

// Weight = visual slice size = real probability. The 200-XP prize stays rare
// but visible: 6 / 110 ≈ 5.5%, not a microscopic sliver.
const segments = [
  { type: 'xp', amount: 50, label: '+50 نقطة', color: '#0F766E', light: '#2DD4BF', icon: Zap, weight: 20 },
  { type: 'tip', amount: 0, label: 'نصيحة خاصة', color: '#B45309', light: '#FBBF24', icon: Lightbulb, weight: 18 },
  { type: 'xp', amount: 100, label: '+100 نقطة', color: '#047857', light: '#34D399', icon: Zap, weight: 14 },
  { type: 'mission', amount: 0, label: 'مهمة مفاجئة', color: '#A16207', light: '#FCD34D', icon: Target, weight: 16 },
  { type: 'xp', amount: 25, label: '+25 نقطة', color: '#0D9488', light: '#5EEAD4', icon: Zap, weight: 20 },
  { type: 'shield', amount: 0, label: 'درع السلسلة', color: '#115E59', light: '#14B8A6', icon: Shield, weight: 8 },
  { type: 'xp', amount: 75, label: '+75 نقطة', color: '#065F46', light: '#10B981', icon: Zap, weight: 8 },
  { type: 'xp', amount: 200, label: '+200 نقطة', color: '#92400E', light: '#FDE68A', icon: Sparkles, weight: 6 },
] as const;

const totalWeight = segments.reduce((sum, segment) => sum + segment.weight, 0);

const segmentBounds = segments.map((_, index) => {
  const before = segments.slice(0, index).reduce((sum, segment) => sum + segment.weight, 0);
  const start = (before / totalWeight) * 360;
  const end = ((before + segments[index].weight) / totalWeight) * 360;
  return { start, end, mid: (start + end) / 2 };
});

function pickWeightedSegment(): number {
  let roll = Math.random() * totalWeight;
  for (let index = 0; index < segments.length; index += 1) {
    roll -= segments[index].weight;
    if (roll < 0) return index;
  }
  return segments.length - 1;
}

export function DailyWheel() {
  const { user } = useAuth();
  const [todaySpin, setTodaySpin] = useState<WheelSpin | null>(null);
  const [spinning, setSpinning] = useState(false);
  const [rotation, setRotation] = useState(0);
  const [loading, setLoading] = useState(true);
  const wheelRef = useRef<HTMLDivElement>(null);
  const userId = user?.id;

  const loadTodaySpin = useCallback(async () => {
    if (!userId) return;
    const today = localDateKey();
    const { data } = await supabase
      .from('wheel_spins')
      .select('*')
      .eq('user_id', userId)
      .eq('spin_date', today)
      .maybeSingle();
    setTodaySpin(data as WheelSpin | null);
    setLoading(false);
  }, [userId]);

  useEffect(() => {
    void loadTodaySpin();
  }, [loadTodaySpin]);

  const spin = async () => {
    if (!user || spinning || todaySpin) return;
    setSpinning(true);

    const targetIndex = pickWeightedSegment();
    const targetAngle = 360 * 5 + (360 - segmentBounds[targetIndex].mid);
    setRotation(targetAngle);

    setTimeout(async () => {
      try {
        const segment = segments[targetIndex];
        // The server owns the spin row, the surprise mission/tip, and the XP
        // award. The browser only chooses which slice the animation lands on.
        const { data, error } = await supabase.rpc('spin_daily_wheel', {
          p_reward_type: segment.type,
          p_reward_amount: segment.amount,
        });
        if (error) throw error;
        const result = data as { success?: boolean; spin?: WheelSpin } | null;
        if (!result?.success || !result.spin) {
          await loadTodaySpin();
          throw new Error('تم استخدام عجلة اليوم بالفعل.');
        }
        setTodaySpin(result.spin);
      } catch (err) {
        console.error('Daily wheel spin failed', err);
        await loadTodaySpin();
      } finally {
        setSpinning(false);
      }
    }, 4000);
  };

  return (
    <Card className="mb-6">
      <CardHeader
        title="عجلة الجوائز اليومية"
        subtitle={todaySpin ? 'لقد أدرت العجلة اليوم — عُد غداً!' : 'أدر العجلة واربح جائزة عشوائية'}
        action={<Badge variant="accent"><Gift size={14} className="ml-1" />يومي</Badge>}
      />

      <div className="flex flex-col items-center">
        <div className="relative w-60 h-60 sm:w-64 sm:h-64 mb-4">
          {/* Pointer */}
          <div className="absolute -top-1 left-1/2 -translate-x-1/2 z-20 w-0 h-0 border-l-[11px] border-r-[11px] border-t-[18px] border-l-transparent border-r-transparent border-t-primary-600 drop-shadow-md" />

          {/* Wheel */}
          <div
            ref={wheelRef}
            className="w-full h-full rounded-full overflow-hidden border-[6px] border-white dark:border-neutral-800 ring-4 ring-primary-500/10 shadow-xl transition-transform"
            style={{
              transform: `rotate(${rotation}deg)`,
              transitionDuration: spinning ? '4s' : '0s',
              transitionTimingFunction: 'cubic-bezier(0.17, 0.67, 0.12, 0.99)',
            }}
          >
            <svg viewBox="0 0 200 200" className="w-full h-full">
              <defs>
                {segments.map((seg, i) => (
                  <linearGradient key={i} id={`wheel-seg-${i}`} x1="0" y1="0" x2="1" y2="1">
                    <stop offset="0%" stopColor={seg.light} />
                    <stop offset="100%" stopColor={seg.color} />
                  </linearGradient>
                ))}
                <linearGradient id="wheel-rim" x1="0" y1="0" x2="1" y2="1">
                  <stop offset="0%" stopColor="#CBD5E1" />
                  <stop offset="50%" stopColor="#FFFFFF" />
                  <stop offset="100%" stopColor="#94A3B8" />
                </linearGradient>
                <radialGradient id="wheel-gloss" cx="35%" cy="25%" r="75%">
                  <stop offset="0%" stopColor="#FFFFFF" stopOpacity="0.38" />
                  <stop offset="70%" stopColor="#FFFFFF" stopOpacity="0" />
                </radialGradient>
                <linearGradient id="wheel-hub" x1="0" y1="0" x2="1" y2="1">
                  <stop offset="0%" stopColor="#0F766E" />
                  <stop offset="100%" stopColor="#D4A017" />
                </linearGradient>
              </defs>

              {segments.map((_, i) => {
                const bound = segmentBounds[i];
                const startAngle = bound.start - 90;
                const endAngle = bound.end - 90;
                const startRad = (startAngle * Math.PI) / 180;
                const endRad = (endAngle * Math.PI) / 180;
                const x1 = 100 + 90 * Math.cos(startRad);
                const y1 = 100 + 90 * Math.sin(startRad);
                const x2 = 100 + 90 * Math.cos(endRad);
                const y2 = 100 + 90 * Math.sin(endRad);
                const largeArc = bound.end - bound.start > 180 ? 1 : 0;
                return (
                  <path
                    key={i}
                    d={`M100,100 L${x1},${y1} A90,90 0 ${largeArc},1 ${x2},${y2} Z`}
                    fill={`url(#wheel-seg-${i})`}
                    stroke="rgba(255,255,255,0.8)"
                    strokeWidth="1.4"
                  />
                );
              })}

              {/* Gloss + rims */}
              <circle cx="100" cy="100" r="90" fill="url(#wheel-gloss)" pointerEvents="none" />
              <circle cx="100" cy="100" r="78" fill="none" stroke="rgba(255,255,255,0.22)" strokeWidth="1" />
              <circle cx="100" cy="100" r="94" fill="none" stroke="url(#wheel-rim)" strokeWidth="4" />

              {/* Segment ticks */}
              {segments.map((_, i) => {
                const rad = ((segmentBounds[i].start - 90) * Math.PI) / 180;
                return (
                  <circle
                    key={i}
                    cx={100 + 98 * Math.cos(rad)}
                    cy={100 + 98 * Math.sin(rad)}
                    r="2"
                    fill="#FFFFFF"
                    opacity="0.9"
                  />
                );
              })}

              {/* Labels live on the wheel slices instead of as a separate text legend. */}
              {segments.map((segment, i) => {
                const midRad = (segmentBounds[i].mid - 90) * Math.PI / 180;
                const labelX = 100 + 55 * Math.cos(midRad);
                const labelY = 100 + 55 * Math.sin(midRad);
                const shortLabel = segment.label
                  .replace('نقطة', '')
                  .replace('نصيحة خاصة', 'نصيحة')
                  .replace('مهمة مفاجئة', 'مهمة')
                  .replace('درع السلسلة', 'درع');
                return (
                  <text
                    key={`label-${segment.label}`}
                    x={labelX}
                    y={labelY}
                    textAnchor="middle"
                    dominantBaseline="middle"
                    fill="#FFFFFF"
                    stroke="rgba(0,0,0,0.12)"
                    strokeWidth="0.35"
                    paintOrder="stroke"
                    fontSize={segment.amount >= 100 ? '7.5' : '7'}
                    fontWeight="900"
                  >
                    {shortLabel}
                  </text>
                );
              })}

              {/* Hub */}
              <circle cx="100" cy="100" r="19" fill="#FFFFFF" opacity="0.96" />
              <circle cx="100" cy="100" r="14" fill="url(#wheel-hub)" />
              <text x="100" y="101" textAnchor="middle" dominantBaseline="middle" fill="#FFFFFF" fontSize="13" fontWeight="bold">★</text>
            </svg>
          </div>
        </div>

        <p className="mb-3 text-center text-sm text-neutral-600 dark:text-neutral-300">
          حجم كل قطعة يعادل احتمالها — جائزة <bdi>{formatCount(200)}</bdi> نقطة نادرة
        </p>

        {todaySpin ? (
          <div className="text-center animate-fade-in-up">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-accent-100 dark:bg-accent-900/30 text-accent-700 dark:text-accent-300 font-bold text-sm mb-2">
              <Sparkles size={16} />
              {todaySpin.reward_type === 'xp' && `+${todaySpin.reward_amount} نقطة خبرة!`}
              {todaySpin.reward_type === 'tip' && 'نصيحة خاصة لك'}
              {todaySpin.reward_type === 'mission' && 'مهمة مفاجئة أُضيفت!'}
              {todaySpin.reward_type === 'streak_shield' && 'درع السلسلة — تحمي سلسلتك ليوم!'}
            </div>
            {todaySpin.reward_detail && (
              <p className="text-sm text-neutral-600 dark:text-neutral-400 max-w-xs">
                {todaySpin.reward_detail}
              </p>
            )}
          </div>
        ) : (
          <button
            onClick={spin}
            disabled={spinning || loading}
            className="inline-flex items-center gap-2 px-6 py-3 rounded-xl bg-primary-600 hover:bg-primary-700 text-white font-bold text-sm transition-all active:scale-95 disabled:bg-primary-800 disabled:text-white disabled:cursor-not-allowed disabled:shadow-none"
          >
            <Gift size={18} />
            {spinning ? 'جارية الدوران...' : 'أدر العجلة'}
          </button>
        )}
      </div>
    </Card>
  );
}
