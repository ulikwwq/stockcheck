import { useCallback, useEffect, useId, useRef, useState } from "react";
import type { ReactNode } from "react";
import { Modal } from "./Modal";
import { Button } from "./Button";
import { inputClass } from "./FormField";

export interface ConfirmOptions {
  title: string;
  message?: ReactNode;
  confirmLabel?: string;
  cancelLabel?: string;
  /** "danger" for destructive or irreversible actions. */
  tone?: "primary" | "danger";
  /**
   * When set, the confirm button stays disabled until this exact text is
   * typed. Used for irreversible actions such as deleting a business.
   */
  requireText?: string;
}

interface ConfirmDialogProps extends ConfirmOptions {
  isOpen: boolean;
  onConfirm: () => void;
  onCancel: () => void;
}

export function ConfirmDialog({
  isOpen,
  title,
  message,
  confirmLabel = "Подтвердить",
  cancelLabel = "Отмена",
  tone = "primary",
  requireText,
  onConfirm,
  onCancel,
}: ConfirmDialogProps) {
  const inputId = useId();
  const [typed, setTyped] = useState("");
  const cancelRef = useRef<HTMLButtonElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (isOpen) setTyped("");
  }, [isOpen]);

  const canConfirm = !requireText || typed.trim() === requireText.trim();

  return (
    <Modal
      title={title}
      isOpen={isOpen}
      onClose={onCancel}
      role="alertdialog"
      widthClassName="sm:max-w-md"
      // Escape means "cancel", the safe answer; a stray backdrop tap does not.
      closeOnEsc
      closeOnBackdrop={false}
      // Destructive questions open on the safe button; a typed confirmation
      // opens on its input.
      initialFocusRef={requireText ? inputRef : tone === "danger" ? cancelRef : undefined}
    >
      <form
        className="flex flex-col gap-5"
        onSubmit={(event) => {
          event.preventDefault();
          // The dialog is portalled, but React still bubbles events through
          // the component tree: a dialog opened from inside another form
          // (the product photo field) would otherwise submit that form too.
          event.stopPropagation();
          if (canConfirm) onConfirm();
        }}
      >
        {message && <div className="text-sm leading-6 text-ink-2">{message}</div>}

        {requireText && (
          <div className="flex flex-col gap-1.5">
            <label htmlFor={inputId} className="text-sm text-ink-2">
              Чтобы подтвердить, введите <span className="font-semibold text-ink">{requireText}</span>
            </label>
            <input
              ref={inputRef}
              id={inputId}
              value={typed}
              onChange={(event) => setTyped(event.target.value)}
              autoComplete="off"
              autoCapitalize="none"
              spellCheck={false}
              className={inputClass}
            />
          </div>
        )}

        <div className="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
          <Button ref={cancelRef} variant="secondary" onClick={onCancel} className="w-full sm:w-auto">
            {cancelLabel}
          </Button>
          <Button
            type="submit"
            variant={tone === "danger" ? "danger" : "primary"}
            disabled={!canConfirm}
            className="w-full sm:w-auto"
          >
            {confirmLabel}
          </Button>
        </div>
      </form>
    </Modal>
  );
}

interface PendingConfirm {
  options: ConfirmOptions;
  resolve: (value: boolean) => void;
}

/**
 * Promise-based replacement for window.confirm:
 *
 *   const { confirm, confirmDialog } = useConfirm();
 *   if (!(await confirm({ title: "Удалить товар?" }))) return;
 *   ...
 *   return <>{...}{confirmDialog}</>;
 */
export function useConfirm() {
  const [pending, setPending] = useState<PendingConfirm | null>(null);
  const pendingRef = useRef<PendingConfirm | null>(null);
  pendingRef.current = pending;

  // A component that unmounts mid-question answers "no".
  useEffect(() => () => pendingRef.current?.resolve(false), []);

  const confirm = useCallback(
    (options: ConfirmOptions) =>
      new Promise<boolean>((resolve) => {
        pendingRef.current?.resolve(false);
        setPending({ options, resolve });
      }),
    [],
  );

  const settle = (value: boolean) => {
    pending?.resolve(value);
    setPending(null);
  };

  const confirmDialog = (
    <ConfirmDialog
      isOpen={!!pending}
      {...(pending?.options ?? { title: "" })}
      onConfirm={() => settle(true)}
      onCancel={() => settle(false)}
    />
  );

  return { confirm, confirmDialog };
}
