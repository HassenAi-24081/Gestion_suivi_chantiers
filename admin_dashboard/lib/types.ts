// Miroir de com.suivichantiers.dto.EntrepriseDto
export type StatutValidationEntreprise = "EN_ATTENTE" | "VALIDEE" | "REJETEE";

export interface Entreprise {
  id: string;
  nom: string;
  adresse: string | null;
  telephone: string | null;
  email: string | null;
  dateCreation: string;
  documentJustificatifUrl: string;
  documentJustificatifNom: string | null;
  documentSoumisLe: string;
  statutValidation: StatutValidationEntreprise;
  valideParId: string | null;
  dateValidation: string | null;
  motifRejet: string | null;
}

// Miroir de com.suivichantiers.dto.DemandeEntrepriseDto — dossier
// d'inscription en attente d'approbation par le Super Admin. Ce type est
// distinct de `Entreprise` : une demande n'est pas encore une entreprise,
// et disparaît (elle est supprimée côté backend) une fois approuvée, un
// enregistrement Entreprise étant créé à sa place.
export interface DemandeEntreprise {
  id: string;
  nomEntreprise: string;
  adresse: string | null;
  telephone: string | null;
  contactEmail: string | null;
  responsableNom: string;
  responsablePrenom: string;
  responsableNumero: string | null;
  responsableEmail: string;
  documentJustificatifUrl: string;
  documentJustificatifNom: string | null;
  dateCreation: string;
  statutValidation: StatutValidationEntreprise;
  valideParId: string | null;
  dateValidation: string | null;
  motifRejet: string | null;
}

// Miroir de com.suivichantiers.dto.UtilisateurDto
export interface Utilisateur {
  id: string;
  nom: string;
  prenom: string;
  role: string;
  entrepriseId: string | null;
  chantiersAssignes: string[];
  initiales: string;
  email: string;
  telephone: string | null;
  actif: boolean;
  dateCreation: string;
}

export interface AuthResponse {
  utilisateur: Utilisateur;
  token: string;
}

export interface ApiErrorBody {
  statut?: number;
  erreur?: string;
  message?: string;
}
