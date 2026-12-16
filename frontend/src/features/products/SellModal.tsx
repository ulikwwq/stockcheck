import { useEffect, useRef, useState } from "react";
import { Pencil } from "lucide-react";
import { Modal } from "../../components/Modal";
import { Button } from "../../components/Button";
import { Alert } from "../../components/Alert";
import { FormField, inputClass } from "../../components/FormField";
import { QuantityStepper } from "../../components/QuantityStepper";
import { Thumb } from "../../components/ListCard";
import { saleService } from "../../services/saleService";
import { ApiError } from "../../services/apiClient";
import { formatMoney, formatNumber } from "../../utils/format";
import type { Product } from "../../types/product";

interface SellModalProps {
  isOpen: boolean;
  onClose: () => void;
  onSold: () => void;
  onEdit?: () => void;
  product: Product | null;
  canEdit: boolean;
}

export function SellModal({ isOpen, onClose, onSold, onEdit, product, canEdit }: SellModalProps) {
  const [quantity, setQuantity] = useState(1);
  const [showCustomPrice, setShowCustomPrice] = useState(false);
  const [customPrice, setCustomPrice] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  // True from a successful sale until the modal auto-closes: nothing may be
  // sent again in that window.
  const [isSold, setIsSold] = useState(false);

  // Synchronous guard. State updates land on the next render, so two Enter
  // presses (or clicks) in the same frame would both see isSubmitting=false;
  // the ref flips immediately and blocks the second call.
  const sendLockRef = useRef(false);
  const closeTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const customPriceRef = useRef<HTMLInputElement>(null);
  const refocusPriceRef = useRef(false);
  // Bumped whenever the modal closes or switches product. A request started
  // under an older value belongs to a modal the user already left, so its
  // answer must not touch the one on screen now.
  const sessionRef = useRef(0);

  function clearCloseTimer() {
    if (closeTimerRef.current !== null) {
      clearTimeout(closeTimerRef.current);
      closeTimerRef.current = null;
    }
  }

  useEffect(() => {
    // Cleanup runs when the modal closes, the product changes or the
    // component unmounts, so a pending auto-close never fires on the
    // wrong product or an already closed modal.
    const resetSend = () => {
      sessionRef.current += 1;
      clearCloseTimer();
      sendLockRef.current = false;
      refocusPriceRef.current = false;
      setIsSold(false);
      setIsSubmitting(false);
    };

    if (isOpen) {
      // Quantity always defaults to 1 per sale, per spec.
      setQuantity(1);
      setShowCustomPrice(false);
      setCustomPrice("");
      setError(null);
      setSuccess(null);
      resetSend();
    }

    return resetSend;
  }, [isOpen, product?.id]);

  // A failed custom-price sale: once the field is enabled again, give it
  // focus back (disabling it during the request dropped focus).
  useEffect(() => {
    if (!isSubmitting && refocusPriceRef.current) {
      refocusPriceRef.current = false;
      customPriceRef.current?.focus();
    }
  }, [isSubmitting]);

  const isLocked = isSubmitting || isSold;

  // The product comes from the live list, so a refresh can lower its stock
  // while the modal is open. Pull the chosen quantity down with it, unless a
  // sale is in flight or already done (that quantity is what was sold).
  const stock = product?.quantity;
  useEffect(() => {
    if (stock === undefined || isLocked) return;
    setQuantity((current) => Math.min(current, Math.max(1, stock)));
  }, [stock, isLocked]);

  if (!product) return null;

  const outOfStock = product.quantity <= 0;
  const maxQuantity = product.quantity;

  function clampQuantity(value: number): number {
    if (Number.isNaN(value)) return 1;
    return Math.min(Math.max(1, Math.trunc(value)), Math.max(1, maxQuantity));
  }

  async function sell(customSalePrice?: number) {
    if (!product) return;
    if (sendLockRef.current) return;
    if (quantity < 1 || quantity > maxQuantity) {
      setError("Недостаточно товара на складе");
      return;
    }

    const session = sessionRef.current;
    sendLockRef.current = true;
    setError(null);
    setIsSubmitting(true);
    try {
      await saleService.create({
        items: [{ productId: product.id, quantity, customSalePrice }],
      });
      if (session !== sessionRef.current) {
        // The modal was closed (or moved to another product) while this
        // sale was in flight. The sale did happen, so refresh the list,
        // but leave the modal now on screen alone.
        onSold();
        return;
      }
      const unitPrice = customSalePrice ?? product.defaultSalePrice ?? undefined;
      setSuccess(unitPrice != null ? `Продано за ${formatMoney(unitPrice * quantity)}` : "Продано");
      // The lock stays on: the sale is done and the modal is about to close.
      setIsSold(true);
      onSold();
      clearCloseTimer();
      closeTimerRef.current = setTimeout(() => {
        closeTimerRef.current = null;
        onClose();
      }, 700);
    } catch (err) {
      if (session !== sessionRef.current) return;
      sendLockRef.current = false;
      setError(err instanceof ApiError ? err.message : "Не удалось выполнить продажу");
      // The price field was disabled during the request, which drops focus;
      // put it back so the price can be fixed and resent from the keyboard.
      refocusPriceRef.current = customSalePrice !== undefined;
    } finally {
      if (session === sessionRef.current) setIsSubmitting(false);
    }
  }

  function handleCustomSubmit() {
    if (sendLockRef.current) return;
    const value = Number(customPrice);
    if (customPrice.trim() === "" || Number.isNaN(value) || value < 0) {
      setError("Цена указана неверно");
      return;
    }
    void sell(value);
  }

  const customValue = Number(customPrice);
  const customTotal =
    customPrice.trim() !== "" && !Number.isNaN(customValue) && customValue >= 0 ? customValue * quantity : null;
  const total = showCustomPrice
    ? customTotal
    : product.defaultSalePrice != null
      ? product.defaultSalePrice * quantity
      : null;

  return (
    <Modal
      title={product.name}
      isOpen={isOpen}
      onClose={() => {
        // A sale in flight cannot be called back: closing now would hide
        // its outcome and let the same product be sold again on reopen.
        if (!isSubmitting) onClose();
      }}
      closeDisabled={isSubmitting}
      closeOnEsc={!isSubmitting}
      closeOnBackdrop={!isSubmitting && !showCustomPrice}
      widthClassName="sm:max-w-md"
    >
      <div className="flex flex-col gap-5">
        {error && <Alert variant="error">{error}</Alert>}
        {success && <Alert variant="success">{success}</Alert>}

        <div className="flex items-center gap-4">
          {product.imageUrl && <Thumb src={product.imageUrl} size="lg" />}
          <dl className="grid flex-1 grid-cols-2 gap-x-4 gap-y-1 text-sm">
            <dt className="text-muted">Остаток</dt>
            <dd className={`num text-right font-semibold ${outOfStock ? "text-danger" : "text-ink"}`}>
              {formatNumber(product.quantity)} шт.
            </dd>
            {product.defaultSalePrice != null && (
              <>
                <dt className="text-muted">Цена</dt>
                <dd className="num text-right font-semibold text-ink">{formatMoney(product.defaultSalePrice)}</dd>
              </>
            )}
          </dl>
        </div>

        {/* After a sale of the last units the refreshed stock is 0; keep the
            sold view instead of swapping to the out-of-stock notice. */}
        {outOfStock && !isSold ? (
          <Alert variant="warning">Товар закончился</Alert>
        ) : (
          <>
            <FormField label="Количество" htmlFor="sell-quantity">
              <QuantityStepper
                id="sell-quantity"
                value={quantity}
                min={1}
                max={maxQuantity}
                disabled={isLocked}
                onChange={(next) => setQuantity(clampQuantity(next))}
              />
            </FormField>

            {showCustomPrice && (
              <FormField label="Цена за единицу, сом" htmlFor="custom-price" required>
                <input
                  ref={customPriceRef}
                  id="custom-price"
                  type="number"
                  inputMode="decimal"
                  min="0"
                  step="0.01"
                  data-autofocus
                  autoFocus
                  value={customPrice}
                  disabled={isLocked}
                  onChange={(e) => setCustomPrice(e.target.value)}
                  onKeyDown={(e) => {
                    if (e.key === "Enter") {
                      e.preventDefault();
                      // Held-down Enter auto-repeats; never treat it as a new submit.
                      if (e.repeat || isLocked) return;
                      handleCustomSubmit();
                    }
                  }}
                  className={`${inputClass} num`}
                  placeholder="180"
                />
              </FormField>
            )}

            {total != null && (
              <div className="flex items-baseline justify-between gap-4 border-t border-rule pt-4">
                <span className="text-sm text-muted">Итого</span>
                <span className="num text-3xl font-semibold text-ink" aria-live="polite">
                  {formatMoney(total)}
                </span>
              </div>
            )}

            {!showCustomPrice ? (
              <div className="flex flex-col gap-2">
                {product.defaultSalePrice != null ? (
                  <Button isLoading={isSubmitting} disabled={isSold} onClick={() => sell(undefined)} className="w-full">
                    Продать за {formatMoney(product.defaultSalePrice * quantity)}
                  </Button>
                ) : (
                  // Product has no configured sale price - selling it must
                  // not force the seller to type one in.
                  <Button isLoading={isSubmitting} disabled={isSold} onClick={() => sell(undefined)} className="w-full">
                    Продано
                  </Button>
                )}
                <Button
                  variant="secondary"
                  disabled={isLocked}
                  onClick={() => setShowCustomPrice(true)}
                  className="w-full"
                >
                  Указать цену
                </Button>
              </div>
            ) : (
              <div className="flex flex-col gap-2">
                <Button isLoading={isSubmitting} disabled={isSold} onClick={handleCustomSubmit} className="w-full">
                  Продать
                </Button>
                <Button
                  variant="ghost"
                  disabled={isLocked}
                  onClick={() => setShowCustomPrice(false)}
                  className="w-full"
                >
                  Назад
                </Button>
              </div>
            )}
          </>
        )}

        {canEdit && onEdit && (
          <Button variant="ghost" size="sm" icon={Pencil} onClick={onEdit} disabled={isLocked} className="self-center">
            Изменить товар
          </Button>
        )}
      </div>
    </Modal>
  );
}
