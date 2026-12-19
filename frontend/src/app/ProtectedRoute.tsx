import type { ReactNode } from "react";
import { Link, Navigate, useLocation } from "react-router-dom";
import { ShieldAlert } from "lucide-react";
import { useAuth } from "./AuthContext";
import type { RoleName } from "../types/auth";
import { LoadingState } from "../components/DataStates";

interface ProtectedRouteProps {
  children: ReactNode;
  roles?: RoleName[];
}

export function ProtectedRoute({ children, roles }: ProtectedRouteProps) {
  const { isAuthenticated, isLoading, hasRole } = useAuth();
  const location = useLocation();

  if (isLoading) {
    return (
      <div className="flex min-h-dvh items-center justify-center bg-canvas px-4">
        <LoadingState label="Проверка сеанса…" variant="block" />
      </div>
    );
  }

  if (!isAuthenticated) {
    return <Navigate to="/login" replace state={{ from: location }} />;
  }

  if (roles && roles.length > 0 && !hasRole(...roles)) {
    return (
      <div className="flex min-h-dvh items-center justify-center bg-canvas px-4">
        <div className="flex w-full max-w-md flex-col items-center gap-4 rounded-card border border-rule bg-surface p-8 text-center shadow-1">
          <ShieldAlert aria-hidden="true" className="h-9 w-9 text-warning" strokeWidth={1.7} />
          <div className="flex flex-col gap-1">
            <h1 className="text-xl font-semibold text-ink">Доступ запрещен</h1>
            <p className="text-sm text-muted">У вас нет прав для просмотра этой страницы.</p>
          </div>
          <Link
            to="/"
            className="inline-flex min-h-10 items-center justify-center rounded-control border border-rule-strong bg-surface px-4 text-sm font-semibold text-ink shadow-1 transition-colors duration-micro hover:bg-surface-2"
          >
            Перейти на главную
          </Link>
        </div>
      </div>
    );
  }

  return <>{children}</>;
}
