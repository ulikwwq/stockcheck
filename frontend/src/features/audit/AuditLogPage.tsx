import { useEffect, useId, useRef, useState } from "react";
import type { LucideIcon } from "lucide-react";
import {
  AtSign,
  Building2,
  ChevronDown,
  History,
  KeyRound,
  Package,
  PackageCheck,
  PackagePlus,
  PackageX,
  Pencil,
  Receipt,
  ShoppingCart,
  Undo2,
  UserCheck,
  UserPlus,
  UserX,
} from "lucide-react";
import { auditLogService } from "../../services/auditLogService";
import { apiRequest, ApiError } from "../../services/apiClient";
import type { AuditLog } from "../../types/auditLog";
import { LoadingState, EmptyState, ErrorState } from "../../components/DataStates";
import { PageHeader } from "../../components/PageHeader";
import { Alert } from "../../components/Alert";
import { Button } from "../../components/Button";
import { DataTable } from "../../components/DataTable";
import { useConfirm } from "../../components/ConfirmDialog";
import { formatDate, formatDateTime, formatMoney } from "../../utils/format";
import type { Sale } from "../../types/sale";
import { saleService } from "../../services/saleService";

// The server sends internal entity names; show them in Russian.
const ENTITY_LABELS: Record<string, string> = {
  SALE: "Продажа",
  PRODUCT: "Товар",
  EXPENSE: "Расход",
  TENANT: "Бизнес",
  USER: "Сотрудник",
};

function describe(log: AuditLog): string {
  const details = log.details ?? "";

  switch (log.action) {
    case "PRODUCT_CREATED":
      return `Добавлен товар «${details}»`;
    case "PRODUCT_ACTIVATED":
      return `Товар «${details}» снова активен`;
    case "PRODUCT_DELETED":
      return `Удален товар «${details}»`;
    case "PRODUCT_UPDATED":
      return `Изменен товар «${details}»`;
    case "SALE_CREATED":
      return `Продажа на сумму ${formatMoney(Number(details))}`;
    case "SALE_RETURNED":
      return `Возврат продажи на сумму ${formatMoney(Number(details))}`;
    case "EXPENSE_CREATED":
      return `Добавлен расход: ${details}`;
    case "SELLER_CREATED":
      return `Добавлен продавец «${details}»`;
    case "SELLER_ACTIVATED":
      return `Продавец «${details}» активирован`;
    case "SELLER_DEACTIVATED":
      return `Продавец «${details}» деактивирован`;
    case "PASSWORD_RESET":
      return `Сброшен пароль для «${details}»`;
    case "BUSINESS_CREATED":
      return `Создан бизнес «${details}»`;
    case "BUSINESS_ACTIVATED":
      return `Бизнес «${details}» активирован`;
    case "BUSINESS_DEACTIVATED":
      return `Бизнес «${details}» заблокирован`;
    case "BUSINESS_DELETED":
      return `Бизнес «${details}» удален`;
    case "OWNER_USERNAME_CHANGED":
      return `Логин владельца изменен: ${details}`;
    default:
      return details || log.action;
  }
}

type IconTone = "neutral" | "success" | "danger" | "accent";

function actionIcon(action: string): { icon: LucideIcon; tone: IconTone } {
  switch (action) {
    case "PRODUCT_CREATED":
      return { icon: PackagePlus, tone: "accent" };
    case "PRODUCT_ACTIVATED":
      return { icon: PackageCheck, tone: "accent" };
    case "PRODUCT_DELETED":
      return { icon: PackageX, tone: "danger" };
    case "PRODUCT_UPDATED":
      return { icon: Pencil, tone: "neutral" };
    case "SALE_CREATED":
      return { icon: ShoppingCart, tone: "success" };
    case "SALE_RETURNED":
      return { icon: Undo2, tone: "danger" };
    case "EXPENSE_CREATED":
      return { icon: Receipt, tone: "danger" };
    case "SELLER_CREATED":
      return { icon: UserPlus, tone: "accent" };
    case "SELLER_ACTIVATED":
      return { icon: UserCheck, tone: "accent" };
    case "SELLER_DEACTIVATED":
      return { icon: UserX, tone: "neutral" };
    case "PASSWORD_RESET":
      return { icon: KeyRound, tone: "neutral" };
    case "OWNER_USERNAME_CHANGED":
      return { icon: AtSign, tone: "neutral" };
    case "BUSINESS_CREATED":
    case "BUSINESS_ACTIVATED":
    case "BUSINESS_DEACTIVATED":
    case "BUSINESS_DELETED":
      return { icon: Building2, tone: "neutral" };
    default:
      return { icon: Package, tone: "neutral" };
  }
}

const iconToneClass: Record<IconTone, string> = {
  neutral: "bg-surface-2 text-ink-2",
  success: "bg-success-soft text-success",
  danger: "bg-danger-soft text-danger",
  accent: "bg-accent-soft text-accent",
};

function fieldLabel(key: string): string {
  const labels: Record<string, string> = {
    name: "Название",
    sku: "Артикул",
    description: "Описание",
    purchasePrice: "Цена закупки",
    defaultSalePrice: "Цена продажи",
    quantity: "Количество",
    active: "Активен",
    categoryId: "Категория",
  };

  return labels[key] ?? key;
}

function formatAuditValue(key: string, value: unknown): string {
  if (value === null || value === undefined || value === "") {
    return "—";
  }

  if (key === "purchasePrice" || key === "defaultSalePrice") {
    return formatMoney(Number(value));
  }

  if (key === "active") {
    return value === true ? "Да" : "Нет";
  }

  return String(value);
}

function parseAuditValues(value: string | null): Record<string, unknown> | null {
  if (!value) {
    return null;
  }

  try {
    const parsed: unknown = JSON.parse(value);

    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      return parsed as Record<string, unknown>;
    }

    return null;
  } catch {
    return null;
  }
}

function SectionTitle({ children }: { children: string }) {
  return <h4 className="text-sm font-semibold text-ink">{children}</h4>;
}

function AuditChanges({ log }: { log: AuditLog }) {
  const oldValues = parseAuditValues(log.oldValue);
  const newValues = parseAuditValues(log.newValue);

  if (oldValues && newValues) {
    const keys = Array.from(new Set([...Object.keys(oldValues), ...Object.keys(newValues)])).filter(
      (key) => JSON.stringify(oldValues[key]) !== JSON.stringify(newValues[key])
    );

    if (keys.length === 0) return null;

    return (
      <div className="flex flex-col gap-2">
        <SectionTitle>Изменения</SectionTitle>
        <DataTable
          caption="Изменения"
          variant="bare"
          dense
          minWidth="420px"
          rows={keys}
          rowKey={(key) => key}
          columns={[
            {
              key: "field",
              header: "Поле",
              cell: (key) => <span className="font-medium text-ink-2">{fieldLabel(key)}</span>,
            },
            {
              key: "old",
              header: "Было",
              cell: (key) => <span className="text-muted line-through decoration-rule-strong">{formatAuditValue(key, oldValues[key])}</span>,
            },
            {
              key: "new",
              header: "Стало",
              cell: (key) => <span className="font-medium text-ink">{formatAuditValue(key, newValues[key])}</span>,
            },
          ]}
        />
      </div>
    );
  }

  if (log.oldValue !== null || log.newValue !== null) {
    return (
      <div className="flex flex-col gap-2">
        <SectionTitle>Изменения</SectionTitle>
        <dl className="grid gap-3 text-sm sm:grid-cols-2">
          <div>
            <dt className="text-muted">Было</dt>
            <dd className="mt-0.5 break-words text-ink-2">{log.oldValue || "—"}</dd>
          </div>
          <div>
            <dt className="text-muted">Стало</dt>
            <dd className="mt-0.5 break-words font-medium text-ink">{log.newValue || "—"}</dd>
          </div>
        </dl>
      </div>
    );
  }

  return null;
}

const timeFormatter = new Intl.DateTimeFormat("ru-RU", { hour: "2-digit", minute: "2-digit" });

function dayKey(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "unknown";
  return date.toDateString();
}

function dayLabel(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "Без даты";
  const today = new Date();
  const yesterday = new Date(today.getFullYear(), today.getMonth(), today.getDate() - 1);
  if (date.toDateString() === today.toDateString()) return "Сегодня";
  if (date.toDateString() === yesterday.toDateString()) return "Вчера";
  return formatDate(value);
}

function timeLabel(value: string): string {
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? "—" : timeFormatter.format(date);
}

export function AuditLogPage() {
  const baseId = useId();
  const { confirm, confirmDialog } = useConfirm();

  const [logs, setLogs] = useState<AuditLog[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);
  const [expandedLogId, setExpandedLogId] = useState<string | null>(null);

  const [saleDetails, setSaleDetails] = useState<Record<string, Sale>>({});
  // Sales whose items are being fetched; several rows can load at once.
  const [loadingSaleIds, setLoadingSaleIds] = useState<string[]>([]);
  const loadingSaleIdsRef = useRef(new Set<string>());

  const [returningSaleId, setReturningSaleId] = useState<string | null>(null);
  // Sales returned in this session. Normally the reloaded history carries the
  // SALE_RETURNED entry; this covers the case where that reload fails.
  const [returnedHere, setReturnedHere] = useState<string[]>([]);

  const returnedSaleIds = new Set([
    ...logs.filter((log) => log.action === "SALE_RETURNED" && log.entityId).map((log) => log.entityId!),
    ...returnedHere,
  ]);

  // Bumped by "Повторить" after a failed load.
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    setIsLoading(true);
    setError(null);
    auditLogService
      .list()
      .then(setLogs)
      .catch((err) => setError(err instanceof ApiError ? err.message : "Не удалось загрузить историю"))
      .finally(() => setIsLoading(false));
  }, [reloadKey]);

  const handleReturnSale = async (saleId: string) => {
    const confirmed = await confirm({
      title: "Вернуть товары на склад?",
      message: "Товары из этой продажи вернутся на склад, а продажа будет отмечена как возврат.",
      confirmLabel: "Оформить возврат",
      tone: "danger",
    });
    if (!confirmed) {
      return;
    }

    setActionError(null);
    setReturningSaleId(saleId);

    try {
      await apiRequest(`/sales/${saleId}/return`, {
        method: "POST",
      });
    } catch (err) {
      setActionError(err instanceof ApiError ? err.message : "Не удалось выполнить возврат");
      setReturningSaleId(null);
      return;
    }

    // The return is done from here on; a failed reload must not read as a
    // failed return, or the user would try to return the sale again.
    setReturnedHere((current) => [...current, saleId]);
    try {
      const updatedLogs = await auditLogService.list();
      setLogs(updatedLogs);
    } catch {
      setActionError("Возврат оформлен, но историю не удалось обновить. Обновите страницу.");
    } finally {
      setReturningSaleId(null);
    }
  };

  const loadSaleDetails = async (saleId: string) => {
    if (saleDetails[saleId] || loadingSaleIdsRef.current.has(saleId)) {
      return;
    }

    loadingSaleIdsRef.current.add(saleId);
    setLoadingSaleIds([...loadingSaleIdsRef.current]);
    try {
      const sale = await saleService.get(saleId);

      setSaleDetails((current) => ({
        ...current,
        [saleId]: sale,
      }));
    } catch (err) {
      setActionError(err instanceof ApiError ? err.message : "Не удалось загрузить данные продажи");
    } finally {
      loadingSaleIdsRef.current.delete(saleId);
      setLoadingSaleIds([...loadingSaleIdsRef.current]);
    }
  };

  // One toggle for mouse, touch and keyboard (the header is a real button,
  // so Enter and Space reach this too): opening a sale loads its items.
  function toggleLog(log: AuditLog) {
    const isExpanded = expandedLogId === log.id;
    setExpandedLogId(isExpanded ? null : log.id);

    if (!isExpanded && log.action === "SALE_CREATED" && log.entityId) {
      void loadSaleDetails(log.entityId);
    }
  }

  // Consecutive entries from the same day share a heading; order is kept.
  const groups: { key: string; label: string; logs: AuditLog[] }[] = [];
  for (const log of logs) {
    const key = dayKey(log.createdAt);
    const last = groups[groups.length - 1];
    if (last && last.key === key) {
      last.logs.push(log);
    } else {
      groups.push({ key, label: dayLabel(log.createdAt), logs: [log] });
    }
  }

  return (
    <div className="flex flex-col gap-5">
      <PageHeader title="История" description="Продажи, возвраты, расходы и изменения товаров и сотрудников." />

      {actionError && (
        <Alert variant="error" onDismiss={() => setActionError(null)}>
          {actionError}
        </Alert>
      )}

      {isLoading ? (
        <LoadingState label="Загрузка истории…" rows={6} />
      ) : error ? (
        <ErrorState message={error} onRetry={() => setReloadKey((key) => key + 1)} />
      ) : logs.length === 0 ? (
        <EmptyState icon={History} title="История пока пуста" description="Здесь появятся продажи и другие действия." />
      ) : (
        <div className="flex flex-col gap-6">
          {groups.map((group, groupIndex) => (
            <section key={`${group.key}-${groupIndex}`} aria-labelledby={`${baseId}-day-${groupIndex}`}>
              <h2 id={`${baseId}-day-${groupIndex}`} className="mb-2 text-sm font-semibold text-ink-2">
                {group.label}
              </h2>

              <ul className="divide-y divide-rule overflow-hidden rounded-card border border-rule bg-surface shadow-1">
                {group.logs.map((log) => {
                  const isExpanded = expandedLogId === log.id;
                  const panelId = `${baseId}-log-${log.id}`;
                  const { icon: Icon, tone } = actionIcon(log.action);
                  const isReturned = !!log.entityId && returnedSaleIds.has(log.entityId);

                  return (
                    <li key={log.id}>
                      <button
                        type="button"
                        aria-expanded={isExpanded}
                        aria-controls={panelId}
                        onClick={() => toggleLog(log)}
                        className="flex w-full items-start gap-3 px-4 py-3.5 text-left transition-colors duration-micro hover:bg-surface-2 focus-visible:outline-offset-[-2px]"
                      >
                        <span
                          aria-hidden="true"
                          className={`mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-full ${iconToneClass[tone]}`}
                        >
                          <Icon className="h-4 w-4" />
                        </span>
                        <span className="min-w-0 flex-1">
                          <span className="block text-sm font-medium text-ink">{describe(log)}</span>
                          {log.userName && <span className="mt-0.5 block text-sm text-muted">{log.userName}</span>}
                          {log.action === "SALE_CREATED" && isReturned && (
                            <span className="mt-0.5 block text-xs font-medium text-danger sm:hidden">Возвращена</span>
                          )}
                        </span>
                        <span className="flex shrink-0 items-center gap-2 pt-0.5">
                          {log.action === "SALE_CREATED" && isReturned && (
                            <span className="hidden text-xs font-medium text-danger sm:inline">Возвращена</span>
                          )}
                          <span className="num text-sm text-muted">{timeLabel(log.createdAt)}</span>
                          <ChevronDown
                            aria-hidden="true"
                            className={`h-4 w-4 text-muted transition-transform duration-short ${
                              isExpanded ? "rotate-180" : ""
                            }`}
                          />
                        </span>
                      </button>

                      {isExpanded && (
                        <div
                          id={panelId}
                          className="flex flex-col gap-5 border-t border-rule bg-surface-2 px-4 pb-5 pt-4 sm:pl-[3.75rem]"
                        >
                          <dl className="grid gap-x-6 gap-y-3 text-sm sm:grid-cols-2">
                            <div>
                              <dt className="text-muted">Кто</dt>
                              <dd className="mt-0.5 text-ink">{log.userName || "Неизвестно"}</dd>
                            </div>
                            <div>
                              <dt className="text-muted">Когда</dt>
                              <dd className="num mt-0.5 text-ink">{formatDateTime(log.createdAt)}</dd>
                            </div>
                            <div>
                              <dt className="text-muted">Действие</dt>
                              <dd className="mt-0.5 text-ink">{describe(log)}</dd>
                            </div>
                            <div>
                              <dt className="text-muted">Тип объекта</dt>
                              <dd className="mt-0.5 text-ink">{ENTITY_LABELS[log.entityType] ?? log.entityType}</dd>
                            </div>
                          </dl>

                          {log.action === "SALE_CREATED" && log.entityId && (
                            <div className="flex flex-col gap-2">
                              <SectionTitle>Проданные товары</SectionTitle>

                              {loadingSaleIds.includes(log.entityId) ? (
                                <LoadingState label="Загрузка товаров…" variant="block" />
                              ) : saleDetails[log.entityId]?.items?.length ? (
                                <ul className="divide-y divide-rule border-y border-rule">
                                  {saleDetails[log.entityId].items.map((item) => (
                                    <li key={item.id} className="flex items-center justify-between gap-3 py-2 text-sm">
                                      <span className="min-w-0 truncate font-medium text-ink">{item.productName}</span>
                                      <span className="num shrink-0 text-ink-2">× {item.quantity}</span>
                                    </li>
                                  ))}
                                </ul>
                              ) : (
                                <p className="text-sm text-muted">Информация о товарах недоступна</p>
                              )}
                            </div>
                          )}

                          {log.action === "SALE_CREATED" && isReturned && (
                            <p className="text-sm font-medium text-danger">Продажа возвращена, товары снова на складе.</p>
                          )}

                          {log.action === "SALE_CREATED" && log.entityId && !returnedSaleIds.has(log.entityId) && (
                            <Button
                              variant="danger-soft"
                              size="sm"
                              icon={Undo2}
                              isLoading={returningSaleId === log.entityId}
                              // One return at a time: a second one finishing
                              // would otherwise unlock the first one's button.
                              disabled={returningSaleId !== null}
                              onClick={() => void handleReturnSale(log.entityId!)}
                              className="self-start"
                            >
                              {returningSaleId === log.entityId ? "Возврат..." : "Возврат товара"}
                            </Button>
                          )}

                          <AuditChanges log={log} />
                        </div>
                      )}
                    </li>
                  );
                })}
              </ul>
            </section>
          ))}
        </div>
      )}

      {confirmDialog}
    </div>
  );
}
