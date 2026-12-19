import { useCallback, useEffect, useRef, useState, type FormEvent } from "react";
import { Plus, UserPlus } from "lucide-react";
import { sellerService } from "../../services/sellerService";
import { ApiError } from "../../services/apiClient";
import type { ManagedUser } from "../../types/user";
import { Button } from "../../components/Button";
import { Modal } from "../../components/Modal";
import { FormField, inputClass } from "../../components/FormField";
import { PasswordInput } from "../../components/PasswordInput";
import { Alert } from "../../components/Alert";
import { Badge } from "../../components/Badge";
import { PageHeader } from "../../components/PageHeader";
import { ListCard } from "../../components/ListCard";
import { DataTable } from "../../components/DataTable";
import type { Column } from "../../components/DataTable";
import { FloatingAction } from "../../components/FloatingAction";
import { LoadingState, EmptyState, ErrorState } from "../../components/DataStates";

function sellerName(seller: ManagedUser): string {
  return [seller.firstName, seller.lastName].filter(Boolean).join(" ");
}

export function SellersPage() {
  const [sellers, setSellers] = useState<ManagedUser[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [firstName, setFirstName] = useState("");
  const [lastName, setLastName] = useState("");
  const [formError, setFormError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  const [managingSeller, setManagingSeller] = useState<ManagedUser | null>(null);
  const [resetPassword, setResetPassword] = useState("");
  const [manageError, setManageError] = useState<string | null>(null);
  // Confirms an action whose dialog closes on success, e.g. a password reset.
  const [notice, setNotice] = useState<string | null>(null);
  // Which manage action is running: only its button shows a spinner.
  const [manageAction, setManageAction] = useState<"toggle" | "password" | null>(null);
  const manageBusy = manageAction !== null;

  // Only the newest list request may write state.
  const loadRequestRef = useRef(0);
  const load = useCallback(() => {
    const request = ++loadRequestRef.current;
    const isLatest = () => request === loadRequestRef.current;
    setIsLoading(true);
    setError(null);
    sellerService
      .list()
      .then((list) => {
        if (isLatest()) setSellers(list);
      })
      .catch((err) => {
        if (isLatest()) setError(err instanceof ApiError ? err.message : "Не удалось загрузить продавцов");
      })
      .finally(() => {
        if (isLatest()) setIsLoading(false);
      });
  }, []);

  // The skeleton is for the first load only: a refresh after an action keeps
  // the list (and the row that opened the dialog, for focus) on screen, and a
  // failed refresh keeps the last list with a notice above it.
  const showSkeleton = isLoading && sellers.length === 0;
  const refreshFailed = error !== null && sellers.length > 0;

  useEffect(() => {
    load();
  }, [load]);

  function openCreateModal() {
    setUsername("");
    setPassword("");
    setFirstName("");
    setLastName("");
    setFormError(null);
    setIsCreateOpen(true);
  }

  async function handleCreate(e: FormEvent) {
    e.preventDefault();
    if (!username.trim()) {
      setFormError("Введите логин");
      return;
    }
    if (password.length < 6) {
      setFormError("Пароль должен содержать не менее 6 символов");
      return;
    }

    setFormError(null);
    setIsSubmitting(true);
    try {
      await sellerService.create({
        username: username.trim(),
        password,
        firstName: firstName.trim() || undefined,
        lastName: lastName.trim() || undefined,
      });
      await load();
      setIsCreateOpen(false);
    } catch (err) {
      setFormError(err instanceof ApiError ? err.message : "Не удалось создать продавца");
    } finally {
      setIsSubmitting(false);
    }
  }

  function openManageModal(seller: ManagedUser) {
    setManagingSeller(seller);
    setResetPassword("");
    setManageError(null);
  }

  async function handleToggleActive() {
    if (!managingSeller) return;
    setManageError(null);
    setManageAction("toggle");
    try {
      if (managingSeller.active) {
        await sellerService.deactivate(managingSeller.id);
      } else {
        await sellerService.activate(managingSeller.id);
      }
      await load();
      setManagingSeller(null);
    } catch (err) {
      setManageError(err instanceof ApiError ? err.message : "Не удалось изменить статус продавца");
    } finally {
      setManageAction(null);
    }
  }

  async function handleResetPassword() {
    if (!managingSeller) return;
    if (resetPassword.length < 6) {
      setManageError("Пароль должен содержать не менее 6 символов");
      return;
    }
    setManageError(null);
    setManageAction("password");
    try {
      await sellerService.update(managingSeller.id, { newPassword: resetPassword });
      setNotice(`Пароль продавца ${managingSeller.username} обновлён`);
      setManagingSeller(null);
    } catch (err) {
      setManageError(err instanceof ApiError ? err.message : "Не удалось сбросить пароль");
    } finally {
      setManageAction(null);
    }
  }

  const createDirty = username !== "" || password !== "" || firstName !== "" || lastName !== "";

  const columns: Column<ManagedUser>[] = [
    {
      key: "name",
      header: "Продавец",
      cell: (seller) => <span className="font-medium">{sellerName(seller) || seller.username}</span>,
    },
    {
      key: "username",
      header: "Логин",
      cell: (seller) => <span className="text-ink-2">{seller.username}</span>,
    },
    {
      key: "status",
      header: "Статус",
      cell: (seller) => <Badge active={seller.active} />,
    },
    {
      key: "actions",
      header: <span className="sr-only">Действия</span>,
      align: "right",
      cell: (seller) => (
        <Button
          variant="secondary"
          size="sm"
          onClick={(event) => {
            event.stopPropagation();
            openManageModal(seller);
          }}
          aria-label={`Управлять: ${sellerName(seller) || seller.username}`}
        >
          Управлять
        </Button>
      ),
    },
  ];

  return (
    <div className="flex flex-col gap-5">
      <PageHeader
        title="Продавцы"
        description="Продавцы входят по своему логину и видят только список товаров."
        actions={
          sellers.length > 0 ? (
            <Button size="sm" icon={Plus} onClick={openCreateModal} className="hidden lg:inline-flex">
              Добавить продавца
            </Button>
          ) : undefined
        }
      />

      {notice && (
        <Alert variant="success" onDismiss={() => setNotice(null)}>
          {notice}
        </Alert>
      )}

      {refreshFailed && (
        <Alert variant="error" onDismiss={() => setError(null)}>
          Не удалось обновить список, показаны прежние данные.{" "}
          <button type="button" onClick={load} className="font-semibold underline underline-offset-2">
            Повторить
          </button>
        </Alert>
      )}

      {showSkeleton ? (
        <LoadingState label="Загрузка продавцов…" />
      ) : error && !refreshFailed ? (
        <ErrorState message={error} onRetry={load} />
      ) : sellers.length === 0 ? (
        <EmptyState
          icon={UserPlus}
          title="Продавцов пока нет"
          description="Создайте продавца, чтобы он мог входить в приложение и продавать товары."
          action={
            <Button icon={Plus} onClick={openCreateModal}>
              Добавить продавца
            </Button>
          }
        />
      ) : (
        <>
          <div className="hidden lg:block">
            <DataTable
              caption="Продавцы"
              columns={columns}
              rows={sellers}
              rowKey={(seller) => seller.id}
              onRowClick={openManageModal}
            />
          </div>
          <ul className="flex flex-col gap-2 lg:hidden">
            {sellers.map((seller) => {
              const displayName = sellerName(seller);
              return (
                <li key={seller.id}>
                  <ListCard
                    onClick={() => openManageModal(seller)}
                    title={displayName || seller.username}
                    meta={displayName ? seller.username : undefined}
                    aside={<Badge active={seller.active} />}
                  />
                </li>
              );
            })}
          </ul>
        </>
      )}

      {sellers.length > 0 && (
        <FloatingAction>
          <Button icon={Plus} onClick={openCreateModal}>
            Добавить продавца
          </Button>
        </FloatingAction>
      )}

      <Modal
        title="Добавить продавца"
        isOpen={isCreateOpen}
        onClose={() => {
          if (!isSubmitting) setIsCreateOpen(false);
        }}
        closeDisabled={isSubmitting}
        closeOnEsc={!createDirty && !isSubmitting}
        closeOnBackdrop={!createDirty && !isSubmitting}
      >
        <form onSubmit={handleCreate} className="flex flex-col gap-5">
          {formError && <Alert variant="error">{formError}</Alert>}

          <FormField label="Логин" htmlFor="s-username" required>
            <input
              id="s-username"
              required
              autoCapitalize="none"
              spellCheck={false}
              autoComplete="off"
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              className={inputClass}
              placeholder="seller01"
            />
          </FormField>

          <FormField label="Пароль" htmlFor="s-password" required hint="Не менее 6 символов">
            <PasswordInput id="s-password" required minLength={6} value={password} onChange={setPassword} />
          </FormField>

          <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 sm:gap-4">
            <FormField label="Имя" htmlFor="s-first">
              <input
                id="s-first"
                value={firstName}
                onChange={(e) => setFirstName(e.target.value)}
                className={inputClass}
                placeholder="Иван"
              />
            </FormField>
            <FormField label="Фамилия" htmlFor="s-last">
              <input
                id="s-last"
                value={lastName}
                onChange={(e) => setLastName(e.target.value)}
                className={inputClass}
              />
            </FormField>
          </div>

          <div className="mt-1 flex flex-col-reverse gap-2 border-t border-rule pt-5 sm:flex-row sm:justify-end">
            <Button variant="secondary" onClick={() => setIsCreateOpen(false)} disabled={isSubmitting} className="w-full sm:w-auto">
              Отмена
            </Button>
            <Button type="submit" isLoading={isSubmitting} className="w-full sm:w-auto">
              Создать продавца
            </Button>
          </div>
        </form>
      </Modal>

      <Modal
        title={managingSeller ? sellerName(managingSeller) || managingSeller.username : ""}
        description={managingSeller ? `Логин: ${managingSeller.username}` : undefined}
        isOpen={!!managingSeller}
        onClose={() => {
          if (!manageBusy) setManagingSeller(null);
        }}
        closeDisabled={manageBusy}
        closeOnEsc={resetPassword === "" && !manageBusy}
        closeOnBackdrop={resetPassword === "" && !manageBusy}
      >
        {managingSeller && (
          <div className="flex flex-col gap-6">
            {manageError && <Alert variant="error">{manageError}</Alert>}

            <section className="flex flex-col gap-3">
              <div className="flex items-center justify-between gap-3">
                <h3 className="text-sm font-semibold text-ink">Доступ к приложению</h3>
                <Badge active={managingSeller.active} />
              </div>
              <p className="text-sm text-muted">
                {managingSeller.active
                  ? "Отключенный продавец не сможет войти, пока вы снова его не активируете."
                  : "После активации продавец снова сможет входить и продавать товары."}
              </p>
              <Button
                variant={managingSeller.active ? "danger-soft" : "primary"}
                isLoading={manageAction === "toggle"}
                disabled={manageBusy}
                onClick={handleToggleActive}
                className="w-full sm:w-auto sm:self-start"
              >
                {managingSeller.active ? "Деактивировать" : "Активировать"}
              </Button>
            </section>

            <section className="flex flex-col gap-3 border-t border-rule pt-6">
              <h3 className="text-sm font-semibold text-ink">Сброс пароля</h3>
              <FormField label="Новый пароль" htmlFor="reset-password" hint="Не менее 6 символов">
                <PasswordInput
                  id="reset-password"
                  minLength={6}
                  value={resetPassword}
                  onChange={setResetPassword}
                />
              </FormField>
              <Button
                variant="secondary"
                isLoading={manageAction === "password"}
                disabled={manageBusy}
                onClick={handleResetPassword}
                className="w-full sm:w-auto sm:self-start"
              >
                Сбросить пароль
              </Button>
            </section>
          </div>
        )}
      </Modal>
    </div>
  );
}
