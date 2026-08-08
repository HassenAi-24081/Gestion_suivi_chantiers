import type { StatutValidationEntreprise } from "@/lib/types";

export type StatutFilter = StatutValidationEntreprise | "TOUTES";

const TABS: { key: StatutFilter; label: string }[] = [
  { key: "EN_ATTENTE", label: "En attente" },
  { key: "VALIDEE", label: "Validées" },
  { key: "REJETEE", label: "Rejetées" },
  { key: "TOUTES", label: "Toutes" },
];

export default function StatusTabs({
  active,
  onChange,
  counts,
}: {
  active: StatutFilter;
  onChange: (statut: StatutFilter) => void;
  counts?: Partial<Record<StatutFilter, number>>;
}) {
  return (
    <div className="flex flex-wrap gap-1.5 rounded-xl bg-navy-100/60 p-1">
      {TABS.map((tab) => {
        const isActive = tab.key === active;
        const count = counts?.[tab.key];
        return (
          <button
            key={tab.key}
            onClick={() => onChange(tab.key)}
            className={`flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-sm font-medium transition ${
              isActive ? "bg-white text-navy-900 shadow-sm" : "text-navy-500 hover:text-navy-700"
            }`}
          >
            {tab.label}
            {typeof count === "number" && (
              <span
                className={`rounded-full px-1.5 py-0.5 text-xs ${
                  isActive ? "bg-navy-100 text-navy-600" : "bg-white/60 text-navy-500"
                }`}
              >
                {count}
              </span>
            )}
          </button>
        );
      })}
    </div>
  );
}
