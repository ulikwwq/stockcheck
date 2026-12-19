import type { ReactNode } from "react";
import type { LucideIcon } from "lucide-react";
import { CircleAlert, Inbox, RotateCw } from "lucide-react";
import { Button } from "./Button";

type LoadingVariant = "list" | "table" | "cards" | "block";

interface LoadingStateProps {
  /** Announced to screen readers; also shown for the "block" variant. */
  label?: string;
  variant?: LoadingVariant;
  rows?: number;
}

/** Skeleton in the shape of what is loading. */
export function LoadingState({ label = "Загрузка…", variant = "list", rows = 4 }: LoadingStateProps) {
  const items = Array.from({ length: rows });

  return (
    <div role="status" aria-live="polite" aria-busy="true" className="w-full">
      <span className="sr-only">{label}</span>

      {variant === "list" && (
        <div aria-hidden="true" className="flex flex-col gap-2">
          {items.map((_, index) => (
            <div
              key={index}
              className="flex items-center gap-3 rounded-card border border-rule bg-surface p-4"
            >
              <div className="skeleton h-11 w-11 shrink-0" />
              <div className="flex flex-1 flex-col gap-2">
                <div className="skeleton h-3.5 w-1/2" />
                <div className="skeleton h-3 w-1/4" />
              </div>
              <div className="skeleton h-3.5 w-16" />
            </div>
          ))}
        </div>
      )}

      {variant === "table" && (
        <div aria-hidden="true" className="overflow-hidden rounded-card border border-rule bg-surface">
          <div className="border-b border-rule bg-surface-2 px-4 py-3">
            <div className="skeleton h-3 w-1/3" />
          </div>
          {items.map((_, index) => (
            <div key={index} className="flex items-center gap-4 border-b border-rule px-4 py-3.5 last:border-0">
              <div className="skeleton h-3.5 w-1/3" />
              <div className="skeleton ml-auto h-3.5 w-20" />
              <div className="skeleton h-3.5 w-20" />
            </div>
          ))}
        </div>
      )}

      {variant === "cards" && (
        <div aria-hidden="true" className="grid grid-cols-2 gap-3 lg:grid-cols-3">
          {items.map((_, index) => (
            <div key={index} className="flex flex-col gap-3 rounded-card border border-rule bg-surface p-4">
              <div className="skeleton h-3 w-1/2" />
              <div className="skeleton h-6 w-3/4" />
            </div>
          ))}
        </div>
      )}

      {variant === "block" && (
        <div aria-hidden="true" className="flex flex-col items-center gap-3 py-16">
          <div className="skeleton h-2 w-32" />
          <p className="text-sm text-muted">{label}</p>
        </div>
      )}
    </div>
  );
}

interface EmptyStateProps {
  title: string;
  description?: string;
  action?: ReactNode;
  icon?: LucideIcon;
}

export function EmptyState({ title, description, action, icon: Icon = Inbox }: EmptyStateProps) {
  return (
    <div className="flex flex-col items-center justify-center gap-3 rounded-card border border-dashed border-rule-strong bg-surface px-6 py-12 text-center">
      <Icon aria-hidden="true" className="h-8 w-8 text-muted" strokeWidth={1.6} />
      <div className="flex flex-col gap-1">
        <p className="text-base font-semibold text-ink">{title}</p>
        {description && <p className="mx-auto max-w-sm text-sm text-muted">{description}</p>}
      </div>
      {action && <div className="mt-1">{action}</div>}
    </div>
  );
}

interface ErrorStateProps {
  message: string;
  onRetry?: () => void;
}

export function ErrorState({ message, onRetry }: ErrorStateProps) {
  return (
    <div
      role="alert"
      className="flex flex-col items-center justify-center gap-3 rounded-card border border-danger-line bg-danger-soft px-6 py-10 text-center"
    >
      <CircleAlert aria-hidden="true" className="h-7 w-7 text-danger" strokeWidth={1.8} />
      <div className="flex flex-col gap-1">
        <p className="text-base font-semibold text-danger">Не удалось загрузить данные</p>
        <p className="mx-auto max-w-md text-sm text-ink-2">{message}</p>
      </div>
      {onRetry && (
        <Button variant="secondary" size="sm" icon={RotateCw} onClick={onRetry}>
          Повторить
        </Button>
      )}
    </div>
  );
}
