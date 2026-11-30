import { useEffect, useState } from "react";
import type { ReactNode } from "react";

const STORAGE_KEY = "stockcheck_onboarding_completed";

const slides = [
  {
    eyebrow: "INVENTORY MANAGEMENT",
    title: "Управляйте товарами легко",
    description:
      "Добавляйте товары, контролируйте остатки и управляйте складом в одном удобном месте.",
    illustration: "inventory",
  },
  {
    eyebrow: "SALES CONTROL",
    title: "Контролируйте продажи",
    description:
      "Отслеживайте продажи и историю операций, чтобы всегда понимать, что происходит в вашем бизнесе.",
    illustration: "sales",
  },
  {
    eyebrow: "TEAM MANAGEMENT",
    title: "Вся команда под контролем",
    description:
      "Добавляйте сотрудников, управляйте продавцами и организуйте работу бизнеса.",
    illustration: "team",
  },
];

function BrandLogo() {
  return (
    <div className="flex items-center gap-3">
      <img src="/logo.png" alt="StockCheck" className="h-11 w-11" />
      <span className="text-xl font-bold tracking-tight text-slate-900">
        StockCheck
      </span>
    </div>
  );
}

function Illustration({ type }: { type: string }) {
  return (
    <div className="relative mx-auto flex h-64 w-full max-w-sm items-center justify-center overflow-hidden rounded-3xl bg-slate-100">
      <div className="absolute h-48 w-48 rounded-full bg-emerald-100" />

      {type === "inventory" && (
        <svg viewBox="0 0 280 220" className="relative z-10 w-64">
          <rect x="49" y="48" width="182" height="132" rx="15" fill="white" />
          <rect x="68" y="66" width="60" height="54" rx="8" fill="#DCFCE7" />
          <path d="M98 75 119 86v24l-21 11-21-11V86l21-11Z" fill="#16A34A" />
          <path d="M98 75v46M77 86l21 11 21-11" stroke="white" strokeWidth="2" fill="none" />
          <rect x="143" y="70" width="68" height="9" rx="4" fill="#CBD5E1" />
          <rect x="143" y="89" width="48" height="7" rx="3" fill="#E2E8F0" />
          <rect x="68" y="137" width="143" height="8" rx="4" fill="#E2E8F0" />
          <rect x="68" y="153" width="95" height="8" rx="4" fill="#E2E8F0" />
          <circle cx="210" cy="164" r="24" fill="#16A34A" />
          <path d="m198 164 8 8 16-18" stroke="white" strokeWidth="4" fill="none" strokeLinecap="round" strokeLinejoin="round" />
        </svg>
      )}

      {type === "sales" && (
        <svg viewBox="0 0 280 220" className="relative z-10 w-64">
          <rect x="45" y="35" width="190" height="150" rx="15" fill="white" />
          <rect x="65" y="55" width="85" height="8" rx="4" fill="#CBD5E1" />
          <rect x="65" y="75" width="50" height="7" rx="3" fill="#E2E8F0" />
          <path d="M68 150 105 119l28 17 48-55 30 20" fill="none" stroke="#16A34A" strokeWidth="5" strokeLinecap="round" strokeLinejoin="round" />
          <path d="M68 160h145" stroke="#E2E8F0" strokeWidth="3" />
          <circle cx="181" cy="81" r="6" fill="#16A34A" />
          <circle cx="210" cy="101" r="6" fill="#16A34A" />
        </svg>
      )}

      {type === "team" && (
        <svg viewBox="0 0 280 220" className="relative z-10 w-64">
          <rect x="43" y="42" width="194" height="138" rx="16" fill="white" />
          <circle cx="140" cy="88" r="24" fill="#BBF7D0" />
          <circle cx="140" cy="81" r="9" fill="#15803D" />
          <path d="M121 109c2-13 9-19 19-19s17 6 19 19" fill="#15803D" />
          <circle cx="88" cy="108" r="17" fill="#DCFCE7" />
          <circle cx="88" cy="103" r="6" fill="#16A34A" />
          <path d="M75 123c2-9 7-13 13-13s11 4 13 13" fill="#16A34A" />
          <circle cx="192" cy="108" r="17" fill="#DCFCE7" />
          <circle cx="192" cy="103" r="6" fill="#16A34A" />
          <path d="M179 123c2-9 7-13 13-13s11 4 13 13" fill="#16A34A" />
          <rect x="88" y="145" width="104" height="8" rx="4" fill="#E2E8F0" />
        </svg>
      )}
    </div>
  );
}

export function StartupExperience({ children }: { children: ReactNode }) {
  const [screen, setScreen] = useState<"splash" | "onboarding" | "app">(
    "splash",
  );
  const [currentSlide, setCurrentSlide] = useState(0);

  useEffect(() => {
    const timer = window.setTimeout(() => {
      const completed = localStorage.getItem(STORAGE_KEY) === "true";
      setScreen(completed ? "app" : "onboarding");
    }, 1200);

    return () => window.clearTimeout(timer);
  }, []);

  function finishOnboarding() {
    localStorage.setItem(STORAGE_KEY, "true");
    setScreen("app");
  }

  if (screen === "app") {
    return <>{children}</>;
  }

  if (screen === "splash") {
    return (
      <main className="flex min-h-screen items-center justify-center bg-slate-950">
        <div className="flex flex-col items-center gap-5">
          <img
            src="/logo.png"
            alt="StockCheck"
            className="h-24 w-24"
          />
          <h1 className="text-3xl font-bold tracking-tight text-white">
            StockCheck
          </h1>
          <p className="text-sm text-slate-400">
            Управляйте бизнесом проще
          </p>
          <div className="mt-4 h-1 w-28 overflow-hidden rounded-full bg-slate-800">
            <div className="h-full w-1/2 animate-pulse rounded-full bg-emerald-500" />
          </div>
        </div>
      </main>
    );
  }

  const slide = slides[currentSlide];
  const isLastSlide = currentSlide === slides.length - 1;

  return (
    <main className="flex min-h-screen flex-col bg-white px-5 py-6 sm:px-10">
      <header className="mx-auto flex w-full max-w-5xl items-center justify-between">
        <BrandLogo />
        <button
          type="button"
          onClick={finishOnboarding}
          className="rounded-lg px-4 py-2 text-sm font-medium text-slate-500 hover:bg-slate-100 hover:text-slate-900"
        >
          Пропустить
        </button>
      </header>

      <section className="mx-auto flex w-full max-w-5xl flex-1 flex-col items-center justify-center py-10">
        <div className="w-full max-w-xl text-center">
          <p className="mb-4 text-xs font-bold tracking-[0.2em] text-emerald-600">
            {slide.eyebrow}
          </p>

          <h2 className="text-3xl font-bold tracking-tight text-slate-900 sm:text-5xl">
            {slide.title}
          </h2>

          <p className="mx-auto mt-5 max-w-lg text-base leading-7 text-slate-500 sm:text-lg">
            {slide.description}
          </p>
        </div>

        <div className="mt-10 w-full max-w-sm">
          <Illustration type={slide.illustration} />
        </div>
      </section>

      <footer className="mx-auto flex w-full max-w-5xl items-center justify-between gap-4">
        <div className="flex items-center gap-2">
          {slides.map((_, index) => (
            <span
              key={index}
              className={`h-2 rounded-full transition-all ${
                index === currentSlide
                  ? "w-8 bg-emerald-600"
                  : "w-2 bg-slate-200"
              }`}
            />
          ))}
        </div>

        <button
          type="button"
          onClick={() =>
            isLastSlide
              ? finishOnboarding()
              : setCurrentSlide((current) => current + 1)
          }
          className="rounded-xl bg-emerald-600 px-7 py-3.5 text-sm font-semibold text-white shadow-lg shadow-emerald-600/20 transition hover:bg-emerald-700"
        >
          {isLastSlide ? "Начать работу" : "Далее"}
        </button>
      </footer>
    </main>
  );
}
