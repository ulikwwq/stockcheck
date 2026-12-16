import { useEffect, useRef, useState, type FormEvent } from "react";
import { Trash2 } from "lucide-react";
import { Modal } from "../../components/Modal";
import { FormField, inputClass } from "../../components/FormField";
import { Button } from "../../components/Button";
import { Alert } from "../../components/Alert";
import { useConfirm } from "../../components/ConfirmDialog";
import { productService } from "../../services/productService";
import { ApiError } from "../../services/apiClient";
import type { Product } from "../../types/product";
import { ProductPhotoField } from "./ProductPhotoField";

// Up to two decimal places, as the price inputs' step="0.01" promises.
const MONEY_PATTERN = /^\d+(\.\d{1,2})?$/;

interface ProductFormModalProps {
  isOpen: boolean;
  onClose: () => void;
  onSaved: () => void;
  product?: Product | null;
}

export function ProductFormModal({ isOpen, onClose, onSaved, product }: ProductFormModalProps) {
  const isEditing = !!product;
  const { confirm, confirmDialog } = useConfirm();

  const [name, setName] = useState("");
  const [quantity, setQuantity] = useState("0");
  const [purchasePrice, setPurchasePrice] = useState("");
  const [defaultSalePrice, setDefaultSalePrice] = useState("");
  const [photoFile, setPhotoFile] = useState<File | null>(null);
  const [currentImageUrl, setCurrentImageUrl] = useState<string | null>(null);

  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [isDeleting, setIsDeleting] = useState(false);
  const isBusy = isSubmitting || isDeleting;

  // A new product that was created while its photo failed to upload. A retry
  // must update that product, not create a second one.
  const createdIdRef = useRef<string | null>(null);

  useEffect(() => {
    if (!isOpen) return;
    setName(product?.name ?? "");
    setQuantity(product ? String(product.quantity) : "");
    setPurchasePrice(product?.purchasePrice != null ? String(product.purchasePrice) : "");
    setDefaultSalePrice(product?.defaultSalePrice != null ? String(product.defaultSalePrice) : "");
    setPhotoFile(null);
    setCurrentImageUrl(product?.imageUrl ?? null);
    setError(null);
    createdIdRef.current = null;
  }, [isOpen, product]);

  // Unsaved input: Escape and backdrop clicks must not throw it away.
  const isDirty =
    name !== (product?.name ?? "") ||
    quantity !== (product ? String(product.quantity) : "") ||
    purchasePrice !== (product?.purchasePrice != null ? String(product.purchasePrice) : "") ||
    defaultSalePrice !== (product?.defaultSalePrice != null ? String(product.defaultSalePrice) : "") ||
    photoFile !== null;

  function validate(): string | null {
    if (!name.trim()) return "Введите название товара";
    if (quantity.trim() === "" || !Number.isInteger(Number(quantity)) || Number(quantity) < 0) {
      return "Количество должно быть целым числом, не меньше нуля";
    }
    // The server keeps a price when the field is sent empty, so clearing an
    // existing price would silently do nothing: say so instead.
    if (product?.purchasePrice != null && purchasePrice.trim() === "") {
      return "Цену закупки нельзя удалить — укажите новое значение";
    }
    if (product?.defaultSalePrice != null && defaultSalePrice.trim() === "") {
      return "Цену продажи нельзя удалить — укажите новое значение";
    }
    if (purchasePrice.trim() !== "" && !MONEY_PATTERN.test(purchasePrice.trim())) {
      return "Цена закупки указана неверно: не больше двух знаков после запятой";
    }
    if (defaultSalePrice.trim() !== "" && !MONEY_PATTERN.test(defaultSalePrice.trim())) {
      return "Цена продажи указана неверно: не больше двух знаков после запятой";
    }
    return null;
  }

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    const validationError = validate();
    if (validationError) {
      setError(validationError);
      return;
    }

    setError(null);
    setIsSubmitting(true);
    try {
      const payload = {
        name: name.trim(),
        quantity: Number(quantity),
        purchasePrice: purchasePrice.trim() !== "" ? Number(purchasePrice) : undefined,
        defaultSalePrice: defaultSalePrice.trim() !== "" ? Number(defaultSalePrice) : undefined,
      };

      // A photo can only be uploaded to a product that already has an ID -
      // for a new product that means creating it first, then attaching the
      // staged photo as a second step. From the user's point of view this
      // is still a single "Сохранить" action.
      const targetId = product?.id ?? createdIdRef.current;
      let saved: Product;
      try {
        saved = targetId ? await productService.update(targetId, payload) : await productService.create(payload);
      } catch (err) {
        setError(err instanceof ApiError ? err.message : "Не удалось сохранить товар");
        return;
      }
      if (!product) createdIdRef.current = saved.id;

      if (photoFile) {
        try {
          await productService.uploadImage(saved.id, photoFile);
        } catch (err) {
          // The product itself is saved: show it in the list and say that
          // only the photo is missing, so a retry does not duplicate it.
          onSaved();
          const reason = err instanceof ApiError ? ` (${err.message})` : "";
          setError(`Товар сохранён, но фотография не загрузилась${reason}. Нажмите «Сохранить», чтобы повторить.`);
          return;
        }
      }

      onSaved();
      onClose();
    } finally {
      setIsSubmitting(false);
    }
  }

  async function handleDelete() {
    if (!product) return;
    const confirmed = await confirm({
      title: "Удалить товар?",
      message: `Товар «${product.name}» исчезнет из списка товаров. История продаж сохранится.`,
      confirmLabel: "Удалить товар",
      tone: "danger",
    });
    if (!confirmed) return;
    setIsDeleting(true);
    try {
      await productService.update(product.id, { active: false });
      onSaved();
      onClose();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Не удалось удалить товар");
    } finally {
      setIsDeleting(false);
    }
  }

  return (
    <>
      <Modal
        title={isEditing ? "Изменить товар" : "Добавить товар"}
        isOpen={isOpen}
        onClose={() => {
          if (!isBusy) onClose();
        }}
        closeDisabled={isBusy}
        closeOnEsc={!isDirty && !isBusy}
        closeOnBackdrop={!isDirty && !isBusy}
      >
        <form onSubmit={handleSubmit} className="flex flex-col gap-5">
          {error && <Alert variant="error">{error}</Alert>}

          <FormField label="Название товара" htmlFor="p-name" required>
            <input
              id="p-name"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              className={inputClass}
              placeholder="Кофе"
            />
          </FormField>

          <FormField label="Количество" htmlFor="p-qty" required hint="Сколько штук сейчас на складе">
            <input
              id="p-qty"
              type="number"
              inputMode="numeric"
              min="0"
              required
              value={quantity}
              onChange={(e) => setQuantity(e.target.value)}
              className={`${inputClass} num`}
              placeholder="20"
            />
          </FormField>

          <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 sm:gap-4">
            <FormField label="Цена закупки, сом" htmlFor="p-purchase">
              <input
                id="p-purchase"
                type="number"
                inputMode="decimal"
                min="0"
                step="0.01"
                value={purchasePrice}
                onChange={(e) => setPurchasePrice(e.target.value)}
                className={`${inputClass} num`}
                placeholder="150"
              />
            </FormField>
            <FormField label="Цена продажи, сом" htmlFor="p-sale">
              <input
                id="p-sale"
                type="number"
                inputMode="decimal"
                min="0"
                step="0.01"
                value={defaultSalePrice}
                onChange={(e) => setDefaultSalePrice(e.target.value)}
                className={`${inputClass} num`}
                placeholder="200"
              />
            </FormField>
          </div>

          <ProductPhotoField
            productId={product?.id}
            currentImageUrl={currentImageUrl}
            onFileSelected={setPhotoFile}
            onImageDeleted={() => {
              setCurrentImageUrl(null);
              onSaved();
            }}
          />

          <div className="mt-1 flex flex-col-reverse gap-2 border-t border-rule pt-5 sm:flex-row sm:items-center sm:justify-end">
            {isEditing && (
              <Button
                variant="danger-ghost"
                icon={Trash2}
                isLoading={isDeleting}
                disabled={isSubmitting}
                onClick={handleDelete}
                className="w-full sm:mr-auto sm:w-auto"
              >
                Удалить товар
              </Button>
            )}
            <Button variant="secondary" onClick={onClose} disabled={isBusy} className="w-full sm:w-auto">
              Отмена
            </Button>
            <Button type="submit" isLoading={isSubmitting} disabled={isDeleting} className="w-full sm:w-auto">
              Сохранить
            </Button>
          </div>
        </form>
      </Modal>
      {confirmDialog}
    </>
  );
}
