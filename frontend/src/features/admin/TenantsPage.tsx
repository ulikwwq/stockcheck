import { useCallback, useEffect, useRef, useState, type FormEvent } from "react";
import { Building2, Plus, Trash2 } from "lucide-react";
import { tenantService } from "../../services/tenantService";
import { ApiError } from "../../services/apiClient";
import type { Tenant } from "../../types/tenant";
import { Button } from "../../components/Button";
import { Modal } from "../../components/Modal";
import { FormField, inputClass } from "../../components/FormField";
import { PasswordInput } from "../../components/PasswordInput";
import { Alert } from "../../components/Alert";
import { StatusBadge } from "../../components/StatusBadge";
import type { StatusTone } from "../../components/StatusBadge";
import { PageHeader } from "../../components/PageHeader";
import { ListCard } from "../../components/ListCard";
import { DataTable } from "../../components/DataTable";
import type { Column } from "../../components/DataTable";
import { FloatingAction } from "../../components/FloatingAction";
import { useConfirm } from "../../components/ConfirmDialog";
import { LoadingState, EmptyState, ErrorState } from "../../components/DataStates";
import { formatDate } from "../../utils/format";

function statusLabel(status: Tenant["status"]): { label: string; tone: StatusTone } {
  switch (status) {
    case "ACTIVE":
      return { label: "Активен", tone: "success" };
    case "INACTIVE":
      return { label: "Заблокирован", tone: "warning" };
    case "DELETED":
      return { label: "Удален", tone: "danger" };
  }
}

function TenantStatusBadge({ status }: { status: Tenant["status"] }) {
  const { label, tone } = statusLabel(status);
  return <StatusBadge tone={tone}>{label}</StatusBadge>;
}

export function TenantsPage() {
  const { confirm, confirmDialog } = useConfirm();

  const [tenants, setTenants] = useState<Tenant[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [tenantName, setTenantName] = useState("");
  const [shopName, setShopName] = useState("");
  const [ownerUsername, setOwnerUsername] = useState("");
  const [ownerPassword, setOwnerPassword] = useState("");
  const [ownerFirstName, setOwnerFirstName] = useState("");
  const [ownerLastName, setOwnerLastName] = useState("");
  const [formError, setFormError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  const [managingTenant, setManagingTenant] = useState<Tenant | null>(null);
  const [resetPassword, setResetPassword] = useState("");
  const [newUsername, setNewUsername] = useState("");
  const [manageError, setManageError] = useState<string | null>(null);
  const [manageSuccess, setManageSuccess] = useState<string | null>(null);
  // Which manage action is running: only its button shows a spinner, the
  // others are just disabled.
  const [manageAction, setManageAction] = useState<"toggle" | "username" | "password" | "delete" | null>(null);
  const manageBusy = manageAction !== null;

  // Only the newest list request may write state.
  const loadRequestRef = useRef(0);
  const load = useCallback(() => {
    const request = ++loadRequestRef.current;
    const isLatest = () => request === loadRequestRef.current;
    setIsLoading(true);
    setError(null);
    tenantService
      .list()
      .then((list) => {
        if (isLatest()) setTenants(list);
      })
      .catch((err) => {
        if (isLatest()) setError(err instanceof ApiError ? err.message : "Не удалось загрузить бизнесы");
      })
      .finally(() => {
        if (isLatest()) setIsLoading(false);
      });
  }, []);

  // The skeleton is for the first load only: a refresh after an action keeps
  // the list (and the row that opened the dialog, for focus) on screen, and a
  // failed refresh keeps the last list with a notice above it.
  const showSkeleton = isLoading && tenants.length === 0;
  const refreshFailed = error !== null && tenants.length > 0;

  useEffect(() => {
    load();
  }, [load]);

  function openCreateModal() {
    setTenantName("");
    setShopName("");
    setOwnerUsername("");
    setOwnerPassword("");
    setOwnerFirstName("");
    setOwnerLastName("");
    setFormError(null);
    setIsCreateOpen(true);
  }

  async function handleCreate(e: FormEvent) {
    e.preventDefault();
    if (!tenantName.trim()) {
      setFormError("Введите название бизнеса");
      return;
    }
    if (!ownerUsername.trim()) {
      setFormError("Введите логин владельца");
      return;
    }
    if (ownerPassword.length < 6) {
      setFormError("Пароль должен содержать не менее 6 символов");
      return;
    }

    setFormError(null);
    setIsSubmitting(true);
    try {
      await tenantService.create({
        tenantName: tenantName.trim(),
        shopName: shopName.trim() || undefined,
        ownerUsername: ownerUsername.trim(),
        ownerPassword,
        ownerFirstName: ownerFirstName.trim() || undefined,
        ownerLastName: ownerLastName.trim() || undefined,
      });
      await load();
      setIsCreateOpen(false);
    } catch (err) {
      setFormError(err instanceof ApiError ? err.message : "Не удалось создать бизнес");
    } finally {
      setIsSubmitting(false);
    }
  }

  function openManageModal(tenant: Tenant) {
    setManagingTenant(tenant);
    setResetPassword("");
    setNewUsername(tenant.ownerUsername ?? "");
    setManageError(null);
    setManageSuccess(null);
  }

  async function handleToggleActive() {
    if (!managingTenant || managingTenant.status === "DELETED") return;
    setManageError(null);
    setManageAction("toggle");
    try {
      if (managingTenant.status === "ACTIVE") {
        await tenantService.deactivate(managingTenant.id);
      } else {
        await tenantService.activate(managingTenant.id);
      }
      await load();
      setManagingTenant(null);
    } catch (err) {
      setManageError(err instanceof ApiError ? err.message : "Не удалось изменить статус бизнеса");
    } finally {
      setManageAction(null);
    }
  }

  async function handleResetPassword() {
    if (!managingTenant) return;
    if (resetPassword.length < 6) {
      setManageError("Пароль должен содержать не менее 6 символов");
      return;
    }
    setManageError(null);
    setManageAction("password");
    try {
      await tenantService.resetOwnerPassword(managingTenant.id, { newPassword: resetPassword });
      setManageSuccess("Пароль владельца обновлен");
      setResetPassword("");
    } catch (err) {
      setManageError(err instanceof ApiError ? err.message : "Не удалось сбросить пароль");
    } finally {
      setManageAction(null);
    }
  }

  async function handleChangeUsername() {
    if (!managingTenant) return;
    if (!newUsername.trim() || newUsername.trim() === managingTenant.ownerUsername) {
      setManageError("Введите новый логин");
      return;
    }
    const confirmed = await confirm({
      title: "Изменить логин владельца?",
      message: (
        <>
          Новый логин: <span className="font-semibold text-ink">{newUsername.trim()}</span>. Владелец будет входить
          под ним.
        </>
      ),
      confirmLabel: "Изменить логин",
    });
    if (!confirmed) return;

    setManageError(null);
    setManageAction("username");
    try {
      const updated = await tenantService.changeOwnerUsername(managingTenant.id, {
        newUsername: newUsername.trim(),
      });
      setTenants((prev) => prev.map((t) => (t.id === updated.id ? updated : t)));
      setManagingTenant(updated);
      setManageSuccess("Логин владельца изменен");
    } catch (err) {
      setManageError(err instanceof ApiError ? err.message : "Не удалось изменить логин");
    } finally {
      setManageAction(null);
    }
  }

  async function handleDeleteTenant() {
    if (!managingTenant) return;

    const tenantId = managingTenant.id;
    const tenantName = managingTenant.name;

    const confirmed = await confirm({
      title: "Удалить бизнес навсегда?",
      message: (
        <>
          Бизнес «{tenantName}» и все его данные будут удалены. <strong className="font-semibold text-danger">Это действие необратимо.</strong>
        </>
      ),
      confirmLabel: "Удалить навсегда",
      tone: "danger",
      requireText: tenantName,
    });
    if (!confirmed) return;

    setManageError(null);
    setManageAction("delete");

    try {
      await tenantService.remove(tenantId);
      setTenants((prev) => prev.filter((tenant) => tenant.id !== tenantId));
      setManagingTenant(null);
    } catch (err) {
      setManageError(err instanceof ApiError ? err.message : "Не удалось удалить бизнес");
    } finally {
      setManageAction(null);
    }
  }

  const createDirty =
    tenantName !== "" ||
    shopName !== "" ||
    ownerUsername !== "" ||
    ownerPassword !== "" ||
    ownerFirstName !== "" ||
    ownerLastName !== "";

  const manageDirty =
    resetPassword !== "" || (managingTenant != null && newUsername !== (managingTenant.ownerUsername ?? ""));

  const columns: Column<Tenant>[] = [
    {
      key: "name",
      header: "Бизнес",
      cell: (tenant) => <span className="font-medium">{tenant.name}</span>,
    },
    {
      key: "owner",
      header: "Владелец",
      cell: (tenant) => <span className="text-ink-2">{tenant.ownerUsername ?? "—"}</span>,
    },
    {
      key: "created",
      header: "Создан",
      cell: (tenant) => <span className="num text-ink-2">{formatDate(tenant.createdAt)}</span>,
    },
    {
      key: "status",
      header: "Статус",
      cell: (tenant) => <TenantStatusBadge status={tenant.status} />,
    },
    {
      key: "actions",
      header: <span className="sr-only">Действия</span>,
      align: "right",
      cell: (tenant) => (
        <Button
          variant="secondary"
          size="sm"
          onClick={(event) => {
            event.stopPropagation();
            openManageModal(tenant);
          }}
          aria-label={`Управлять: ${tenant.name}`}
        >
          Управлять
        </Button>
      ),
    },
  ];

  const isDeleted = managingTenant?.status === "DELETED";

  return (
    <div className="flex flex-col gap-5">
      <PageHeader
        title="Бизнесы"
        actions={
          tenants.length > 0 ? (
            <Button size="sm" icon={Plus} onClick={openCreateModal} className="hidden lg:inline-flex">
              Создать бизнес
            </Button>
          ) : undefined
        }
      />

      {refreshFailed && (
        <Alert variant="error" onDismiss={() => setError(null)}>
          Не удалось обновить список, показаны прежние данные.{" "}
          <button type="button" onClick={load} className="font-semibold underline underline-offset-2">
            Повторить
          </button>
        </Alert>
      )}

      {showSkeleton ? (
        <LoadingState label="Загрузка бизнесов…" variant="table" />
      ) : error && !refreshFailed ? (
        <ErrorState message={error} onRetry={load} />
      ) : tenants.length === 0 ? (
        <EmptyState
          icon={Building2}
          title="Бизнесов пока нет"
          description="Создайте первый бизнес и учетную запись владельца."
          action={
            <Button icon={Plus} onClick={openCreateModal}>
              Создать бизнес
            </Button>
          }
        />
      ) : (
        <>
          <div className="hidden lg:block">
            <DataTable
              caption="Бизнесы"
              columns={columns}
              rows={tenants}
              rowKey={(tenant) => tenant.id}
              onRowClick={openManageModal}
              minWidth="720px"
            />
          </div>
          <ul className="flex flex-col gap-2 lg:hidden">
            {tenants.map((tenant) => (
              <li key={tenant.id}>
                <ListCard
                  onClick={() => openManageModal(tenant)}
                  title={tenant.name}
                  meta={
                    <span className="flex flex-col">
                      <span>Владелец: {tenant.ownerUsername ?? "—"}</span>
                      <span className="num text-xs">Создан {formatDate(tenant.createdAt)}</span>
                    </span>
                  }
                  aside={<TenantStatusBadge status={tenant.status} />}
                />
              </li>
            ))}
          </ul>
        </>
      )}

      {tenants.length > 0 && (
        <FloatingAction>
          <Button icon={Plus} onClick={openCreateModal}>
            Создать бизнес
          </Button>
        </FloatingAction>
      )}

      <Modal
        title="Создать бизнес"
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

          <FormField label="Название бизнеса" htmlFor="t-name" required>
            <input
              id="t-name"
              required
              value={tenantName}
              onChange={(e) => setTenantName(e.target.value)}
              className={inputClass}
              placeholder="Coffee House"
            />
          </FormField>

          <FormField
            label="Название магазина"
            htmlFor="t-shop"
            hint="Необязательно — по умолчанию совпадает с названием бизнеса"
          >
            <input
              id="t-shop"
              value={shopName}
              onChange={(e) => setShopName(e.target.value)}
              className={inputClass}
            />
          </FormField>

          <div className="flex flex-col gap-5 border-t border-rule pt-5">
            <h3 className="text-sm font-semibold text-ink">Владелец</h3>

            <FormField label="Логин владельца" htmlFor="t-owner-username" required>
              <input
                id="t-owner-username"
                required
                autoCapitalize="none"
                spellCheck={false}
                autoComplete="off"
                value={ownerUsername}
                onChange={(e) => setOwnerUsername(e.target.value)}
                className={inputClass}
                placeholder="coffee_admin"
              />
            </FormField>

            <FormField label="Пароль" htmlFor="t-owner-password" required hint="Не менее 6 символов">
              <PasswordInput
                id="t-owner-password"
                required
                minLength={6}
                value={ownerPassword}
                onChange={setOwnerPassword}
              />
            </FormField>

            <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 sm:gap-4">
              <FormField label="Имя владельца" htmlFor="t-owner-first">
                <input
                  id="t-owner-first"
                  value={ownerFirstName}
                  onChange={(e) => setOwnerFirstName(e.target.value)}
                  className={inputClass}
                />
              </FormField>
              <FormField label="Фамилия владельца" htmlFor="t-owner-last">
                <input
                  id="t-owner-last"
                  value={ownerLastName}
                  onChange={(e) => setOwnerLastName(e.target.value)}
                  className={inputClass}
                />
              </FormField>
            </div>
          </div>

          <div className="mt-1 flex flex-col-reverse gap-2 border-t border-rule pt-5 sm:flex-row sm:justify-end">
            <Button variant="secondary" onClick={() => setIsCreateOpen(false)} disabled={isSubmitting} className="w-full sm:w-auto">
              Отмена
            </Button>
            <Button type="submit" isLoading={isSubmitting} className="w-full sm:w-auto">
              Создать бизнес
            </Button>
          </div>
        </form>
      </Modal>

      <Modal
        title={managingTenant?.name ?? ""}
        description={managingTenant ? `Владелец: ${managingTenant.ownerUsername ?? "—"}` : undefined}
        isOpen={!!managingTenant}
        onClose={() => {
          if (!manageBusy) setManagingTenant(null);
        }}
        closeDisabled={manageBusy}
        closeOnEsc={!manageDirty && !manageBusy}
        closeOnBackdrop={!manageDirty && !manageBusy}
      >
        {managingTenant && (
          <div className="flex flex-col gap-6">
            {manageError && <Alert variant="error">{manageError}</Alert>}
            {manageSuccess && <Alert variant="success">{manageSuccess}</Alert>}

            <section className="flex flex-col gap-3">
              <div className="flex items-center justify-between gap-3">
                <h3 className="text-sm font-semibold text-ink">Статус</h3>
                <TenantStatusBadge status={managingTenant.status} />
              </div>
              {!isDeleted && (
                <p className="text-sm text-muted">
                  {managingTenant.status === "ACTIVE"
                    ? "Пока бизнес заблокирован, его сотрудники не смогут войти."
                    : "После активации сотрудники бизнеса снова смогут входить."}
                </p>
              )}
              <Button
                variant={managingTenant.status === "ACTIVE" ? "danger-soft" : "primary"}
                isLoading={manageAction === "toggle"}
                disabled={isDeleted || manageBusy}
                onClick={handleToggleActive}
                className="w-full sm:w-auto sm:self-start"
              >
                {managingTenant.status === "ACTIVE"
                  ? "Заблокировать"
                  : managingTenant.status === "INACTIVE"
                    ? "Разблокировать"
                    : "Бизнес удален"}
              </Button>
            </section>

            <section className="flex flex-col gap-3 border-t border-rule pt-6">
              <h3 className="text-sm font-semibold text-ink">Логин владельца</h3>
              <FormField label="Логин" htmlFor="t-change-username">
                <input
                  id="t-change-username"
                  value={newUsername}
                  autoCapitalize="none"
                  spellCheck={false}
                  onChange={(e) => setNewUsername(e.target.value)}
                  className={inputClass}
                />
              </FormField>
              <Button
                variant="secondary"
                isLoading={manageAction === "username"}
                disabled={manageBusy}
                onClick={handleChangeUsername}
                className="w-full sm:w-auto sm:self-start"
              >
                Изменить логин
              </Button>
            </section>

            <section className="flex flex-col gap-3 border-t border-rule pt-6">
              <h3 className="text-sm font-semibold text-ink">Пароль владельца</h3>
              <FormField label="Новый пароль" htmlFor="t-reset-password" hint="Не менее 6 символов">
                <PasswordInput
                  id="t-reset-password"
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

            <section className="flex flex-col gap-3 border-t border-rule pt-6">
              <h3 className="text-sm font-semibold text-danger">Удаление бизнеса</h3>
              <p className="text-sm text-ink-2">
                Бизнес и все его данные удаляются навсегда. Восстановить их будет нельзя.
              </p>
              <Button
                variant="danger"
                icon={Trash2}
                isLoading={manageAction === "delete"}
                disabled={isDeleted || manageBusy}
                onClick={handleDeleteTenant}
                className="w-full sm:w-auto sm:self-start"
              >
                {isDeleted ? "Бизнес удален" : "Удалить бизнес"}
              </Button>
            </section>
          </div>
        )}
      </Modal>

      {confirmDialog}
    </div>
  );
}
