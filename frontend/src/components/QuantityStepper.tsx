import { useEffect, useState } from "react";
import { Minus, Plus } from "lucide-react";

interface QuantityStepperProps {
  id: string;
  value: number;
  /** Receives the raw next value; the caller clamps it. */
  onChange: (next: number) => void;
  min: number;
  max: number;
  disabled?: boolean;
}

const stepButton =
  "flex h-12 w-12 shrink-0 items-center justify-center rounded-control border border-rule-strong bg-surface text-ink shadow-1 transition-colors duration-micro hover:bg-surface-2 active:bg-canvas disabled:cursor-not-allowed disabled:text-muted disabled:opacity-50 disabled:shadow-none";

/** − / value / + control for the quantity of a sale. */
export function QuantityStepper({ id, value, onChange, min, max, disabled }: QuantityStepperProps) {
  // What the field shows while it is being typed in. An empty field is a
  // normal step on the way to a new number, so it must not snap back to the
  // minimum (which turned "clear, type 5" into 15). Null means "show value".
  const [draft, setDraft] = useState<string | null>(null);

  // The value changed (typed, a button, a lower stock): show it, even over
  // an emptied field, so the field never disagrees with the quantity sold.
  useEffect(() => {
    setDraft((current) => (current === null ? null : String(value)));
  }, [value]);

  function handleType(text: string) {
    setDraft(text);
    if (text.trim() === "") return;
    const parsed = Number(text);
    if (!Number.isFinite(parsed)) return;
    const next = Math.min(Math.max(min, Math.trunc(parsed)), Math.max(min, max));
    if (String(next) !== text) setDraft(String(next));
    onChange(next);
  }

  return (
    <div className="flex items-center gap-2">
      <button
        type="button"
        disabled={disabled || value <= min}
        onClick={() => onChange(value - 1)}
        className={stepButton}
        aria-label="Уменьшить количество"
        aria-controls={id}
      >
        <Minus aria-hidden="true" className="h-5 w-5" />
      </button>
      <input
        id={id}
        type="number"
        inputMode="numeric"
        min={min}
        max={max}
        value={draft ?? String(value)}
        disabled={disabled}
        onChange={(event) => handleType(event.target.value)}
        // Leaving the field empty keeps the last valid quantity.
        onBlur={() => setDraft(null)}
        className="num block h-12 w-full min-w-0 rounded-control border border-rule-strong bg-surface px-3 text-center text-xl font-semibold text-ink shadow-1 transition-colors duration-micro focus:border-accent focus:outline-none focus-visible:outline-2 focus-visible:outline-offset-0 focus-visible:outline-focus disabled:bg-surface-2"
      />
      <button
        type="button"
        disabled={disabled || value >= max}
        onClick={() => onChange(value + 1)}
        className={stepButton}
        aria-label="Увеличить количество"
        aria-controls={id}
      >
        <Plus aria-hidden="true" className="h-5 w-5" />
      </button>
    </div>
  );
}
