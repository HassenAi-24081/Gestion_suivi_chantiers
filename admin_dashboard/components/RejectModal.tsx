"use client";

import { useState } from "react";

export default function RejectModal({
  entrepriseNom,
  onCancel,
  onConfirm,
}: {
  entrepriseNom: string;
  onCancel: () => void;
  onConfirm: (motif: string) => Promise<void>;
}) {
  const [motif, setMotif] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleConfirm() {
    if (!motif.trim()) {
      setError("Le motif de rejet est obligatoire.");
      return;
    }
    setError(null);
    setSubmitting(true);
    try {
      await onConfirm(motif.trim());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Une erreur est survenue.");
      setSubmitting(false);
    }
  }

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-navy-900/50 px-4">
      <div className="w-full max-w-md rounded-2xl bg-white p-6 shadow-xl">
        <h2 className="text-base font-semibold text-navy-900">Rejeter « {entrepriseNom} »</h2>
        <p className="mt-1 text-sm text-navy-500">
          Indiquez le motif du rejet. Il sera visible par l&apos;entreprise.
        </p>

        <textarea
          autoFocus
          rows={4}
          value={motif}
          onChange={(e) => setMotif(e.target.value)}
          placeholder="Ex. : document justificatif illisible, informations incomplètes…"
          className="mt-4 w-full resize-none rounded-lg border border-navy-200 px-3 py-2 text-sm text-navy-900 outline-none focus:border-amber-400 focus:ring-1 focus:ring-amber-400"
        />

        {error && <p className="mt-2 text-sm text-red-600">{error}</p>}

        <div className="mt-5 flex justify-end gap-2">
          <button
            onClick={onCancel}
            disabled={submitting}
            className="rounded-lg border border-navy-200 px-4 py-2 text-sm font-medium text-navy-600 transition hover:bg-navy-50 disabled:opacity-60"
          >
            Annuler
          </button>
          <button
            onClick={handleConfirm}
            disabled={submitting}
            className="rounded-lg bg-red-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-red-700 disabled:cursor-not-allowed disabled:opacity-60"
          >
            {submitting ? "Rejet en cours…" : "Confirmer le rejet"}
          </button>
        </div>
      </div>
    </div>
  );
}
