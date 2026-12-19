import type { ReactNode } from "react";

interface StatCardProps {
  label: string;
  value: ReactNode;
  /** Comparison or context line under the value. */
  hint?: ReactNode;
  /** Footnote, e.g. what the figure leaves out. */
  note?: ReactNode;
  tone?: "default" | "success" | "danger";
}

const valueTone = {
  default: "text-ink",
  success: "text-success",
  danger: "text-danger",
} as const;

/** A figure and its label, in tabular numerals. */
export function StatCard({ label, value, hint, note, tone = "default" }: StatCardProps) {
  return (
    <div className="flex min-w-0 flex-col gap-1 rounded-card border border-rule bg-surface p-4 shadow-1">
      <p className="text-sm text-muted">{label}</p>
      <p className={`num truncate text-xl font-semibold ${valueTone[tone]}`}>{value}</p>
      {hint && <p className="text-xs text-muted">{hint}</p>}
      {note && <p className="mt-1 text-xs text-muted">{note}</p>}
    </div>
  );
}
