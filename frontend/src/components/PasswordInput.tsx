import { useState } from "react";
import { Eye, EyeOff } from "lucide-react";
import { inputClass } from "./FormField";

interface PasswordInputProps {
  id: string;
  value: string;
  onChange: (value: string) => void;
  autoComplete?: "current-password" | "new-password" | "off";
  placeholder?: string;
  minLength?: number;
  required?: boolean;
  disabled?: boolean;
}

/** Password field with a show/hide toggle. */
export function PasswordInput({
  id,
  value,
  onChange,
  autoComplete = "new-password",
  placeholder,
  minLength,
  required,
  disabled,
}: PasswordInputProps) {
  const [shown, setShown] = useState(false);
  const Icon = shown ? EyeOff : Eye;

  return (
    <div className="relative">
      <input
        id={id}
        type={shown ? "text" : "password"}
        value={value}
        onChange={(event) => onChange(event.target.value)}
        autoComplete={autoComplete}
        autoCapitalize="none"
        spellCheck={false}
        placeholder={placeholder}
        minLength={minLength}
        required={required}
        disabled={disabled}
        className={`${inputClass} pr-12`}
      />
      <button
        type="button"
        onClick={() => setShown((current) => !current)}
        aria-label={shown ? "Скрыть пароль" : "Показать пароль"}
        aria-pressed={shown}
        aria-controls={id}
        disabled={disabled}
        className="absolute inset-y-0 right-0 flex w-11 items-center justify-center rounded-r-control text-muted transition-colors duration-micro hover:text-ink disabled:opacity-50"
      >
        <Icon aria-hidden="true" className="h-[18px] w-[18px]" />
      </button>
    </div>
  );
}
