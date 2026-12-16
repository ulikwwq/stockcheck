import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { Button } from "../../components/Button";

const STORAGE_KEY = "stockcheck_onboarding_completed";

const slides = [
  {
    title: "Управляйте товарами легко",
    description:
      "Добавляйте товары, контролируйте остатки и управляйте складом в одном удобном месте.",
    illustration: "inventory",
  },
  {
    title: "Контролируйте продажи",
    description:
      "Отслеживайте продажи и историю операций, чтобы всегда понимать, что происходит в вашем бизнесе.",
    illustration: "sales",
  },
  {
    title: "Вся команда под контролем",
    description:
      "Добавляйте сотрудников, управляйте продавцами и организуйте работу бизнеса.",
    illustration: "team",
  },
];

function BrandLogo() {
  return (
    <div className="flex items-center gap-3">
      <img src="/logo.png" alt="" className="h-10 w-10 rounded-inner" />
      <span className="text-lg font-semibold text-ink">StockCheck</span>
    </div>
  );
}

function Illustration({ type }: { type: string }) {
  return (
    <div
      aria-hidden="true"
      className="flex aspect-[4/3] w-full items-center justify-center rounded-sheet border border-rule bg-surface-2"
    >
      {type === "inventory" && (
        <svg viewBox="0 0 280 220" className="w-4/5 max-w-[320px]">
          <rect x="40" y="40" width="200" height="140" rx="14" className="fill-surface stroke-rule" strokeWidth="1.5" />
          <rect x="60" y="60" width="56" height="52" rx="8" className="fill-accent-soft" />
          <path d="M88 69 107 79v22l-19 10-19-10V79l19-10Z" className="fill-accent" />
          <path d="M88 69v42M69 79l19 10 19-10" className="stroke-surface" strokeWidth="2" fill="none" />
          <rect x="130" y="66" width="80" height="9" rx="4.5" className="fill-rule-strong" />
          <rect x="130" y="84" width="52" height="7" rx="3.5" className="fill-rule" />
          <rect x="60" y="128" width="150" height="8" rx="4" className="fill-rule" />
          <rect x="60" y="146" width="100" height="8" rx="4" className="fill-rule" />
          <circle cx="214" cy="168" r="22" className="fill-success" />
          <path d="m203 168 7 7 15-16" className="stroke-surface" strokeWidth="4" fill="none" strokeLinecap="round" strokeLinejoin="round" />
        </svg>
      )}

      {type === "sales" && (
        <svg viewBox="0 0 280 220" className="w-4/5 max-w-[320px]">
          <rect x="40" y="34" width="200" height="152" rx="14" className="fill-surface stroke-rule" strokeWidth="1.5" />
          <rect x="60" y="54" width="86" height="9" rx="4.5" className="fill-rule-strong" />
          <rect x="60" y="72" width="52" height="7" rx="3.5" className="fill-rule" />
          <path d="M60 160h160" className="stroke-rule" strokeWidth="2" />
          <path
            d="M64 148 100 118l28 16 46-52 34 20"
            fill="none"
            className="stroke-accent"
            strokeWidth="5"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
          <circle cx="174" cy="82" r="6" className="fill-accent" />
          <circle cx="208" cy="102" r="6" className="fill-accent" />
        </svg>
      )}

      {type === "team" && (
        <svg viewBox="0 0 280 220" className="w-4/5 max-w-[320px]">
          <rect x="40" y="40" width="200" height="140" rx="14" className="fill-surface stroke-rule" strokeWidth="1.5" />
          <circle cx="140" cy="88" r="24" className="fill-accent-soft" />
          <circle cx="140" cy="81" r="9" className="fill-accent" />
          <path d="M121 109c2-13 9-19 19-19s17 6 19 19" className="fill-accent" />
          <circle cx="88" cy="108" r="17" className="fill-surface-2" />
          <circle cx="88" cy="103" r="6" className="fill-muted" />
          <path d="M75 123c2-9 7-13 13-13s11 4 13 13" className="fill-muted" />
          <circle cx="192" cy="108" r="17" className="fill-surface-2" />
          <circle cx="192" cy="103" r="6" className="fill-muted" />
          <path d="M179 123c2-9 7-13 13-13s11 4 13 13" className="fill-muted" />
          <rect x="88" y="146" width="104" height="8" rx="4" className="fill-rule" />
        </svg>
      )}
    </div>
  );
}

export function StartupExperience({ children }: { children: ReactNode }) {
  const [screen, setScreen] = useState<"splash" | "onboarding" | "app">("splash");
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
      <main className="flex min-h-dvh items-center justify-center bg-night px-6">
        <div className="animate-fade-in flex flex-col items-center gap-5 text-center">
          <img src="/logo.png" alt="" className="h-20 w-20 rounded-card" />
          <div>
            <h1 className="text-3xl font-semibold text-ink-on">StockCheck</h1>
            <p className="mt-2 text-sm text-ink-on-muted">Управляйте бизнесом проще</p>
          </div>
          <div
            role="progressbar"
            aria-label="Загрузка приложения"
            className="mt-3 h-1 w-28 overflow-hidden rounded-full bg-night-2"
          >
            <div className="h-full w-1/2 animate-pulse rounded-full bg-accent" />
          </div>
        </div>
      </main>
    );
  }

  const slide = slides[currentSlide];
  const isLastSlide = currentSlide === slides.length - 1;

  return (
    <main className="flex min-h-dvh flex-col bg-surface px-5 py-6 sm:px-10 lg:py-10">
      <header className="mx-auto flex w-full max-w-content items-center justify-between">
        <BrandLogo />
        <Button variant="ghost" size="sm" onClick={finishOnboarding}>
          Пропустить
        </Button>
      </header>

      <section
        aria-roledescription="слайд"
        aria-label={`${currentSlide + 1} из ${slides.length}`}
        className="mx-auto grid w-full max-w-content flex-1 items-center gap-10 py-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,1fr)] lg:gap-16"
      >
        <div key={currentSlide} className="animate-fade-in text-center lg:text-left">
          <p className="num mb-4 text-sm font-medium text-accent">
            Шаг {currentSlide + 1} из {slides.length}
          </p>
          <h2 className="text-3xl font-semibold text-ink lg:text-4xl">{slide.title}</h2>
          <p className="mx-auto mt-4 max-w-md text-base leading-7 text-ink-2 lg:mx-0 lg:text-lg lg:leading-8">
            {slide.description}
          </p>
        </div>

        <div className="mx-auto w-full max-w-md lg:max-w-none">
          <Illustration type={slide.illustration} />
        </div>
      </section>

      <footer className="mx-auto flex w-full max-w-content items-center justify-between gap-4">
        <div className="flex items-center gap-2" aria-hidden="true">
          {slides.map((_, index) => (
            <span
              key={index}
              className={`h-1.5 rounded-full transition-colors duration-short ${
                index === currentSlide ? "w-8 bg-accent" : "w-4 bg-rule"
              }`}
            />
          ))}
        </div>

        <Button
          onClick={() => (isLastSlide ? finishOnboarding() : setCurrentSlide((current) => current + 1))}
          className="min-w-[9rem]"
        >
          {isLastSlide ? "Начать работу" : "Далее"}
        </Button>
      </footer>
    </main>
  );
}
