import type {
  AuthResponse,
  Entreprise,
  DemandeEntreprise,
  StatutValidationEntreprise,
  ApiErrorBody,
} from "./types";

const API_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://10.129.121.95:8081/api";

export class ApiError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

async function request<T>(
  path: string,
  options: RequestInit & { token?: string | null } = {}
): Promise<T> {
  const { token, headers, ...rest } = options;

  const res = await fetch(`${API_URL}${path}`, {
    ...rest,
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...headers,
    },
  });

  if (!res.ok) {
    let message = `Erreur ${res.status}`;
    try {
      const body = (await res.json()) as ApiErrorBody;
      message = body.message || body.erreur || message;
    } catch {
      // le corps n'est pas du JSON, on garde le message par défaut
    }
    throw new ApiError(res.status, message);
  }

  if (res.status === 204) return undefined as T;
  return (await res.json()) as T;
}

export function login(email: string, motDePasse: string) {
  return request<AuthResponse>("/auth/login", {
    method: "POST",
    body: JSON.stringify({ email, motDePasse }),
  });
}

export function listerEntreprises(token: string, statut?: StatutValidationEntreprise) {
  const query = statut ? `?statut=${statut}` : "";
  return request<Entreprise[]>(`/admin/entreprises${query}`, { token });
}

// --- Demandes d'entreprise (file d'attente d'inscription) ---
// C'est la seule ressource actionnable par le Super Admin : une Entreprise
// n'existe qu'une fois sa demande approuvée, et naît directement au statut
// VALIDEE (voir DemandeEntrepriseService#approuver côté backend) — il n'y a
// donc plus d'action "valider/rejeter" au niveau Entreprise, seulement de la
// lecture (listerEntreprises ci-dessus, pour afficher les dossiers validés).

export function listerDemandesEntreprise(token: string, statut?: StatutValidationEntreprise) {
  const query = statut ? `?statut=${statut}` : "";
  return request<DemandeEntreprise[]>(`/admin/demandes-entreprise${query}`, { token });
}

export function approuverDemandeEntreprise(token: string, id: string, superAdminId: string) {
  return request<Entreprise>(
    `/admin/demandes-entreprise/${id}/approuver?superAdminId=${superAdminId}`,
    { method: "PUT", token }
  );
}

export function rejeterDemandeEntreprise(
  token: string,
  id: string,
  superAdminId: string,
  motif: string
) {
  return request<DemandeEntreprise>(
    `/admin/demandes-entreprise/${id}/rejeter?superAdminId=${superAdminId}`,
    { method: "PUT", token, body: JSON.stringify({ motif }) }
  );
}
