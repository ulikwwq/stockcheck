import type { ReactNode } from "react";
import { Package } from "lucide-react";

interface ListCardProps {
  title: ReactNode;
  /** Secondary line(s) under the title. */
  meta?: ReactNode;
  /** Thumbnail or icon on the left. */
  media?: ReactNode;
  /** Value, badge or action on the right. */
  aside?: ReactNode;
  /** Extra content under the row (rendered inside the same card). */
  children?: ReactNode;
  onClick?: () => void;
  /** Accessible name when the title alone is not enough. */
  ariaLabel?: string;
  className?: string;
}

/**
 * One row of a list on phones: products, sellers, businesses, top products.
 * Renders as a button when it has an onClick, otherwise as a plain block.
 */
export function ListCard({ title, meta, media, aside, children, onClick, ariaLabel, className = "" }: ListCardProps) {
  const body = (
    <>
      <div className="flex w-full items-center gap-3">
        {media && <div className="shrink-0">{media}</div>}
        <div className="min-w-0 flex-1">
          <div className="line-clamp-2 break-words text-base font-semibold text-ink">{title}</div>
          {meta && <div className="mt-0.5 text-sm text-muted">{meta}</div>}
        </div>
        {aside && <div className="flex shrink-0 flex-col items-end gap-1 text-right">{aside}</div>}
      </div>
      {children && <div className="mt-3 w-full">{children}</div>}
    </>
  );

  const base = `flex w-full flex-col rounded-card border border-rule bg-surface p-4 text-left shadow-1 ${className}`;

  if (onClick) {
    return (
      <button
        type="button"
        onClick={onClick}
        aria-label={ariaLabel}
        className={`${base} transition-colors duration-micro hover:border-rule-strong active:bg-surface-2`}
      >
        {body}
      </button>
    );
  }

  return <div className={base}>{body}</div>;
}

/** Square thumbnail used by product rows; falls back to a quiet placeholder. */
export function Thumb({ src, size = "md" }: { src: string | null | undefined; size?: "sm" | "md" | "lg" }) {
  const dimension = size === "sm" ? "h-9 w-9" : size === "lg" ? "h-14 w-14" : "h-11 w-11";
  if (src) {
    return (
      <img
        src={src}
        alt=""
        loading="lazy"
        className={`${dimension} shrink-0 rounded-inner border border-rule object-cover`}
      />
    );
  }
  return (
    <div
      aria-hidden="true"
      className={`${dimension} flex shrink-0 items-center justify-center rounded-inner border border-rule bg-surface-2 text-muted`}
    >
      <Package className={size === "sm" ? "h-4 w-4" : "h-5 w-5"} strokeWidth={1.6} />
    </div>
  );
}
