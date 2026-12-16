import { useState } from "react";
import type { FormEvent } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import { useAuth } from "../../app/AuthContext";
import { getHomeRoute } from "../../app/navigation";
import { Button } from "../../components/Button";
import { FormField, inputClass } from "../../components/FormField";
import { PasswordInput } from "../../components/PasswordInput";
import { Alert } from "../../components/Alert";
import { ApiError } from "../../services/apiClient";

interface LocationState {
  from?: { pathname: string };
}

export function LoginPage() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();

  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setIsSubmitting(true);
    try {
      const user = await login({ username: username.trim(), password });
      const state = location.state as LocationState | null;
      const redirectTo = state?.from?.pathname || getHomeRoute(user.roles);
      navigate(redirectTo, { replace: true });
    } catch (err) {
      if (err instanceof ApiError) {
        setError(err.status === 401 ? "Неверный логин или пароль" : err.message);
      } else {
        setError("Не удалось войти. Попробуйте еще раз.");
      }
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <div className="grid min-h-dvh bg-canvas lg:grid-cols-[minmax(0,1fr)_minmax(0,1fr)]">
      <aside className="hidden flex-col justify-between bg-night p-12 text-ink-on lg:flex">
        <div className="flex items-center gap-3">
          <img src="/logo.png" alt="" className="h-10 w-10 rounded-inner" />
          <span className="text-lg font-semibold">StockCheck</span>
        </div>

        <div className="max-w-md">
          <h2 className="text-3xl font-semibold">Товары, продажи и прибыль в одном журнале</h2>
          <p className="mt-4 text-base text-ink-on-muted">
            Остатки обновляются с каждой продажей, а владелец видит выручку и прибыль за любой день.
          </p>
        </div>

        <span aria-hidden="true" />
      </aside>

      <main className="flex items-center justify-center px-4 py-10 sm:px-6">
        <div className="w-full max-w-sm">
          <div className="mb-8 flex items-center gap-3 lg:hidden">
            <img src="/logo.png" alt="" className="h-10 w-10 rounded-inner" />
            <span className="text-lg font-semibold text-ink">StockCheck</span>
          </div>

          <h1 className="text-2xl font-semibold text-ink">Вход</h1>
          <p className="mt-1 text-sm text-muted">Войдите, чтобы управлять бизнесом</p>

          <form onSubmit={handleSubmit} className="mt-8 flex flex-col gap-5">
            {error && <Alert variant="error">{error}</Alert>}

            <FormField label="Логин" htmlFor="username" required>
              <input
                id="username"
                type="text"
                required
                autoComplete="username"
                autoCapitalize="none"
                spellCheck={false}
                value={username}
                onChange={(e) => setUsername(e.target.value)}
                className={inputClass}
                placeholder="shop_owner"
              />
            </FormField>

            <FormField label="Пароль" htmlFor="password" required>
              <PasswordInput
                id="password"
                required
                autoComplete="current-password"
                value={password}
                onChange={setPassword}
              />
            </FormField>

            <Button type="submit" isLoading={isSubmitting} className="mt-1 w-full">
              Войти
            </Button>
          </form>
        </div>
      </main>
    </div>
  );
}
