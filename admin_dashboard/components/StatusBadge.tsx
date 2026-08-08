import type { StatutValidationEntreprise } from "@/lib/types";

const STYLES: Record<StatutValidationEntreprise, string> = {
  EN_ATTENTE: "bg-amber-100 text-amber-700 border-amber-200",
  VALIDEE: "bg-emerald-100 text-emerald-700 border-emerald-200",
  REJETEE: "bg-red-100 text-red-700 border-red-200",
};

const LABELS: Record<StatutValidationEntreprise, string> = {
  EN_ATTENTE: "En attente",
  VALIDEE: "Validée",
  REJETEE: "Rejetée",
};

export default function StatusBadge({ statut }: { statut: StatutValidationEntreprise }) {
  return (
    <span
      className={`inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-medium ${STYLES[statut]}`}
    >
      {LABELS[statut]}
    </span>
  );
}
