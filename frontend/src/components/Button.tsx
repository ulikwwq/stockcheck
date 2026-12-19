import { forwardRef } from "react";
import type { ButtonHTMLAttributes } from "react";
import type { LucideIcon } from "lucide-react";

type Variant = "primary" | "secondary" | "danger" | "danger-soft" | "danger-ghost" | "ghost";
type Size = "md" | "sm";

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant;
  size?: Size;
  isLoading?: boolean;
  icon?: LucideIcon;
}

const variantClasses: Record<Variant, string> = {
  primary:
    "bg-accent text-accent-ink shadow-1 hover:bg-accent-hover active:bg-accent-hover disabled:bg-rule-strong disabled:text-surface disabled:shadow-none",
  secondary:
    "border border-rule-strong bg-surface text-ink shadow-1 hover:bg-surface-2 active:bg-canvas disabled:text-muted disabled:shadow-none",
  danger:
    "bg-danger text-accent-ink shadow-1 hover:bg-danger-hover active:bg-danger-hover disabled:bg-danger-line disabled:shadow-none",
  "danger-soft":
    "border border-danger-line bg-danger-soft text-danger hover:border-danger active:bg-danger-soft disabled:opacity-60",
  "danger-ghost": "bg-transparent text-danger hover:bg-danger-soft active:bg-danger-soft disabled:opacity-60",
  ghost: "bg-transparent text-ink-2 hover:bg-surface-2 hover:text-ink active:bg-canvas disabled:text-muted",
};

// md keeps a 44px thumb target on phones and tightens to 40px on desktop;
// sm is the compact toolbar size (36px), still padded to a usable hit area.
const sizeClasses: Record<Size, string> = {
  md: "min-h-11 gap-2 px-4 text-sm lg:min-h-10",
  sm: "min-h-9 gap-1.5 px-3 text-sm",
};

export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  {
    variant = "primary",
    size = "md",
    isLoading = false,
    icon: Icon,
    disabled,
    className = "",
    children,
    type = "button",
    ...rest
  },
  ref,
) {
  return (
    <button
      ref={ref}
      type={type}
      className={`inline-flex select-none items-center justify-center whitespace-nowrap rounded-control font-semibold transition-colors duration-micro disabled:cursor-not-allowed ${sizeClasses[size]} ${variantClasses[variant]} ${className}`}
      disabled={disabled || isLoading}
      aria-busy={isLoading || undefined}
      {...rest}
    >
      {isLoading ? (
        <span
          aria-hidden="true"
          className="h-4 w-4 shrink-0 animate-spin rounded-full border-2 border-current border-t-transparent"
        />
      ) : (
        Icon && <Icon aria-hidden="true" className="h-4 w-4 shrink-0" strokeWidth={2} />
      )}
      {children}
    </button>
  );
});
