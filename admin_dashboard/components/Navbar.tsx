"use client";

import { useAuth } from "@/lib/auth";

export default function Navbar() {
  const { session, logout } = useAuth();

  return (
    <header className="border-b border-navy-100 bg-white">
      <div className="mx-auto flex max-w-5xl items-center justify-between px-4 py-3 sm:px-6">
        <div className="flex items-center gap-2.5">
          <div className="flex h-9 w-9 items-center justify-center rounded-lg bg-navy-600 text-sm font-bold text-white">
            BT
          </div>
          <div>
            <p className="text-sm font-semibold leading-tight text-navy-900">BuildTrack Admin</p>
            <p className="text-xs leading-tight text-navy-400">Validation des entreprises</p>
          </div>
        </div>

        <div className="flex items-center gap-4">
          {session && (
            <span className="hidden text-sm text-navy-500 sm:inline">
              {session.utilisateur.prenom} {session.utilisateur.nom}
            </span>
          )}
          <button
            onClick={logout}
            className="rounded-lg border border-navy-200 px-3 py-1.5 text-sm font-medium text-navy-600 transition hover:bg-navy-50"
          >
            Déconnexion
          </button>
        </div>
      </div>
    </header>
  );
}
