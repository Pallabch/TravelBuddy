export function PlusButton({ label, onClick }: { label: string; onClick: () => void }) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={label}
      className="group relative grid size-11 shrink-0 place-items-center rounded-full bg-stamp text-white shadow-sm hover:bg-stamp-strong"
    >
      <span className="pointer-events-none absolute right-0 bottom-full mb-2 rounded-full bg-stamp px-3 py-2 text-sm font-medium whitespace-nowrap text-white opacity-0 shadow-sm transition-opacity duration-200 group-hover:opacity-100 group-focus-visible:opacity-100">
        {label}
      </span>
      <svg viewBox="0 0 20 20" aria-hidden="true" className="size-5">
        <path d="M10 4.5v11M4.5 10h11" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
      </svg>
    </button>
  );
}
