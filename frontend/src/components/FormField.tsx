import type { ReactNode } from "react";

interface FormFieldProps {
  label: string;
  htmlFor: string;
  required?: boolean;
  error?: string;
  /** Short help under the control. */
  hint?: ReactNode;
  children: ReactNode;
}

export function FormField({ label, htmlFor, required, error, hint, children }: FormFieldProps) {
  return (
    <div className="flex min-w-0 flex-col gap-1.5">
      <label htmlFor={htmlFor} className="text-sm font-medium text-ink-2">
        {label}
        {required && (
          <span className="ml-0.5 text-danger" aria-hidden="true">
            *
          </span>
        )}
      </label>
      {children}
      {hint && !error && <p className="text-xs text-muted">{hint}</p>}
      {error && (
        <p className="text-xs font-medium text-danger" role="alert">
          {error}
        </p>
      )}
    </div>
  );
}

// Shared look for every input, select and textarea. 44px on phones (thumb
// target, and 16px text keeps iOS from zooming), 40px on desktop.
export const inputClass =
  "block w-full min-h-11 rounded-control border border-rule-strong bg-surface px-3.5 py-2.5 text-base text-ink shadow-1 transition-colors duration-micro placeholder:text-muted hover:border-muted focus:border-accent focus:outline-none focus-visible:outline-2 focus-visible:outline-offset-0 focus-visible:outline-focus disabled:cursor-not-allowed disabled:bg-surface-2 disabled:text-muted lg:min-h-10 lg:py-2 lg:text-sm";
