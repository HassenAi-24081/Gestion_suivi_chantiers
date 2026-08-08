"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import { useAuth } from "@/lib/auth";
import * as api from "@/lib/api";
import type { DemandeEntreprise } from "@/lib/types";
import StatusTabs, { type StatutFilter } from "@/components/StatusTabs";
import DemandeEntrepriseCard from "@/components/DemandeEntrepriseCard";

export default function DashboardPage() {
  const { session } = useAuth();
  const [demandes, setDemandes] = useState<DemandeEntreprise[]>([]);
  const [filter, setFilter] = useState<StatutFilter>("EN_ATTENTE");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    if (!session) return;
    setLoading(true);
    setError(null);
    try {
      const data = await api.listerDemandesEntreprise(session.token);
      setDemandes(data);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Impossible de charger les demandes.");
    } finally {
      setLoading(false);
    }
  }, [session]);

  useEffect(() => {
    load();
  }, [load]);

  const counts = useMemo(() => {
    return {
      EN_ATTENTE: demandes.filter((d) => d.statutValidation === "EN_ATTENTE").length,
      VALIDEE: demandes.filter((d) => d.statutValidation === "VALIDEE").length,
      REJETEE: demandes.filter((d) => d.statutValidation === "REJETEE").length,
      TOUTES: demandes.length,
    };
  }, [demandes]);

  const visible = useMemo(() => {
    if (filter === "TOUTES") return demandes;
    return demandes.filter((d) => d.statutValidation === filter);
  }, [demandes, filter]);

  // L'approbation crée l'Entreprise correspondante et supprime la demande
  // côté backend (voir DemandeEntrepriseService#approuver) : la demande ne
  // fait donc plus partie de la liste une fois traitée. Le rejet, lui,
  // conserve la demande avec son nouveau statut. On recharge la liste
  // depuis le serveur dans les deux cas plutôt que de patcher l'état local,
  // pour rester fidèle à ce que le backend a réellement persisté.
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
          {visible.map((demande) => (
            <DemandeEntrepriseCard
              key={demande.id}
              demande={demande}
              onApprouver={handleApprouver}
              onRejeter={handleRejeter}
            />
          ))}
        </div>
      )}
    </div>
  );
}
