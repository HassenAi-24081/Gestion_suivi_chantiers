"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import { useAuth } from "@/lib/auth";
import * as api from "@/lib/api";
import { demandeToDossier, entrepriseToDossier, type Dossier } from "@/lib/types";
import StatusTabs, { type StatutFilter } from "@/components/StatusTabs";
import DossierCard from "@/components/DossierCard";

export default function DashboardPage() {
  const { session } = useAuth();
  const [dossiers, setDossiers] = useState<Dossier[]>([]);
  const [filter, setFilter] = useState<StatutFilter>("EN_ATTENTE");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Deux sources distinctes côté backend doivent être combinées pour que le
  // dashboard montre les trois statuts :
  //  - les demandes (EN_ATTENTE et REJETEE restent en base, voir
  //    DemandeEntrepriseService) ;
  //  - les entreprises déjà VALIDEE : une demande approuvée est supprimée et
  //    remplacée par un enregistrement Entreprise, donc "Validées" ne peut
  //    provenir que de /admin/entreprises, jamais de /admin/demandes-entreprise.
  const load = useCallback(async () => {
    if (!session) return;
    setLoading(true);
    setError(null);
    try {
      const [demandes, entreprisesValidees] = await Promise.all([
        api.listerDemandesEntreprise(session.token),
        api.listerEntreprises(session.token, "VALIDEE"),
      ]);
      setDossiers([
        ...demandes.map(demandeToDossier),
        ...entreprisesValidees.map(entrepriseToDossier),
      ]);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Impossible de charger les dossiers.");
    } finally {
      setLoading(false);
    }
  }, [session]);

  useEffect(() => {
    load();
  }, [load]);

  const counts = useMemo(() => {
    return {
      EN_ATTENTE: dossiers.filter((d) => d.statutValidation === "EN_ATTENTE").length,
      VALIDEE: dossiers.filter((d) => d.statutValidation === "VALIDEE").length,
      REJETEE: dossiers.filter((d) => d.statutValidation === "REJETEE").length,
      TOUTES: dossiers.length,
    };
  }, [dossiers]);

  const visible = useMemo(() => {
    if (filter === "TOUTES") return dossiers;
    return dossiers.filter((d) => d.statutValidation === filter);
  }, [dossiers, filter]);

  async function handleApprouver(id: string) {
    if (!session) return;
    await api.approuverDemandeEntreprise(session.token, id, session.utilisateur.id);
    await load();
  }

  async function handleRejeter(id: string, motif: string) {
    if (!session) return;
    await api.rejeterDemandeEntreprise(session.token, id, session.utilisateur.id, motif);
    await load();
  }

  return (
    <div>
      <div className="mb-6 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h1 className="text-lg font-semibold text-navy-900">Demandes d&apos;entreprises</h1>
          <p className="mt-0.5 text-sm text-navy-400">
            Approuvez ou rejetez les dossiers d&apos;inscription des entreprises.
          </p>
        </div>
        <StatusTabs active={filter} onChange={setFilter} counts={counts} />
      </div>

      {error && (
        <div className="mb-4 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
          {error}{" "}
          <button onClick={load} className="font-medium underline">
            Réessayer
          </button>
        </div>
      )}

      {loading ? (
        <p className="py-12 text-center text-sm text-navy-400">Chargement des dossiers…</p>
      ) : visible.length === 0 ? (
        <div className="rounded-2xl border border-dashed border-navy-200 bg-white py-16 text-center">
          <p className="text-sm text-navy-400">Aucun dossier dans cette catégorie.</p>
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          {visible.map((dossier) => (
            <DossierCard
              key={`${dossier.source}-${dossier.id}`}
              dossier={dossier}
              onApprouver={handleApprouver}
              onRejeter={handleRejeter}
            />
          ))}
        </div>
      )}
    </div>
  );
}
