import { formatPercent } from '@/lib/formatNumber';

interface RadarDataItem {
  category: string;
  value: number;
}

export function CategoryRadarChart({ data }: { data: RadarDataItem[] }) {
  const center = 150;
  const radius = 105;
  const count = Math.max(data.length, 3);
  const pointFor = (index: number, value: number) => {
    const angle = -Math.PI / 2 + (index * Math.PI * 2) / count;
    const distance = radius * (Math.max(0, Math.min(100, value)) / 100);
    return {
      x: center + Math.cos(angle) * distance,
      y: center + Math.sin(angle) * distance,
    };
  };
  const axisPointFor = (index: number) =>
    pointFor(index, 100);
  const polygon = data.map((item, index) => {
    const point = pointFor(index, item.value);
    return `${point.x},${point.y}`;
  }).join(' ');

  return (
    <svg
      viewBox="0 0 300 300"
      role="img"
      aria-label="خريطة التقدم في مجالات التطور"
      className="mx-auto h-[300px] w-full max-w-[420px]"
    >
      {[25, 50, 75, 100].map((level) => (
        <polygon
          key={level}
          points={Array.from({ length: count }, (_, index) => {
            const point = pointFor(index, level);
            return `${point.x},${point.y}`;
          }).join(' ')}
          fill="none"
          stroke="currentColor"
          className="text-neutral-200 dark:text-neutral-700"
        />
      ))}
      {Array.from({ length: count }, (_, index) => {
        const point = axisPointFor(index);
        return (
          <line
            key={index}
            x1={center}
            y1={center}
            x2={point.x}
            y2={point.y}
            stroke="currentColor"
            className="text-neutral-200 dark:text-neutral-700"
          />
        );
      })}
      {polygon && (
        <polygon
          points={polygon}
          fill="rgb(var(--primary-500) / 0.28)"
          stroke="rgb(var(--primary-600) / 1)"
          strokeWidth="2"
        />
      )}
      {data.map((item, index) => {
        const labelRadius = radius + 24;
        const angle = -Math.PI / 2 + (index * Math.PI * 2) / count;
        const x = center + Math.cos(angle) * labelRadius;
        const y = center + Math.sin(angle) * labelRadius;
        return (
          <text
            key={item.category}
            x={x}
            y={y}
            textAnchor="middle"
            dominantBaseline="middle"
            className="fill-neutral-600 text-[11px] font-bold dark:fill-neutral-300"
          >
            {item.category} · {formatPercent(item.value)}
          </text>
        );
      })}
    </svg>
  );
}

interface WeeklyDataItem {
  day: string;
  missions: number;
  xp: number;
  listening: number;
}

export function WeeklyBarChart({ data }: { data: WeeklyDataItem[] }) {
  const maxValue = Math.max(1, ...data.map((item) => item.missions));
  const chartHeight = 150;
  const chartWidth = 560;
  const step = data.length > 0 ? chartWidth / data.length : chartWidth;
  const barWidth = Math.min(32, step * 0.52);

  return (
    <div className="overflow-x-auto">
      <svg
        viewBox={`0 0 ${chartWidth} ${chartHeight + 42}`}
        role="img"
        aria-label="نشاط المهام خلال آخر سبعة أيام"
        className="h-[220px] min-w-[420px] w-full"
      >
        {[0, 0.25, 0.5, 0.75, 1].map((ratio) => (
          <line
            key={ratio}
            x1="0"
            x2={chartWidth}
            y1={chartHeight - chartHeight * ratio}
            y2={chartHeight - chartHeight * ratio}
            stroke="currentColor"
            strokeDasharray="3 3"
            className="text-neutral-200 dark:text-neutral-700"
          />
        ))}
        {data.map((item, index) => {
          const height = (item.missions / maxValue) * chartHeight;
          const x = index * step + (step - barWidth) / 2;
          return (
            <g key={item.day}>
              <rect
                x={x}
                y={chartHeight - height}
                width={barWidth}
                height={height}
                rx="6"
                fill="rgb(var(--primary-600) / 1)"
              >
                <title>{item.day}: {item.missions} مهمة</title>
              </rect>
              <text
                x={x + barWidth / 2}
                y={chartHeight + 24}
                textAnchor="middle"
                className="fill-neutral-500 text-[11px] font-bold dark:fill-neutral-400"
              >
                {item.day}
              </text>
            </g>
          );
        })}
      </svg>
    </div>
  );
}

interface HeatmapDay {
  date: string;
  count: number;
  level: number;
}

export function CalendarHeatmap({ days }: { days: HeatmapDay[] }) {
  const weeks: HeatmapDay[][] = [];
  for (let i = 0; i < days.length; i += 7) {
    weeks.push(days.slice(i, i + 7));
  }

  const levelColors = [
    'bg-neutral-100 dark:bg-neutral-800/50',
    'bg-primary-200 dark:bg-primary-900/40',
    'bg-primary-400 dark:bg-primary-700/60',
    'bg-primary-600 dark:bg-primary-600',
    'bg-primary-700 dark:bg-primary-500',
  ];

  const monthLabels: { label: string; weekIndex: number }[] = [];
  weeks.forEach((week, wi) => {
    if (week.length > 0) {
      const date = new Date(week[0].date);
      const monthName = date.toLocaleDateString('ar-EG', { month: 'short' });
      const prevMonth = wi > 0 ? new Date(weeks[wi - 1][0]?.date).toLocaleDateString('ar-EG', { month: 'short' }) : '';
      if (monthName !== prevMonth) {
        monthLabels.push({ label: monthName, weekIndex: wi });
      }
    }
  });

  return (
    <div className="overflow-x-auto">
      <div className="min-w-[500px]">
        <div className="flex gap-1 mb-1">
          {weeks.map((_, wi) => {
            const label = monthLabels.find((m) => m.weekIndex === wi);
            return (
              <div key={wi} className="w-5 text-[9px] text-neutral-500 dark:text-neutral-400 text-center">
                {label?.label || ''}
              </div>
            );
          })}
        </div>
        <div className="flex gap-1">
          {weeks.map((week, wi) => (
            <div key={wi} className="flex flex-col gap-1">
              {week.map((day, di) => (
                <div
                  key={di}
                  className={`w-5 h-5 rounded-sm transition-all hover:scale-110 cursor-default ${levelColors[day.level]}`}
                  title={`${day.date}: ${day.count} نشاط`}
                />
              ))}
            </div>
          ))}
        </div>
        <div className="flex items-center gap-1.5 mt-3 text-xs text-neutral-500 dark:text-neutral-400">
          <span>أقل</span>
          {levelColors.map((c, i) => (
            <div key={i} className={`w-3 h-3 rounded-sm ${c}`} />
          ))}
          <span>أكثر</span>
        </div>
      </div>
    </div>
  );
}

interface SimpleBarItem {
  label: string;
  count: number;
}

export function SimpleBarChart({ data, height = 208 }: { data: SimpleBarItem[]; height?: number }) {
  const maxValue = Math.max(1, ...data.map((item) => item.count));
  const chartHeight = height - 44;
  const chartWidth = 560;
  const step = data.length > 0 ? chartWidth / data.length : chartWidth;
  const barWidth = Math.min(32, step * 0.55);

  return (
    <div className="overflow-x-auto" dir="ltr">
      <svg viewBox={`0 0 ${chartWidth} ${height}`} role="img" aria-label="توزيع القيم" className="h-[208px] min-w-[420px] w-full">
        {[0, 0.25, 0.5, 0.75, 1].map((ratio) => (
          <line
            key={ratio}
            x1="0"
            x2={chartWidth}
            y1={chartHeight - chartHeight * ratio}
            y2={chartHeight - chartHeight * ratio}
            stroke="currentColor"
            strokeDasharray="3 3"
            className="text-neutral-200 dark:text-neutral-700"
          />
        ))}
        {data.map((item, index) => {
          const barHeight = (item.count / maxValue) * chartHeight;
          const x = index * step + (step - barWidth) / 2;
          return (
            <g key={item.label}>
              <rect x={x} y={chartHeight - barHeight} width={barWidth} height={barHeight} rx="5" fill="rgb(var(--primary-600) / 1)">
                <title>{item.label}: {item.count}</title>
              </rect>
              <text x={x + barWidth / 2} y={height - 18} textAnchor="middle" className="fill-neutral-500 text-[11px] font-bold dark:fill-neutral-400">
                {item.label}
              </text>
            </g>
          );
        })}
      </svg>
    </div>
  );
}

interface SimpleLineItem {
  label: string;
  value: number;
}

export function SimpleLineChart({ data, max = 100, height = 220 }: { data: SimpleLineItem[]; max?: number; height?: number }) {
  const chartWidth = 560;
  const chartHeight = height - 40;
  const step = data.length > 1 ? chartWidth / (data.length - 1) : chartWidth;
  const points = data.map((item, index) => ({
    x: data.length > 1 ? index * step : chartWidth / 2,
    y: chartHeight - (Math.max(0, Math.min(max, item.value)) / max) * chartHeight,
  }));
  const line = points.map((point) => `${point.x},${point.y}`).join(' ');

  return (
    <div className="overflow-x-auto" dir="ltr">
      <svg viewBox={`0 0 ${chartWidth} ${height}`} role="img" aria-label="خط تطور القيم" className="h-[220px] min-w-[420px] w-full">
        {[0, 25, 50, 75, 100].map((ratio) => (
          <line
            key={ratio}
            x1="0"
            x2={chartWidth}
            y1={chartHeight - chartHeight * (ratio / 100)}
            y2={chartHeight - chartHeight * (ratio / 100)}
            stroke="currentColor"
            strokeDasharray="3 3"
            className="text-neutral-200 dark:text-neutral-700"
          />
        ))}
        {points.length > 1 && <polyline points={line} fill="none" stroke="rgb(var(--primary-600) / 1)" strokeWidth="3" strokeLinejoin="round" strokeLinecap="round" />}
        {points.map((point, index) => (
          <g key={data[index].label}>
            <circle cx={point.x} cy={point.y} r="4" fill="rgb(var(--primary-600) / 1)" />
            <text x={point.x} y={height - 12} textAnchor="middle" className="fill-neutral-400 text-[10px]">
              {data[index].label}
            </text>
          </g>
        ))}
      </svg>
    </div>
  );
}
