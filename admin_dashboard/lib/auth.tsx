"use client";

import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from "react";
import * as api from "./api";
import type { Utilisateur } from "./types";

const STORAGE_KEY = "buildtrack_admin_session";

interface Session {
  token: string;
  utilisateur: Utilisateur;
}

interface AuthContextValue {
  session: Session | null;
  loading: boolean;
  login: (email: string, motDePasse: string) => Promise<void>;
  logout: () => void;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (raw) {
      try {
        setSession(JSON.parse(raw) as Session);
      } catch {
        window.localStorage.removeItem(STORAGE_KEY);
      }
    }
    setLoading(false);
  }, []);

  const login = async (email: string, motDePasse: string) => {
    const response = await api.login(email, motDePasse);

    if (response.utilisateur.role !== "superAdmin")  {
      throw new api.ApiError(
        403,
        "Ce compte n'a pas les droits Super Admin requis pour ce tableau de bord."
      );
    }

    const newSession: Session = { token: response.accessToken, utilisateur: response.utilisateur };
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(newSession));
    setSession(newSession);
  };

  const logout = () => {
    window.localStorage.removeItem(STORAGE_KEY);
    setSession(null);
  };

  const value = useMemo(() => ({ session, loading, login, logout }), [session, loading]);

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth doit être utilisé à l'intérieur de <AuthProvider>");
  return ctx;
}
