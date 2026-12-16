import { useCallback, useEffect, useRef, useState } from "react";
import { FileDown, PackagePlus, PackageSearch, Pencil, Plus, Receipt, Search } from "lucide-react";
import { useAuth } from "../../app/AuthContext";
import { isOwner } from "../../app/navigation";
import { productService } from "../../services/productService";
import { ApiError } from "../../services/apiClient";
import type { Product } from "../../types/product";
import { Button } from "../../components/Button";
import { LoadingState, EmptyState, ErrorState } from "../../components/DataStates";
import { Alert } from "../../components/Alert";
import { PageHeader } from "../../components/PageHeader";
import { ListCard, Thumb } from "../../components/ListCard";
import { DataTable } from "../../components/DataTable";
import type { Column } from "../../components/DataTable";
import { StatusBadge } from "../../components/StatusBadge";
import { FloatingAction } from "../../components/FloatingAction";
import { formatMoney, formatNumber } from "../../utils/format";
import { ProductFormModal } from "./ProductFormModal";
import { SellModal } from "./SellModal";
import { ExpenseFormModal } from "../expenses/ExpenseFormModal";

function StockLabel({ quantity }: { quantity: number }) {
  if (quantity <= 0) return <StatusBadge tone="danger">Товар закончился</StatusBadge>;
  return <span className="num">{formatNumber(quantity)} шт.</span>;
}

export function ProductsPage() {
  const { user } = useAuth();
  const owner = isOwner(user?.roles ?? []);
  const [isExpenseFormOpen, setIsExpenseFormOpen] = useState(false);

  const [products, setProducts] = useState<Product[]>([]);
  const [searchQuery, setSearchQuery] = useState("");
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [isFormOpen, setIsFormOpen] = useState(false);
  const [editingProduct, setEditingProduct] = useState<Product | null>(null);

  // The sale modal follows the product by id, so a list refresh reaches it:
  // it always sells against the latest known stock, not a stale copy.
  const [sellingId, setSellingId] = useState<string | null>(null);
  const sellingProduct = sellingId ? products.find((product) => product.id === sellingId) ?? null : null;
  // Only the newest list request may write state; an older one that
  // answers late must not put old stock back on screen.
  const loadRequestRef = useRef(0);
  const [sellNotice, setSellNotice] = useState<string | null>(null);
  // Confirms a saved expense: its dialog closes on success.
  const [expenseNotice, setExpenseNotice] = useState<string | null>(null);

  const [isPdfLoading, setIsPdfLoading] = useState(false);
  const [pdfError, setPdfError] = useState<string | null>(null);

  const load = useCallback(() => {
    const request = ++loadRequestRef.current;
    const isLatest = () => request === loadRequestRef.current;
    setIsLoading(true);
    setError(null);
    productService
      .list()
      .then((list) => {
        if (isLatest()) setProducts(list);
      })
      .catch((err) => {
        if (isLatest()) setError(err instanceof ApiError ? err.message : "Не удалось загрузить товары");
      })
      .finally(() => {
        if (isLatest()) setIsLoading(false);
      });
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  // The product being sold left the list (deleted or hidden elsewhere):
  // drop the selection, so the modal cannot pop back open if it returns,
  // and say why the modal closed.
  useEffect(() => {
    if (sellingId && !products.some((product) => product.id === sellingId)) {
      setSellingId(null);
      setSellNotice("Товар больше недоступен: его удалили или скрыли. Список обновлён.");
    }
  }, [products, sellingId]);

  // The skeleton is only for the first load. A refresh after a sale or an
  // edit keeps the list on screen, so the row that opened the modal still
  // exists and keyboard focus can return to it.
  const showSkeleton = isLoading && products.length === 0;
  // A refresh over a list already on screen: keep it, but mark it busy.
  const isRefreshing = isLoading && products.length > 0;
  // A failed refresh keeps the last list; only a failed first load has
  // nothing to show but the error.
  const refreshFailed = error !== null && products.length > 0;

  const filteredProducts = products.filter((product) =>
    product.name.toLowerCase().includes(searchQuery.toLowerCase())
  );

  function openCreateModal() {
    setEditingProduct(null);
    setIsFormOpen(true);
  }

  function openEditModal(product: Product) {
    setSellingId(null);
    setEditingProduct(product);
    setIsFormOpen(true);
  }

  async function handleOpenPdfReport() {
    setPdfError(null);
    setIsPdfLoading(true);

    // The tab MUST be opened synchronously, inside the click handler's own
    // call stack. Opening it after `await` puts window.open() outside the
    // browser's user-activation window, so popup blockers silently block it
    // (window.open returns null and nothing is thrown) - which is why the
    // button appeared to do nothing. We open a blank tab up front and only
    // point it at the blob once the PDF has downloaded.
    const reportTab = window.open("", "_blank");

    try {
      const blob = await productService.downloadInventoryReportPdf();
      const url = URL.createObjectURL(blob);

      if (reportTab && !reportTab.closed) {
        reportTab.location.href = url;
      } else {
        // Tab was blocked or closed: fall back to a same-tab download,
        // which browsers allow without an active popup permission.
        const link = document.createElement("a");
        link.href = url;
        link.download = "products-report.pdf";
        document.body.appendChild(link);
        link.click();
        link.remove();
      }

      setTimeout(() => URL.revokeObjectURL(url), 60_000);
    } catch (err) {
      reportTab?.close();
      setPdfError(err instanceof ApiError ? err.message : "Не удалось сформировать отчет");
    } finally {
      setIsPdfLoading(false);
    }
  }

  // Purchase price is an owner-only column; for a seller the backend sends
  // null anyway, and the column is never rendered.
  const columns: Column<Product>[] = [
    {
      key: "name",
      header: "Товар",
      cell: (product) => (
        <div className="flex min-w-0 items-center gap-3">
          <Thumb src={product.imageUrl} size="sm" />
          <span className="truncate font-medium text-ink">{product.name}</span>
        </div>
      ),
      className: "max-w-0 w-[44%]",
    },
    {
      key: "stock",
      header: "Остаток",
      cell: (product) => <StockLabel quantity={product.quantity} />,
      align: "right",
    },
    ...(owner
      ? [
          {
            key: "purchase",
            header: "Закупка",
            cell: (product: Product) => <span className="text-ink-2">{formatMoney(product.purchasePrice)}</span>,
            align: "right" as const,
          },
        ]
      : []),
    {
      key: "price",
      header: "Цена продажи",
      cell: (product) => <span className="font-semibold">{formatMoney(product.defaultSalePrice)}</span>,
      align: "right",
    },
    {
      key: "actions",
      header: <span className="sr-only">Действия</span>,
      align: "right",
      cell: (product) => (
        <div className="flex justify-end gap-1">
          <Button
            variant="secondary"
            size="sm"
            onClick={(event) => {
              event.stopPropagation();
              setSellingId(product.id);
            }}
            aria-label={`Продать: ${product.name}`}
          >
            Продать
          </Button>
          {owner && (
            <button
              type="button"
              onClick={(event) => {
                event.stopPropagation();
                openEditModal(product);
              }}
              aria-label={`Изменить: ${product.name}`}
              className="flex h-9 w-9 items-center justify-center rounded-control text-muted transition-colors duration-micro hover:bg-surface-2 hover:text-ink"
            >
              <Pencil aria-hidden="true" className="h-4 w-4" />
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <div className="flex flex-col gap-5">
      <PageHeader
        title="Товары"
        description={!showSkeleton && products.length > 0 ? `Всего: ${formatNumber(products.length)}` : undefined}
        actions={
          <>
            <Button variant="secondary" size="sm" icon={Receipt} onClick={() => setIsExpenseFormOpen(true)}>
              Расходы
            </Button>
            <Button
              variant="secondary"
              size="sm"
              icon={FileDown}
              isLoading={isPdfLoading}
              onClick={handleOpenPdfReport}
            >
              Отчет PDF
            </Button>
            {owner && (
              <Button size="sm" icon={Plus} onClick={openCreateModal} className="hidden lg:inline-flex">
                Добавить товар
              </Button>
            )}
          </>
        }
      />

      {products.length > 0 && (
        <div className="relative">
          <Search
            aria-hidden="true"
            className="pointer-events-none absolute left-3.5 top-1/2 h-[18px] w-[18px] -translate-y-1/2 text-muted"
          />
          <label htmlFor="product-search" className="sr-only">
            Поиск по названию
          </label>
          <input
            id="product-search"
            type="search"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Поиск по названию"
            className="block min-h-11 w-full rounded-control border border-rule-strong bg-surface py-2.5 pl-11 pr-3.5 text-base text-ink shadow-1 transition-colors duration-micro placeholder:text-muted hover:border-muted focus:border-accent focus:outline-none focus-visible:outline-2 focus-visible:outline-offset-0 focus-visible:outline-focus lg:max-w-md lg:text-sm"
          />
        </div>
      )}

      {pdfError && (
        <Alert variant="error" onDismiss={() => setPdfError(null)}>
          {pdfError}
        </Alert>
      )}

      {expenseNotice && (
        <Alert variant="success" onDismiss={() => setExpenseNotice(null)}>
          {expenseNotice}
        </Alert>
      )}

      {sellNotice && (
        <Alert variant="warning" onDismiss={() => setSellNotice(null)}>
          {sellNotice}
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
        <LoadingState label="Загрузка товаров…" />
      ) : error && !refreshFailed ? (
        <ErrorState message={error} onRetry={load} />
      ) : products.length === 0 ? (
        <EmptyState
          icon={PackagePlus}
          title="Товаров пока нет"
          description={owner ? "Добавьте первый товар, чтобы начать работу." : undefined}
          action={
            owner ? (
              <Button icon={Plus} onClick={openCreateModal}>
                Добавить товар
              </Button>
            ) : undefined
          }
        />
      ) : filteredProducts.length === 0 ? (
        <EmptyState
          icon={PackageSearch}
          title="Ничего не найдено"
          description={`По запросу «${searchQuery.trim()}» товаров нет. Проверьте написание или сбросьте поиск.`}
          action={
            <Button variant="secondary" onClick={() => setSearchQuery("")}>
              Сбросить поиск
            </Button>
          }
        />
      ) : (
        <div
          aria-busy={isRefreshing}
          className={`transition-opacity duration-micro ${isRefreshing ? "opacity-60" : ""}`}
        >
          <div className="hidden lg:block">
            <DataTable
              caption="Товары"
              columns={columns}
              rows={filteredProducts}
              rowKey={(product) => product.id}
              onRowClick={(product) => setSellingId(product.id)}
              minWidth="720px"
            />
          </div>

          <ul className="flex flex-col gap-2 lg:hidden">
            {filteredProducts.map((product) => (
              <li key={product.id}>
                <ListCard
                  onClick={() => setSellingId(product.id)}
                  media={<Thumb src={product.imageUrl} />}
                  title={product.name}
                  meta={
                    product.quantity <= 0 ? (
                      <span className="font-medium text-danger">Товар закончился</span>
                    ) : (
                      <span className="num">{formatNumber(product.quantity)} шт.</span>
                    )
                  }
                  aside={
                    <span className="num text-base font-semibold text-ink">
                      {formatMoney(product.defaultSalePrice)}
                    </span>
                  }
                />
              </li>
            ))}
          </ul>
        </div>
      )}

      {owner && products.length > 0 && (
        <FloatingAction>
          <Button icon={Plus} onClick={openCreateModal}>
            Добавить товар
          </Button>
        </FloatingAction>
      )}

      {owner && (
        <ProductFormModal
          isOpen={isFormOpen}
          onClose={() => setIsFormOpen(false)}
          onSaved={load}
          product={editingProduct}
        />
      )}

      <SellModal
        isOpen={!!sellingProduct}
        onClose={() => setSellingId(null)}
        onSold={load}
        onEdit={owner && sellingProduct ? () => openEditModal(sellingProduct) : undefined}
        product={sellingProduct}
        canEdit={owner}
      />
      <ExpenseFormModal
        isOpen={isExpenseFormOpen}
        onClose={() => setIsExpenseFormOpen(false)}
        onSaved={() => setExpenseNotice("Расход сохранён")}
      />
    </div>
  );
}
