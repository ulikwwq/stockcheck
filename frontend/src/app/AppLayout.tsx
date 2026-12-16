import type { ReactNode } from "react";
import { NavLink, useNavigate } from "react-router-dom";
import { LogOut } from "lucide-react";
import { useAuth } from "./AuthContext";
import { getNavItems, getRoleLabel } from "./navigation";
import { LayoutContext } from "./layoutContext";

function BrandMark() {
  return (
    <span className="flex items-center gap-2.5">
      <img src="/logo.png" alt="" className="h-8 w-8 rounded-inner" />
      <span className="text-base font-semibold text-ink">StockCheck</span>
    </span>
  );
}

export function AppLayout({ children }: { children: ReactNode }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();

  if (!user) return null;

  const navItems = getNavItems(user.roles);
  const hasNav = navItems.length > 1;
  const displayName = [user.firstName, user.lastName].filter(Boolean).join(" ") || user.username;
  const roleLabel = getRoleLabel(user.roles);

  function handleLogout() {
    logout();
    navigate("/login", { replace: true });
  }

  return (
    <LayoutContext.Provider value={{ hasBottomNav: hasNav }}>
      <div className="flex min-h-dvh flex-col">
        <a
          href="#main"
          className="sr-only z-50 rounded-control bg-accent px-4 py-2 text-sm font-semibold text-accent-ink focus:not-sr-only focus:fixed focus:left-4 focus:top-3"
        >
          Перейти к содержимому
        </a>

        <header className="sticky top-0 z-30 border-b border-rule bg-surface">
          <div className="mx-auto flex h-14 w-full max-w-content items-center gap-6 px-4 sm:px-6 lg:h-16 lg:px-8">
            <BrandMark />

            {hasNav && (
              <nav aria-label="Разделы" className="hidden h-full items-center gap-1 lg:flex">
                {navItems.map((item) => (
                  <NavLink
                    key={item.to}
                    to={item.to}
                    className={({ isActive }) =>
                      `relative flex h-full items-center gap-2 px-3 text-sm font-medium transition-colors duration-micro after:absolute after:inset-x-3 after:bottom-0 after:h-0.5 after:rounded-full ${
                        isActive
                          ? "text-accent after:bg-accent"
                          : "text-ink-2 after:bg-transparent hover:text-ink"
                      }`
                    }
                  >
                    <item.icon aria-hidden="true" className="h-[18px] w-[18px]" />
                    {item.label}
                  </NavLink>
                ))}
              </nav>
            )}

            <div className="ml-auto flex min-w-0 items-center gap-2 sm:gap-3">
              <div className="min-w-0 text-right leading-tight">
                <p className="max-w-[42vw] truncate text-sm font-medium text-ink lg:max-w-[16rem]">{displayName}</p>
                {roleLabel && <p className="text-xs text-muted">{roleLabel}</p>}
              </div>
              <button
                type="button"
                onClick={handleLogout}
                className="flex h-10 shrink-0 items-center gap-2 rounded-control px-2.5 text-sm font-medium text-ink-2 transition-colors duration-micro hover:bg-surface-2 hover:text-ink"
              >
                <LogOut aria-hidden="true" className="h-[18px] w-[18px]" />
                <span className="sr-only sm:not-sr-only">Выйти</span>
              </button>
            </div>
          </div>
        </header>

        <main
          id="main"
          tabIndex={-1}
          className={`mx-auto w-full max-w-content flex-1 px-4 pt-5 sm:px-6 lg:px-8 lg:pb-16 lg:pt-8 ${
            hasNav ? "pb-bottom-nav" : "pb-8"
          }`}
        >
          {children}
        </main>

        {hasNav && (
          <nav
            aria-label="Разделы"
            className="fixed inset-x-0 bottom-0 z-30 border-t border-rule bg-surface pb-[env(safe-area-inset-bottom)] lg:hidden"
          >
            <div className="mx-auto flex h-16 max-w-lg">
              {navItems.map((item) => (
                <NavLink
                  key={item.to}
                  to={item.to}
                  className={({ isActive }) =>
                    `group flex min-w-0 flex-1 flex-col items-center justify-center gap-1 text-xs font-medium transition-colors duration-micro ${
                      isActive ? "text-accent" : "text-muted hover:text-ink"
                    }`
                  }
                >
                  {({ isActive }) => (
                    <>
                      <span
                        className={`flex h-7 w-12 items-center justify-center rounded-full transition-colors duration-micro ${
                          isActive ? "bg-accent-soft" : ""
                        }`}
                      >
                        <item.icon aria-hidden="true" className="h-5 w-5" strokeWidth={isActive ? 2.2 : 1.8} />
                      </span>
                      <span className="max-w-full truncate px-1">{item.label}</span>
                    </>
                  )}
                </NavLink>
              ))}
            </div>
          </nav>
        )}
      </div>
    </LayoutContext.Provider>
  );
}
