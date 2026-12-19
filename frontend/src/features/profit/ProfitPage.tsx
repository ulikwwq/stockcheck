import { useEffect, useState } from "react";
import { ChevronDown, Wallet } from "lucide-react";
import { profitService } from "../../services/profitService";
import { ApiError } from "../../services/apiClient";
import type { DailyProfit } from "../../types/profit";
import { LoadingState, EmptyState, ErrorState } from "../../components/DataStates";
import { PageHeader } from "../../components/PageHeader";
import { DataTable } from "../../components/DataTable";
import { formatDate, formatMoney } from "../../utils/format";

const PARTIAL_NOTE = "Для части товаров не указана цена закупки — прибыль по ним не рассчитана.";

// A real minus sign, the same one the expense column uses.
function signedMoney(value: number): string {
  return value < 0 ? `−${formatMoney(Math.abs(value))}` : `+${formatMoney(value)}`;
}

function profitTone(value: number): string {
  return value < 0 ? "text-danger" : "text-success";
}

// Expenses read as a deduction; a day without any shows a plain zero, not "−0".
function expenseLabel(value: number | null | undefined): string {
  const amount = value ?? 0;
  return amount > 0 ? `−${formatMoney(amount)}` : formatMoney(0);
}

function expenseTone(value: number | null | undefined): string {
  return (value ?? 0) > 0 ? "text-danger" : "text-ink";
}

export function ProfitPage() {
  const [days, setDays] = useState<DailyProfit[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  // Bumped by "Повторить" after a failed load.
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    setIsLoading(true);
    setError(null);
    profitService
      .daily()
      .then(setDays)
      .catch((err) => setError(err instanceof ApiError ? err.message : "Не удалось загрузить данные о прибыли"))
      .finally(() => setIsLoading(false));
  }, [reloadKey]);

  if (isLoading) {
    return (
      <div className="flex flex-col gap-5">
        <PageHeader title="Прибыль" />
        <LoadingState label="Загрузка данных о прибыли…" variant="table" />
      </div>
    );
  }
  if (error) {
    return (
      <div className="flex flex-col gap-5">
        <PageHeader title="Прибыль" />
        <ErrorState message={error} onRetry={() => setReloadKey((key) => key + 1)} />
      </div>
    );
  }

  const now = new Date();

  const todayKey = [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, "0"),
    String(now.getDate()).padStart(2, "0"),
  ].join("-");
  const today = days.find((d) => d.date === todayKey);
  const history = days.filter((d) => d.date !== todayKey);

  const todayProfit = today?.profit ?? 0;

  return (
    <div className="flex flex-col gap-6">
      <PageHeader title="Прибыль" description="Выручка минус себестоимость проданных товаров и расходы." />

      {days.length === 0 ? (
        <EmptyState icon={Wallet} title="Продаж пока нет" description="Прибыль появится после первой продажи." />
      ) : (
        <>
          <section
            aria-labelledby="profit-today"
            className="grid gap-6 rounded-card border border-rule bg-surface p-5 shadow-1 sm:p-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.4fr)] lg:items-end lg:gap-10"
          >
            <div>
              <h2 id="profit-today" className="text-sm font-medium text-muted">
                {todayProfit < 0 ? "Убыток сегодня" : "Прибыль сегодня"}
              </h2>
              <p className={`num mt-2 text-4xl font-semibold ${profitTone(todayProfit)}`}>{signedMoney(todayProfit)}</p>
              {today?.profitPartiallyUnavailable && <p className="mt-3 max-w-sm text-xs text-muted">{PARTIAL_NOTE}</p>}
            </div>

            <dl className="grid grid-cols-1 gap-3 border-t border-rule pt-5 sm:grid-cols-3 sm:gap-6 lg:border-l lg:border-t-0 lg:pl-10 lg:pt-0">
              <div className="flex items-baseline justify-between gap-4 sm:block">
                <dt className="text-sm text-muted">Выручка</dt>
                <dd className="num text-lg font-semibold text-ink sm:mt-1">{formatMoney(today?.revenue ?? 0)}</dd>
              </div>
              <div className="flex items-baseline justify-between gap-4 sm:block">
                <dt className="text-sm text-muted">Себестоимость</dt>
                <dd className="num text-lg font-semibold text-ink sm:mt-1">{formatMoney(today?.cost ?? 0)}</dd>
              </div>
              <div className="flex items-baseline justify-between gap-4 sm:block">
                <dt className="text-sm text-muted">Расходы</dt>
                <dd className={`num text-lg font-semibold sm:mt-1 ${expenseTone(today?.expenses)}`}>{expenseLabel(today?.expenses)}</dd>
              </div>
            </dl>
          </section>

          {history.length > 0 && (
            <section aria-labelledby="profit-history" className="flex flex-col gap-3">
              <h2 id="profit-history" className="text-lg font-semibold text-ink">
                Предыдущие дни
              </h2>

              <div className="hidden lg:block">
                <DataTable
                  caption="Прибыль по дням"
                  rows={history}
                  rowKey={(day) => day.date}
                  columns={[
                    {
                      key: "date",
                      header: "Дата",
                      cell: (day) => <span className="num font-medium">{formatDate(day.date)}</span>,
                    },
                    { key: "revenue", header: "Выручка", align: "right", cell: (day) => formatMoney(day.revenue) },
                    { key: "cost", header: "Себестоимость", align: "right", cell: (day) => formatMoney(day.cost) },
                    {
                      key: "expenses",
                      header: "Расходы",
                      align: "right",
                      cell: (day) => <span className={expenseTone(day.expenses)}>{expenseLabel(day.expenses)}</span>,
                    },
                    {
                      key: "profit",
                      header: "Прибыль",
                      align: "right",
                      cell: (day) => (
                        <span className="flex flex-col items-end">
                          <span className={`font-semibold ${profitTone(day.profit)}`}>{signedMoney(day.profit)}</span>
                          {day.profitPartiallyUnavailable && (
                            <span className="text-xs font-normal text-muted" title={PARTIAL_NOTE}>
                              без части закупок
                            </span>
                          )}
                        </span>
                      ),
                    },
                  ]}
                />
                {history.some((day) => day.profitPartiallyUnavailable) && (
                  <p className="mt-2 text-xs text-muted">«Без части закупок»: {PARTIAL_NOTE.toLowerCase()}</p>
                )}
              </div>

              <ul className="flex flex-col gap-2 lg:hidden">
                {history.map((day) => (
                  <li key={day.date}>
                    <details className="group rounded-card border border-rule bg-surface shadow-1">
                      <summary className="flex cursor-pointer list-none items-center justify-between gap-3 rounded-[inherit] p-4 [&::-webkit-details-marker]:hidden">
                        <div className="min-w-0">
                          <p className="num text-sm font-semibold text-ink">{formatDate(day.date)}</p>
                          <p className="num text-sm text-muted">Выручка {formatMoney(day.revenue)}</p>
                        </div>
                        <span className="flex items-center gap-2">
                          <span className={`num font-semibold ${profitTone(day.profit)}`}>{signedMoney(day.profit)}</span>
                          <ChevronDown
                            aria-hidden="true"
                            className="h-4 w-4 text-muted transition-transform duration-short group-open:rotate-180"
                          />
                        </span>
                      </summary>

                      <div className="border-t border-rule px-4 pb-4 pt-3">
                        <dl className="flex flex-col gap-2 text-sm">
                          <div className="flex items-center justify-between">
                            <dt className="text-muted">Выручка</dt>
                            <dd className="num font-medium text-ink">{formatMoney(day.revenue)}</dd>
                          </div>
                          <div className="flex items-center justify-between">
                            <dt className="text-muted">Себестоимость</dt>
                            <dd className="num font-medium text-ink">{formatMoney(day.cost)}</dd>
                          </div>
                          <div className="flex items-center justify-between">
                            <dt className="text-muted">Расходы</dt>
                            <dd className={`num font-medium ${expenseTone(day.expenses)}`}>{expenseLabel(day.expenses)}</dd>
                          </div>
                          <div className="flex items-center justify-between border-t border-rule pt-2">
                            <dt className={profitTone(day.profit)}>{day.profit < 0 ? "Убыток" : "Прибыль"}</dt>
                            <dd className={`num font-semibold ${profitTone(day.profit)}`}>{signedMoney(day.profit)}</dd>
                          </div>
                        </dl>

                        {day.profitPartiallyUnavailable && <p className="mt-3 text-xs text-muted">{PARTIAL_NOTE}</p>}
                      </div>
                    </details>
                  </li>
                ))}
              </ul>
            </section>
          )}
        </>
      )}
    </div>
  );
}
