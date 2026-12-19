import { useEffect, useMemo, useRef, useState } from "react";
import { ChartColumn, PackageSearch, Search } from "lucide-react";
import { analyticsService } from "../../services/analyticsService";
import { ApiError } from "../../services/apiClient";
import type { MonthPoint, ProductHistory, Summary, TopProduct, TopSort, Totals } from "../../types/analytics";
import { LoadingState, EmptyState, ErrorState } from "../../components/DataStates";
import { Modal } from "../../components/Modal";
import { Alert } from "../../components/Alert";
import { FormField, inputClass } from "../../components/FormField";
import { PageHeader } from "../../components/PageHeader";
import { StatCard } from "../../components/StatCard";
import { DataTable, footerCellClass } from "../../components/DataTable";
import { ListCard } from "../../components/ListCard";
import { formatDate, formatMoney, formatNumber } from "../../utils/format";
import { PRESETS, buildPeriod, type PresetKey } from "../../utils/period";

const SORTS: { key: TopSort; label: string }[] = [
  { key: "UNITS", label: "По количеству" }, { key: "REVENUE", label: "По выручке" },
  { key: "PROFIT", label: "По прибыли" }, { key: "SALES", label: "По числу продаж" }, { key: "TREND", label: "По динамике" },
];

const monthLabel = (iso: string) =>
  new Date(iso).toLocaleDateString("ru-RU", { month: "short", year: "2-digit" });

function delta(cur: number, prev: number): string {
  if (prev === 0) return "—";
  const v = ((cur - prev) / prev) * 100;
  return `${v >= 0 ? "+" : ""}${v.toFixed(1)}%`;
}

function trendLabel(changePercent: number | null): string {
  return changePercent === null ? "нет данных" : `${changePercent >= 0 ? "+" : ""}${changePercent}%`;
}

type BarSeries = { key: keyof MonthPoint; label: string; color: string };

function Bars({ title, data, series }: { title: string; data: MonthPoint[]; series: BarSeries[] }) {
  const max = Math.max(1, ...data.flatMap((d) => series.map((s) => Math.abs(Number(d[s.key])))));
  return (
    <figure className="flex min-w-0 flex-col gap-4 rounded-card border border-rule bg-surface p-4 shadow-1 sm:p-5">
      <figcaption className="flex flex-wrap items-center justify-between gap-x-4 gap-y-2">
        <span className="text-sm font-semibold text-ink">{title}</span>
        <span className="flex flex-wrap gap-3 text-xs text-muted">
          {series.map((s) => (
            <span key={s.label} className="flex items-center gap-1.5">
              <span aria-hidden="true" className={`inline-block h-2.5 w-2.5 rounded-[3px] ${s.color}`} />
              {s.label}
            </span>
          ))}
        </span>
      </figcaption>
      {data.length === 0 ? (
        <p className="py-8 text-center text-sm text-muted">Нет данных за период</p>
      ) : (
        <div className="flex gap-2 overflow-x-auto" role="img" aria-label={title}>
          {data.map((d) => (
            <div key={d.month} className="flex min-w-[36px] flex-1 flex-col items-stretch gap-1.5">
              <div className="flex h-32 items-end justify-center gap-0.5 border-b border-rule">
                {series.map((s) => {
                  const v = Number(d[s.key]);
                  return (
                    <div
                      key={s.label}
                      title={`${monthLabel(d.month)}, ${s.label}: ${formatMoney(v)}`}
                      className={`w-full max-w-[18px] rounded-t-[4px] ${v < 0 ? "bg-danger" : s.color}`}
                      style={{ height: `${Math.max((Math.abs(v) / max) * 100, v === 0 ? 0 : 2)}%` }}
                    />
                  );
                })}
              </div>
              <span aria-hidden="true" className="truncate text-center text-xs text-muted">
                {monthLabel(d.month)}
              </span>
            </div>
          ))}
        </div>
      )}
    </figure>
  );
}

export function AnalyticsPage() {
  const [preset, setPreset] = useState<PresetKey>("last3m");
  const [customFrom, setCustomFrom] = useState("");
  const [customTo, setCustomTo] = useState("");
  const [sort, setSort] = useState<TopSort>("UNITS");
  const [search, setSearch] = useState("");
  const [debounced, setDebounced] = useState("");

  const [summary, setSummary] = useState<Summary | null>(null);
  const [monthly, setMonthly] = useState<MonthPoint[]>([]);
  const [top, setTop] = useState<TopProduct[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [history, setHistory] = useState<ProductHistory | null>(null);
  const [historyLoading, setHistoryLoading] = useState(false);
  const [historyError, setHistoryError] = useState<string | null>(null);
  // Only the latest product opened may fill the history dialog.
  const historyRequestRef = useRef(0);
  // Bumped by "Повторить" to refetch with the same filters.
  const [reloadKey, setReloadKey] = useState(0);

  const period = useMemo(() => buildPeriod(preset, customFrom, customTo), [preset, customFrom, customTo]);

  useEffect(() => {
    const t = setTimeout(() => setDebounced(search.trim()), 300);
    return () => clearTimeout(t);
  }, [search]);

  useEffect(() => {
    if (!period) return;
    let cancelled = false;
    setIsLoading(true);
    setError(null);
    Promise.all([
      analyticsService.summary(period),
      analyticsService.monthly(period),
      analyticsService.topProducts(period, sort, debounced),
    ])
      .then(([s, m, t]) => { if (!cancelled) { setSummary(s); setMonthly(m); setTop(t); } })
      .catch((e) => { if (!cancelled) setError(e instanceof ApiError ? e.message : "Не удалось загрузить аналитику"); })
      .finally(() => { if (!cancelled) setIsLoading(false); });
    return () => { cancelled = true; };
  }, [period, sort, debounced, reloadKey]);

  // The skeleton and the full-page error are for the first load only. A new
  // search, sort or period keeps the current view (and the search field, so
  // typing is not cut off by it unmounting) and dims it while loading.
  const hasData = summary !== null;
  const isRefreshing = isLoading && hasData;
  const refreshFailed = error !== null && hasData;
  const retry = () => setReloadKey((key) => key + 1);

  async function openHistory(p: TopProduct) {
    if (!period) return;
    const request = ++historyRequestRef.current;
    setHistoryError(null);
    setHistoryLoading(true);
    setHistory({ productId: p.productId, name: p.name, months: [], total: { month: null, unitsSold: 0, revenue: 0, cost: 0, grossProfit: 0 } });
    try {
      const result = await analyticsService.productHistory(p.productId, period);
      if (request === historyRequestRef.current) setHistory(result);
    } catch (e) {
      if (request !== historyRequestRef.current) return;
      // A failed history must not replace the whole analytics page.
      setHistory(null);
      setHistoryError(e instanceof ApiError ? e.message : "Не удалось загрузить историю товара");
    } finally {
      if (request === historyRequestRef.current) setHistoryLoading(false);
    }
  }

  const cur: Totals | undefined = summary?.current;
  const prev: Totals | undefined = summary?.previous;
  const compareHint = (value: number, previous: number) => `К прошлому периоду: ${delta(value, previous)}`;

  return (
    <div className="flex flex-col gap-6">
      <PageHeader
        title="Аналитика"
        description={period ? <span className="num">{formatDate(period.from)} — {formatDate(period.to)}</span> : undefined}
      />

      <div className="flex flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-end">
        <div className="sm:w-80">
          <FormField label="Период" htmlFor="analytics-period">
            <select
              id="analytics-period"
              value={preset}
              onChange={(e) => setPreset(e.target.value as PresetKey)}
              className={inputClass}
            >
              {PRESETS.map((p) => <option key={p.key} value={p.key}>{p.label}</option>)}
            </select>
          </FormField>
        </div>
        {preset === "custom" && (
          <div className="grid grid-cols-2 gap-3 sm:w-96">
            <FormField label="С" htmlFor="analytics-from">
              <input id="analytics-from" type="date" value={customFrom} max={customTo || undefined} onChange={(e) => setCustomFrom(e.target.value)} className={inputClass} />
            </FormField>
            <FormField label="По" htmlFor="analytics-to">
              <input id="analytics-to" type="date" value={customTo} min={customFrom || undefined} onChange={(e) => setCustomTo(e.target.value)} className={inputClass} />
            </FormField>
          </div>
        )}
      </div>

      {historyError && (
        <Alert variant="error" onDismiss={() => setHistoryError(null)}>
          {historyError}
        </Alert>
      )}

      {period && refreshFailed && (
        <Alert variant="error" onDismiss={() => setError(null)}>
          Не удалось обновить аналитику, показаны прежние данные.{" "}
          <button type="button" onClick={retry} className="font-semibold underline underline-offset-2">
            Повторить
          </button>
        </Alert>
      )}

      {!period ? (
        <EmptyState icon={ChartColumn} title="Выберите период" description="Укажите дату начала и окончания." />
      ) : isLoading && !hasData ? (
        <div className="flex flex-col gap-6">
          <LoadingState label="Загрузка аналитики…" variant="cards" rows={6} />
          <LoadingState label="Загрузка аналитики…" variant="table" rows={3} />
        </div>
      ) : error && !hasData ? (
        <ErrorState message={error} onRetry={retry} />
      ) : !cur || !prev ? null : (
        <div
          aria-busy={isRefreshing}
          className={`flex flex-col gap-6 transition-opacity duration-micro ${isRefreshing ? "opacity-60" : ""}`}
        >
          <section aria-label="Итоги периода" className="grid grid-cols-2 gap-3 lg:grid-cols-3">
            <StatCard label="Выручка" value={formatMoney(cur.revenue)} hint={compareHint(cur.revenue, prev.revenue)} />
            <StatCard label="Себестоимость" value={formatMoney(cur.cost)} hint={compareHint(cur.cost, prev.cost)} />
            <StatCard
              label="Валовая прибыль"
              value={formatMoney(cur.grossProfit)}
              hint={compareHint(cur.grossProfit, prev.grossProfit)}
              note={cur.unknownCostUnits > 0 ? `Без учёта ${cur.unknownCostUnits} шт. без цены закупки/продажи` : undefined}
              tone={cur.grossProfit < 0 ? "danger" : "default"}
            />
            <StatCard label="Расходы" value={formatMoney(cur.expenses)} hint={compareHint(cur.expenses, prev.expenses)} />
            <StatCard
              label="Операционный результат (после всех расходов)"
              value={formatMoney(cur.operatingResult)}
              hint={compareHint(cur.operatingResult, prev.operatingResult)}
              tone={cur.operatingResult < 0 ? "danger" : "success"}
            />
            <StatCard
              label="Продаж / единиц"
              value={`${formatNumber(cur.salesCount)} / ${formatNumber(cur.unitsSold)}`}
            />
          </section>

          <section aria-label="Динамика по месяцам" className="grid gap-3 lg:grid-cols-2">
            <div className="lg:col-span-2">
              <Bars title="Выручка по месяцам" data={monthly} series={[{ key: "revenue", label: "Выручка", color: "bg-accent" }]} />
            </div>
            <Bars title="Себестоимость и валовая прибыль" data={monthly} series={[
              { key: "cost", label: "Себестоимость", color: "bg-chart-cost" },
              { key: "grossProfit", label: "Прибыль", color: "bg-success" },
            ]} />
            <Bars title="Расходы по месяцам" data={monthly} series={[{ key: "expenses", label: "Расходы", color: "bg-danger" }]} />
          </section>

          <section aria-labelledby="analytics-monthly" className="flex flex-col gap-3">
            <h2 id="analytics-monthly" className="text-lg font-semibold text-ink">По месяцам</h2>
            <DataTable
              caption="Показатели по месяцам"
              rows={monthly}
              rowKey={(m) => m.month}
              minWidth="640px"
              columns={[
                { key: "month", header: "Месяц", cell: (m) => <span className="font-medium">{monthLabel(m.month)}</span> },
                { key: "revenue", header: "Выручка", align: "right", cell: (m) => formatMoney(m.revenue) },
                { key: "cost", header: "Себест.", align: "right", cell: (m) => formatMoney(m.cost) },
                { key: "gross", header: "Вал. прибыль", align: "right", cell: (m) => formatMoney(m.grossProfit) },
                { key: "expenses", header: "Расходы", align: "right", cell: (m) => formatMoney(m.expenses) },
                {
                  key: "result",
                  header: "Результат",
                  align: "right",
                  cell: (m) => (
                    <span className={`font-semibold ${m.operatingResult < 0 ? "text-danger" : "text-ink"}`}>
                      {formatMoney(m.operatingResult)}
                    </span>
                  ),
                },
              ]}
            />
          </section>

          <section aria-labelledby="analytics-top" className="flex flex-col gap-3">
            <div className="flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
              <h2 id="analytics-top" className="text-lg font-semibold text-ink">Самые продаваемые товары</h2>
              <div className="grid grid-cols-1 gap-2 sm:w-[32rem] sm:grid-cols-[minmax(0,1fr)_12rem]">
                <div className="relative">
                  <Search aria-hidden="true" className="pointer-events-none absolute left-3.5 top-1/2 h-[18px] w-[18px] -translate-y-1/2 text-muted" />
                  <label htmlFor="top-search" className="sr-only">Название или артикул</label>
                  <input
                    id="top-search"
                    type="search"
                    value={search}
                    onChange={(e) => setSearch(e.target.value)}
                    placeholder="Название или артикул"
                    className={`${inputClass} pl-11`}
                  />
                </div>
                <label htmlFor="top-sort" className="sr-only">Сортировка</label>
                <select id="top-sort" value={sort} onChange={(e) => setSort(e.target.value as TopSort)} className={inputClass}>
                  {SORTS.map((s) => <option key={s.key} value={s.key}>{s.label}</option>)}
                </select>
              </div>
            </div>

            {top.length === 0 ? (
              <EmptyState icon={PackageSearch} title="Продаж за период нет" />
            ) : (
              <>
                <div className="hidden lg:block">
                  <DataTable
                    caption="Самые продаваемые товары"
                    rows={top}
                    rowKey={(p) => p.productId}
                    onRowClick={openHistory}
                    minWidth="880px"
                    columns={[
                      {
                        key: "name",
                        header: "Товар",
                        cell: (p) => (
                          <button
                            type="button"
                            className="text-left font-medium text-ink hover:text-accent"
                            aria-label={`История продаж: ${p.name}`}
                          >
                            {p.name}
                            {p.sku && <span className="block text-xs font-normal text-muted">{p.sku}</span>}
                          </button>
                        ),
                      },
                      { key: "units", header: "Продано", align: "right", cell: (p) => <span className="font-semibold">{formatNumber(p.unitsSold)} шт.</span> },
                      { key: "revenue", header: "Выручка", align: "right", cell: (p) => formatMoney(p.revenue) },
                      { key: "cost", header: "Себест.", align: "right", cell: (p) => formatMoney(p.cost) },
                      { key: "profit", header: "Прибыль", align: "right", cell: (p) => formatMoney(p.grossProfit) },
                      { key: "sales", header: "Продаж", align: "right", cell: (p) => formatNumber(p.salesCount) },
                      { key: "last", header: "Последняя", align: "right", cell: (p) => formatDate(p.lastSaleAt) },
                      { key: "trend", header: "Динамика", align: "right", cell: (p) => trendLabel(p.changePercent) },
                    ]}
                  />
                </div>

                <ul className="flex flex-col gap-2 lg:hidden">
                  {top.map((p) => (
                    <li key={p.productId}>
                      <ListCard
                        onClick={() => openHistory(p)}
                        title={p.name}
                        meta={p.sku ?? undefined}
                        aside={<span className="num text-base font-semibold text-ink">{formatNumber(p.unitsSold)} шт.</span>}
                      >
                        <dl className="num grid grid-cols-3 gap-x-3 gap-y-2 border-t border-rule pt-3 text-sm">
                          <div><dt className="text-xs text-muted">Выручка</dt><dd className="text-ink">{formatMoney(p.revenue)}</dd></div>
                          <div><dt className="text-xs text-muted">Себест.</dt><dd className="text-ink">{formatMoney(p.cost)}</dd></div>
                          <div><dt className="text-xs text-muted">Прибыль</dt><dd className="text-ink">{formatMoney(p.grossProfit)}</dd></div>
                          <div><dt className="text-xs text-muted">Продаж</dt><dd className="text-ink">{p.salesCount}</dd></div>
                          <div><dt className="text-xs text-muted">Последняя</dt><dd className="text-ink">{formatDate(p.lastSaleAt)}</dd></div>
                          <div><dt className="text-xs text-muted">Динамика</dt><dd className="text-ink">{trendLabel(p.changePercent)}</dd></div>
                        </dl>
                      </ListCard>
                    </li>
                  ))}
                </ul>
              </>
            )}
          </section>
        </div>
      )}

      <Modal title={history?.name ?? ""} description="Продажи товара по месяцам за выбранный период" isOpen={!!history} onClose={() => {
        historyRequestRef.current += 1;
        setHistory(null);
        setHistoryLoading(false);
      }} widthClassName="sm:max-w-2xl">
        {historyLoading || !history ? (
          <LoadingState variant="table" rows={3} />
        ) : (
          <DataTable
            caption={`История продаж: ${history.name}`}
            variant="bare"
            dense
            minWidth="460px"
            rows={history.months}
            rowKey={(m) => m.month!}
            columns={[
              { key: "month", header: "Месяц", cell: (m) => monthLabel(m.month!) },
              { key: "units", header: "Шт.", align: "right", cell: (m) => formatNumber(m.unitsSold) },
              { key: "revenue", header: "Выручка", align: "right", cell: (m) => formatMoney(m.revenue) },
              { key: "cost", header: "Себест.", align: "right", cell: (m) => formatMoney(m.cost) },
              { key: "profit", header: "Прибыль", align: "right", cell: (m) => formatMoney(m.grossProfit) },
            ]}
            footer={
              <tr>
                <td className={footerCellClass("left", true)}>Итого</td>
                <td className={footerCellClass("right", true)}>{formatNumber(history.total.unitsSold)}</td>
                <td className={footerCellClass("right", true)}>{formatMoney(history.total.revenue)}</td>
                <td className={footerCellClass("right", true)}>{formatMoney(history.total.cost)}</td>
                <td className={footerCellClass("right", true)}>{formatMoney(history.total.grossProfit)}</td>
              </tr>
            }
          />
        )}
      </Modal>
    </div>
  );
}
