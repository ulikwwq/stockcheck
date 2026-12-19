import { Building2, ChartColumn, History, Package, Users, Wallet } from "lucide-react";
import type { LucideIcon } from "lucide-react";
import type { RoleName } from "../types/auth";

export interface NavItem {
  to: string;
  label: string;
  icon: LucideIcon;
}

export function isOwner(roles: RoleName[]): boolean {
  return roles.includes("ADMINISTRATOR");
}

export function isSuperAdmin(roles: RoleName[]): boolean {
  return roles.includes("SUPER_ADMIN");
}

export function isSeller(roles: RoleName[]): boolean {
  return roles.includes("SELLER");
}

/**
 * The administrator gets five sections.
 * The seller gets only the product list.
 * The super administrator gets the tenant management section.
 */
export function getNavItems(roles: RoleName[]): NavItem[] {
  if (isSuperAdmin(roles)) {
    return [{ to: "/admin/tenants", label: "Бизнесы", icon: Building2 }];
  }

  if (isOwner(roles)) {
    return [
      { to: "/products", label: "Товары", icon: Package },
      { to: "/sellers", label: "Продавцы", icon: Users },
      { to: "/history", label: "История", icon: History },
      { to: "/profit", label: "Прибыль", icon: Wallet },
      { to: "/analytics", label: "Аналитика", icon: ChartColumn },
    ];
  }

  // SELLER
  return [{ to: "/products", label: "Товары", icon: Package }];
}

export function getHomeRoute(roles: RoleName[]): string {
  if (isSuperAdmin(roles)) return "/admin/tenants";
  return "/products";
}

/** Human label for the signed-in role, shown next to the user's name. */
export function getRoleLabel(roles: RoleName[]): string {
  if (isSuperAdmin(roles)) return "Супер-админ";
  if (isOwner(roles)) return "Владелец";
  if (isSeller(roles)) return "Продавец";
  return "";
}
