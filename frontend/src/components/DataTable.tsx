import type { ReactNode } from "react";

export interface Column<T> {
  key: string;
  header: ReactNode;
  cell: (row: T) => ReactNode;
  align?: "left" | "right" | "center";
  /** Extra classes for the body cells of this column. */
  className?: string;
  /** Extra classes for the header cell of this column. */
  headerClassName?: string;
}

interface DataTableProps<T> {
  columns: Column<T>[];
  rows: T[];
  rowKey: (row: T) => string;
  /** Visually hidden caption that names the table for screen readers. */
  caption?: string;
  /** Mouse click on a row. Keep a real button in the row for keyboard users. */
  onRowClick?: (row: T) => void;
  /** Extra rows rendered in <tfoot>, e.g. totals. */
  footer?: ReactNode;
  /** Minimum width before the table scrolls sideways. */
  minWidth?: string;
  /** "framed" draws its own card; "bare" sits inside an existing panel. */
  variant?: "framed" | "bare";
  dense?: boolean;
}

const alignClass = { left: "text-left", right: "text-right", center: "text-center" } as const;

export function DataTable<T>({
  columns,
  rows,
  rowKey,
  caption,
  onRowClick,
  footer,
  minWidth = "560px",
  variant = "framed",
  dense = false,
}: DataTableProps<T>) {
  const cellPad = dense ? "px-3 py-2" : "px-4 py-3";
  const frame =
    variant === "framed" ? "overflow-x-auto rounded-card border border-rule bg-surface shadow-1" : "overflow-x-auto";

  return (
    <div className={frame}>
      <table className="w-full border-collapse text-sm" style={{ minWidth }}>
        {caption && <caption className="sr-only">{caption}</caption>}
        <thead>
          <tr className={variant === "framed" ? "border-b border-rule bg-surface-2" : "border-b border-rule"}>
            {columns.map((column) => (
              <th
                key={column.key}
                scope="col"
                className={`${cellPad} whitespace-nowrap text-xs font-medium text-muted ${alignClass[column.align ?? "left"]} ${column.headerClassName ?? ""}`}
              >
                {column.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr
              key={rowKey(row)}
              onClick={onRowClick ? () => onRowClick(row) : undefined}
              className={`border-b border-rule last:border-0 ${
                onRowClick ? "cursor-pointer transition-colors duration-micro hover:bg-surface-2" : ""
              }`}
            >
              {columns.map((column) => (
                <td
                  key={column.key}
                  className={`${cellPad} align-middle text-ink ${alignClass[column.align ?? "left"]} ${
                    column.align === "right" ? "num whitespace-nowrap" : ""
                  } ${column.className ?? ""}`}
                >
                  {column.cell(row)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
        {footer && <tfoot className="border-t border-rule-strong bg-surface-2 font-semibold">{footer}</tfoot>}
      </table>
    </div>
  );
}

/** Cell classes for hand-written footer rows so they line up with the body. */
export function footerCellClass(align: "left" | "right" = "left", dense = false) {
  return `${dense ? "px-3 py-2" : "px-4 py-3"} text-ink ${alignClass[align]} ${align === "right" ? "num whitespace-nowrap" : ""}`;
}
