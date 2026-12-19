import type { ReactNode } from "react";
import { useLayout } from "../app/layoutContext";

/**
 * The phone-only primary action pinned to the bottom of the screen. It sits
 * above the tab bar when there is one and above the safe area when there is
 * not, and reserves its own height in the flow so it never covers the last
 * row of a list. From `lg` up it is hidden: pages show the same action in
 * their header instead.
 */
export function FloatingAction({ children }: { children: ReactNode }) {
  const { hasBottomNav } = useLayout();

  return (
    <>
      <div aria-hidden="true" className="h-16 lg:hidden" />
      <div
        className={`fixed inset-x-0 z-20 flex justify-center px-4 lg:hidden ${
          hasBottomNav ? "bottom-above-nav" : "bottom-safe"
        }`}
      >
        <div className="w-full max-w-lg [&>button]:w-full [&>button]:shadow-2">{children}</div>
      </div>
    </>
  );
}
