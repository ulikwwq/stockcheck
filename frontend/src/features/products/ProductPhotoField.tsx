import { useEffect, useRef, useState } from "react";
import { Camera, ImageOff, ImagePlus, Trash2, Undo2 } from "lucide-react";
import { Button } from "../../components/Button";
import { Alert } from "../../components/Alert";
import { useConfirm } from "../../components/ConfirmDialog";
import { productService } from "../../services/productService";
import { ApiError } from "../../services/apiClient";

const MAX_BYTES = 8 * 1024 * 1024; // keep in sync with backend ProductImageService
const ALLOWED_TYPES = ["image/jpeg", "image/png", "image/webp"];

interface ProductPhotoFieldProps {
  /** Existing product id, if editing. Undefined while creating a new product. */
  productId?: string;
  /** Current signed image URL from the backend, if the product already has a photo. */
  currentImageUrl: string | null;
  /** Called with the picked File so the parent can upload it after save. */
  onFileSelected: (file: File | null) => void;
  /** Called after an immediate delete succeeds, so the parent can refresh its data. */
  onImageDeleted?: () => void;
}

export function ProductPhotoField({
  productId,
  currentImageUrl,
  onFileSelected,
  onImageDeleted,
}: ProductPhotoFieldProps) {
  const [stagedFile, setStagedFile] = useState<File | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [isDeleting, setIsDeleting] = useState(false);
  const { confirm, confirmDialog } = useConfirm();

  const galleryInputRef = useRef<HTMLInputElement>(null);
  const cameraInputRef = useRef<HTMLInputElement>(null);

  // Local object URL for a staged (not-yet-uploaded) file - revoke it
  // whenever it changes or the component unmounts, to avoid leaking memory.
  useEffect(() => {
    if (!stagedFile) {
      setPreviewUrl(null);
      return;
    }
    const url = URL.createObjectURL(stagedFile);
    setPreviewUrl(url);
    return () => URL.revokeObjectURL(url);
  }, [stagedFile]);

  function validateAndStage(file: File | undefined) {
    if (!file) return;
    setError(null);

    if (!ALLOWED_TYPES.includes(file.type)) {
      setError("Поддерживаются только изображения формата JPEG, PNG или WebP");
      return;
    }
    if (file.size > MAX_BYTES) {
      setError("Размер изображения не должен превышать 8 МБ");
      return;
    }

    setStagedFile(file);
    onFileSelected(file);
  }

  async function handleDeleteExisting() {
    if (!productId) return;
    const confirmed = await confirm({
      title: "Удалить фотографию товара?",
      message: "Фотография будет удалена сразу, не дожидаясь сохранения товара.",
      confirmLabel: "Удалить фото",
      tone: "danger",
    });
    if (!confirmed) return;

    setError(null);
    setIsDeleting(true);
    try {
      await productService.deleteImage(productId);
      onImageDeleted?.();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Не удалось удалить фотографию");
    } finally {
      setIsDeleting(false);
    }
  }

  function clearStaged() {
    setStagedFile(null);
    onFileSelected(null);
    if (galleryInputRef.current) galleryInputRef.current.value = "";
    if (cameraInputRef.current) cameraInputRef.current.value = "";
  }

  const displayUrl = previewUrl ?? currentImageUrl;

  return (
    <div className="flex flex-col gap-2">
      <span className="text-sm font-medium text-ink-2">Фотография</span>

      {error && <Alert variant="error">{error}</Alert>}

      <div className="flex items-start gap-4">
        {displayUrl ? (
          <img
            src={displayUrl}
            alt={stagedFile ? "Выбранная фотография" : "Фотография товара"}
            className="h-24 w-24 shrink-0 rounded-control border border-rule object-cover"
          />
        ) : (
          <div className="flex h-24 w-24 shrink-0 flex-col items-center justify-center gap-1 rounded-control border border-dashed border-rule-strong bg-surface-2 text-xs text-muted">
            <ImageOff aria-hidden="true" className="h-5 w-5" strokeWidth={1.6} />
            Нет фото
          </div>
        )}

        <div className="flex min-w-0 flex-1 flex-col gap-2">
          <div className="flex flex-wrap gap-2">
            <Button
              variant="secondary"
              size="sm"
              icon={ImagePlus}
              onClick={() => galleryInputRef.current?.click()}
            >
              Выбрать из галереи
            </Button>
            <Button
              variant="secondary"
              size="sm"
              icon={Camera}
              onClick={() => cameraInputRef.current?.click()}
            >
              Сделать фото
            </Button>
          </div>

          <p className="text-xs text-muted">
            {stagedFile ? `Выбрано: ${stagedFile.name}. Загрузится при сохранении.` : "JPEG, PNG или WebP, до 8 МБ"}
          </p>

          {(stagedFile || (currentImageUrl && productId)) && (
            <div className="flex flex-wrap gap-1">
              {stagedFile && (
                <Button variant="ghost" size="sm" icon={Undo2} onClick={clearStaged} className="-ml-2">
                  Отменить выбор
                </Button>
              )}
              {!stagedFile && currentImageUrl && productId && (
                <Button
                  variant="danger-ghost"
                  size="sm"
                  icon={Trash2}
                  isLoading={isDeleting}
                  onClick={handleDeleteExisting}
                  className="-ml-2"
                >
                  {isDeleting ? "Удаление…" : "Удалить фотографию"}
                </Button>
              )}
            </div>
          )}
        </div>
      </div>

      {/* Plain gallery/file picker - works identically on desktop and mobile. */}
      <input
        ref={galleryInputRef}
        type="file"
        accept="image/jpeg,image/png,image/webp"
        className="hidden"
        onChange={(e) => validateAndStage(e.target.files?.[0])}
      />
      {/* capture="environment" opens the rear camera on mobile browsers that
          support it; browsers that don't (most desktops) simply fall back
          to the normal file picker, which is the graceful degradation the
          spec asks for. */}
      <input
        ref={cameraInputRef}
        type="file"
        accept="image/jpeg,image/png,image/webp"
        capture="environment"
        className="hidden"
        onChange={(e) => validateAndStage(e.target.files?.[0])}
      />

      {confirmDialog}
    </div>
  );
}
