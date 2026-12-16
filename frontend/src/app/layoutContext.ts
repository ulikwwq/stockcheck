import { createContext, useContext } from "react";

interface LayoutContextValue {
  /** True when the mobile bottom tab bar is rendered (more than one nav item). */
  hasBottomNav: boolean;
}

export const LayoutContext = createContext<LayoutContextValue>({ hasBottomNav: false });

export function useLayout(): LayoutContextValue {
  return useContext(LayoutContext);
}
