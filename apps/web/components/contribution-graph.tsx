"use client";

import { AnimatePresence, motion } from "motion/react";
import { useRef, useState } from "react";
import { createPortal } from "react-dom";

interface ContributionGraphProps {
  contributions: Record<string, number>;
  total: number;
  startDate: string;
  endDate: string;
}

const DAY_LABELS = ["", "Mon", "", "Wed", "", "Fri", ""] as const;

const MONTH_LABELS = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "May",
  "Jun",
  "Jul",
  "Aug",
  "Sep",
  "Oct",
  "Nov",
  "Dec",
] as const;

const INTENSITY_CLASSES = [
  "bg-muted",
  "bg-emerald-200 dark:bg-emerald-900",
  "bg-emerald-400 dark:bg-emerald-700",
  "bg-emerald-600 dark:bg-emerald-500",
  "bg-emerald-800 dark:bg-emerald-300",
] as const;

function computeThresholds(
  contributions: Record<string, number>,
): [number, number, number, number] {
  const counts = Object.values(contributions).filter((c) => c > 0);
  if (counts.length === 0) return [1, 2, 3, 4];

  const sorted = counts.toSorted((a, b) => a - b);
  const len = sorted.length;

  return [
    sorted[Math.floor(len * 0.25)] ?? 1,
    sorted[Math.floor(len * 0.5)] ?? 2,
    sorted[Math.floor(len * 0.75)] ?? 3,
    sorted[Math.floor(len * 0.9)] ?? 4,
  ];
}

function getIntensityClass(
  count: number,
  thresholds: [number, number, number, number],
): string {
  if (count === 0) return INTENSITY_CLASSES[0];
  if (count <= thresholds[0]) return INTENSITY_CLASSES[1];
  if (count <= thresholds[1]) return INTENSITY_CLASSES[2];
  if (count <= thresholds[2]) return INTENSITY_CLASSES[3];
  return INTENSITY_CLASSES[4];
}

function formatDate(dateStr: string): string {
  const date = new Date(`${dateStr}T12:00:00Z`);
  return date.toLocaleDateString("en-US", {
    weekday: "short",
    month: "short",
    day: "numeric",
    year: "numeric",
    timeZone: "UTC",
  });
}

interface Week {
  days: { date: string; count: number; dayOfWeek: number }[];
}

function buildWeeks(
  startDate: string,
  endDate: string,
  contributions: Record<string, number>,
): Week[] {
  const weeks: Week[] = [];
  const start = new Date(`${startDate}T12:00:00Z`);
  const end = new Date(`${endDate}T12:00:00Z`);

  const current = new Date(start);
  let currentWeek: Week = { days: [] };

  const startDay = current.getUTCDay();
  for (let i = 0; i < startDay; i++) {
    currentWeek.days.push({ date: "", count: 0, dayOfWeek: i });
  }

  while (current <= end) {
    const dateStr = current.toISOString().split("T")[0] ?? "";
    const dayOfWeek = current.getUTCDay();

    if (dayOfWeek === 0 && currentWeek.days.length > 0) {
      weeks.push(currentWeek);
      currentWeek = { days: [] };
    }

    currentWeek.days.push({
      date: dateStr,
      count: contributions[dateStr] ?? 0,
      dayOfWeek,
    });

    current.setUTCDate(current.getUTCDate() + 1);
  }

  if (currentWeek.days.length > 0) {
    weeks.push(currentWeek);
  }

  return weeks;
}

function getMonthLabels(weeks: Week[]): { label: string; col: number }[] {
  const labels: { label: string; col: number }[] = [];
  let lastMonth = -1;

  for (let i = 0; i < weeks.length; i++) {
    const week = weeks[i];
    if (!week) continue;
    const firstDayWithDate = week.days.find((d) => d.date);
    if (!firstDayWithDate) continue;

    const month = new Date(`${firstDayWithDate.date}T12:00:00Z`).getUTCMonth();
    if (month !== lastMonth) {
      const monthLabel = MONTH_LABELS[month];
      if (monthLabel) {
        labels.push({ label: monthLabel, col: i });
      }
      lastMonth = month;
    }
  }

  return labels;
}

interface TooltipData {
  date: string;
  count: number;
  x: number;
  y: number;
}

const tooltipSpring = {
  type: "spring",
  stiffness: 400,
  damping: 30,
  mass: 0.5,
} as const;

export function ContributionGraph({
  contributions,
  total,
  startDate,
  endDate,
}: ContributionGraphProps) {
  const thresholds = computeThresholds(contributions);
  const weeks = buildWeeks(startDate, endDate, contributions);
  const monthLabels = getMonthLabels(weeks);

  const containerRef = useRef<HTMLDivElement>(null);
  const [tooltip, setTooltip] = useState<TooltipData | null>(null);

  const handleCellEnter = (
    e: React.PointerEvent<HTMLDivElement>,
    date: string,
    count: number,
  ) => {
    const cellRect = e.currentTarget.getBoundingClientRect();
    setTooltip({
      date,
      count,
      x: cellRect.left + cellRect.width / 2,
      y: cellRect.top - 8,
    });
  };

  const handleGridLeave = () => {
    setTooltip(null);
  };

  return (
    <div>
      <p className="mb-3 text-muted-foreground text-sm">
        {total} contribution{total === 1 ? "" : "s"} in the last year
      </p>

      {typeof document !== "undefined" &&
        createPortal(
          <AnimatePresence>
            {tooltip && (
              <motion.div
                key="tooltip"
                className="pointer-events-none fixed z-50 whitespace-nowrap rounded-md border bg-popover px-2 py-1 text-popover-foreground text-xs shadow-md"
                initial={{
                  opacity: 0,
                  scale: 0.95,
                  left: tooltip.x,
                  top: tooltip.y,
                }}
                animate={{
                  opacity: 1,
                  scale: 1,
                  left: tooltip.x,
                  top: tooltip.y,
                }}
                exit={{ opacity: 0, scale: 0.95 }}
                transition={tooltipSpring}
                style={{
                  translateX: "-50%",
                  translateY: "-100%",
                }}
              >
                <span className="font-medium">
                  {tooltip.count > 0
                    ? `${tooltip.count} contribution${tooltip.count === 1 ? "" : "s"}`
                    : "No contributions"}
                </span>
                {" on "}
                {formatDate(tooltip.date)}
              </motion.div>
            )}
          </AnimatePresence>,
          document.body,
        )}

      <div className="overflow-x-auto">
        <div
          ref={containerRef}
          className="inline-flex gap-1"
          onPointerLeave={handleGridLeave}
        >
          {/* Day labels column */}
          <div className="flex flex-col gap-[3px] pt-5 pr-1">
            {DAY_LABELS.map((label, i) => (
              <div
                key={`day-${i}-${label}`}
                className="flex h-[10px] items-center text-muted-foreground text-xs leading-none"
              >
                {label}
              </div>
            ))}
          </div>

          {/* Grid */}
          <div>
            {/* Month labels */}
            <div className="relative mb-1 h-4">
              {monthLabels.map(({ label, col }) => (
                <span
                  key={`${label}-${col}`}
                  className="absolute text-muted-foreground text-xs leading-none"
                  style={{ left: col * 13 }}
                >
                  {label}
                </span>
              ))}
            </div>

            {/* Weeks grid */}
            <div className="flex gap-[3px]">
              {weeks.map((week, wi) => (
                <div
                  key={week.days[0]?.date || `week-${wi}`}
                  className="flex flex-col gap-[3px]"
                >
                  {week.days.map((day) =>
                    day.date ? (
                      <div
                        key={day.date}
                        className={`size-[10px] rounded-[2px] ${getIntensityClass(day.count, thresholds)}`}
                        onPointerEnter={(e) =>
                          handleCellEnter(e, day.date, day.count)
                        }
                      />
                    ) : (
                      <div
                        key={`empty-${wi}-${day.dayOfWeek}`}
                        className="size-[10px]"
                      />
                    ),
                  )}
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>

      {/* Legend */}
      <div className="mt-2 flex items-center justify-end gap-1 text-muted-foreground text-xs">
        <span>Less</span>
        {INTENSITY_CLASSES.map((cls) => (
          <div key={cls} className={`size-[10px] rounded-[2px] ${cls}`} />
        ))}
        <span>More</span>
      </div>
    </div>
  );
}

export function ContributionGraphSkeleton() {
  return (
    <div>
      <div className="mb-3 h-4 w-48 animate-pulse rounded bg-muted" />
      <div className="h-[100px] w-full animate-pulse rounded bg-muted" />
    </div>
  );
}
