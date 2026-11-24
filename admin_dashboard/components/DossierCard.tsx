"use client";

import { useState } from "react";
import type { Dossier } from "@/lib/types";
import StatusBadge from "./StatusBadge";
import RejectModal from "./RejectModal";

function formatDate(iso: string) {
  return new Date(iso).toLocaleDateString("fr-FR", {
    day: "2-digit",
    month: "short",
    year: "numeric",
  });
}

export default function DossierCard({
  dossier,
  onApprouver,
  onRejeter,
}: {
  dossier: Dossier;
  onApprouver: (id: string) => Promise<void>;
  onRejeter: (id: string, motif: string) => Promise<void>;
}) {
  const [showRejectModal, setShowRejectModal] = useState(false);
  const [approving, setApproving] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);

  // Une entreprise déjà validée n'a plus rien à approuver/rejeter — seule
  // une demande encore EN_ATTENTE peut être traitée.
  const actionnable = dossier.source === "demande" && dossier.statutValidation === "EN_ATTENTE";

  async function handleApprove() {
    setActionError(null);
    setApproving(true);
    try {
      await onApprouver(dossier.id);
    } catch (err) {
      setActionError(err instanceof Error ? err.message : "Une erreur est survenue.");
      setApproving(false);
    }
  }

  return (
    <div className="rounded-2xl border border-navy-100 bg-white p-5 shadow-sm">
      <div className="flex items-start justify-between gap-3">
        <div>
          <h3 className="text-base font-semibold text-navy-900">{dossier.nom}</h3>
          <p className="mt-0.5 text-sm text-navy-400">
            {dossier.source === "demande" ? "Dossier soumis le" : "Approuvée le"}{" "}
            {formatDate(dossier.dateCreation)}
          </p>
        </div>
        <StatusBadge statut={dossier.statutValidation} />
      </div>

      <dl className="mt-4 grid grid-cols-1 gap-x-4 gap-y-1.5 text-sm sm:grid-cols-2">
        {dossier.email && (
          <div className="flex gap-1.5">
            <dt className="text-navy-400">E-mail :</dt>
            <dd className="text-navy-700">{dossier.email}</dd>
          </div>
        )}
        {dossier.telephone && (
          <div className="flex gap-1.5">
            <dt className="text-navy-400">Téléphone :</dt>
            <dd className="text-navy-700">{dossier.telephone}</dd>
          </div>
        )}
        {dossier.adresse && (
          <div className="flex gap-1.5 sm:col-span-2">
            <dt className="text-navy-400">Adresse :</dt>
            <dd className="text-navy-700">{dossier.adresse}</dd>
          </div>
        )}
        {dossier.responsableNom && (
          <div className="flex gap-1.5 sm:col-span-2">
            <dt className="text-navy-400">Responsable :</dt>
            <dd className="text-navy-700">
              {dossier.responsablePrenom} {dossier.responsableNom}
              {dossier.responsableEmail ? ` — ${dossier.responsableEmail}` : ""}
              {dossier.responsableNumero ? ` — ${dossier.responsableNumero}` : ""}
            </dd>
          </div>
        )}
      </dl>

      <a
        href={dossier.documentJustificatifUrl}
        target="_blank"
        rel="noopener noreferrer"
        className="mt-3 inline-flex items-center gap-1.5 text-sm font-medium text-navy-600 underline decoration-navy-200 underline-offset-2 hover:text-amber-500"
      >
        Voir le document justificatif
        {dossier.documentJustificatifNom ? ` (${dossier.documentJustificatifNom})` : ""}
      </a>

      {dossier.statutValidation === "REJETEE" && dossier.motifRejet && (
        <div className="mt-3 rounded-lg border border-red-100 bg-red-50 px-3 py-2 text-sm text-red-700">
          Motif du rejet : {dossier.motifRejet}
        </div>
      )}

      {actionError && <p className="mt-3 text-sm text-red-600">{actionError}</p>}

      {actionnable && (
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
          entrepriseNom={dossier.nom}
          onCancel={() => setShowRejectModal(false)}
          onConfirm={async (motif) => {
            await onRejeter(dossier.id, motif);
            setShowRejectModal(false);
          }}
        />
      )}
    </div>
  );
}
