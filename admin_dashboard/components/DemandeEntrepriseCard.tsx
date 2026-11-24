"use client";

import { useState } from "react";
import type { DemandeEntreprise } from "@/lib/types";
import StatusBadge from "./StatusBadge";
import RejectModal from "./RejectModal";

function formatDate(iso: string) {
  return new Date(iso).toLocaleDateString("fr-FR", {
    day: "2-digit",
    month: "short",
    year: "numeric",
  });
}

export default function DemandeEntrepriseCard({
  demande,
  onApprouver,
  onRejeter,
}: {
  demande: DemandeEntreprise;
  onApprouver: (id: string) => Promise<void>;
  onRejeter: (id: string, motif: string) => Promise<void>;
}) {
  const [showRejectModal, setShowRejectModal] = useState(false);
  const [approving, setApproving] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);

  const enAttente = demande.statutValidation === "EN_ATTENTE";

  async function handleApprove() {
    setActionError(null);
    setApproving(true);
    try {
      await onApprouver(demande.id);
    } catch (err) {
      setActionError(err instanceof Error ? err.message : "Une erreur est survenue.");
      setApproving(false);
    }
  }

  return (
    <div className="rounded-2xl border border-navy-100 bg-white p-5 shadow-sm">
      <div className="flex items-start justify-between gap-3">
        <div>
          <h3 className="text-base font-semibold text-navy-900">{demande.nomEntreprise}</h3>
          <p className="mt-0.5 text-sm text-navy-400">
            Dossier soumis le {formatDate(demande.dateCreation)}
          </p>
        </div>
        <StatusBadge statut={demande.statutValidation} />
      </div>

      <dl className="mt-4 grid grid-cols-1 gap-x-4 gap-y-1.5 text-sm sm:grid-cols-2">
        {demande.contactEmail && (
          <div className="flex gap-1.5">
            <dt className="text-navy-400">E-mail :</dt>
            <dd className="text-navy-700">{demande.contactEmail}</dd>
          </div>
        )}
        {demande.telephone && (
          <div className="flex gap-1.5">
            <dt className="text-navy-400">Téléphone :</dt>
            <dd className="text-navy-700">{demande.telephone}</dd>
          </div>
        )}
        {demande.adresse && (
          <div className="flex gap-1.5 sm:col-span-2">
            <dt className="text-navy-400">Adresse :</dt>
            <dd className="text-navy-700">{demande.adresse}</dd>
          </div>
        )}
        <div className="flex gap-1.5 sm:col-span-2">
          <dt className="text-navy-400">Responsable :</dt>
          <dd className="text-navy-700">
            {demande.responsablePrenom} {demande.responsableNom} — {demande.responsableEmail}
            {demande.responsableNumero ? ` — ${demande.responsableNumero}` : ""}
          </dd>
        </div>
      </dl>

      <a
        href={demande.documentJustificatifUrl}
        target="_blank"
        rel="noopener noreferrer"
        className="mt-3 inline-flex items-center gap-1.5 text-sm font-medium text-navy-600 underline decoration-navy-200 underline-offset-2 hover:text-amber-500"
      >
        Voir le document justificatif
        {demande.documentJustificatifNom ? ` (${demande.documentJustificatifNom})` : ""}
      </a>

      {demande.statutValidation === "REJETEE" && demande.motifRejet && (
        <div className="mt-3 rounded-lg border border-red-100 bg-red-50 px-3 py-2 text-sm text-red-700">
          Motif du rejet : {demande.motifRejet}
        </div>
      )}

      {actionError && <p className="mt-3 text-sm text-red-600">{actionError}</p>}

      {enAttente && (
        <div className="mt-4 flex gap-2 border-t border-navy-50 pt-4">
          <button
            onClick={handleApprove}
            disabled={approving}
            className="flex-1 rounded-lg bg-emerald-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-emerald-700 disabled:cursor-not-allowed disabled:opacity-60"
          >
            {approving ? "Validation…" : "Approuver"}
          </button>
          <button
            onClick={() => setShowRejectModal(true)}
            disabled={approving}
            className="flex-1 rounded-lg border border-red-200 px-4 py-2 text-sm font-semibold text-red-600 transition hover:bg-red-50 disabled:opacity-60"
          >
            Rejeter
          </button>
        </div>
      )}

      {showRejectModal && (
        <RejectModal
          entrepriseNom={demande.nomEntreprise}
          onCancel={() => setShowRejectModal(false)}
          onConfirm={async (motif) => {
            await onRejeter(demande.id, motif);
            setShowRejectModal(false);
          }}
        />
      )}
    </div>
  );
}
