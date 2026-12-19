import { StatusBadge } from "./StatusBadge";

interface BadgeProps {
  active: boolean;
  activeLabel?: string;
  inactiveLabel?: string;
}

/** Active / inactive status, kept for existing callers. */
export function Badge({ active, activeLabel = "Активен", inactiveLabel = "Отключен" }: BadgeProps) {
  return <StatusBadge tone={active ? "success" : "neutral"}>{active ? activeLabel : inactiveLabel}</StatusBadge>;
}
