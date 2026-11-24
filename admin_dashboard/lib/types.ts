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

// Vue unifiée pour l'affichage du dashboard : une demande en attente/rejetée
// et une entreprise déjà validée n'ont pas exactement la même forme côté
// backend (voir Entreprise vs DemandeEntreprise ci-dessus), mais doivent
// apparaître ensemble dans une seule liste avec un badge de statut commun.
// `source` indique d'où vient l'enregistrement, pour savoir si les actions
// Approuver/Rejeter ont un sens (uniquement pour une demande en attente —
// une entreprise déjà validée est définitive, il n'y a plus rien à traiter).
export interface Dossier {
  id: string;
  source: "demande" | "entreprise";
  nom: string;
  adresse: string | null;
  telephone: string | null;
  email: string | null;
  responsableNom: string | null;
  responsablePrenom: string | null;
  responsableEmail: string | null;
  responsableNumero: string | null;
  documentJustificatifUrl: string;
  documentJustificatifNom: string | null;
  dateCreation: string;
  statutValidation: StatutValidationEntreprise;
  motifRejet: string | null;
}

export function demandeToDossier(d: DemandeEntreprise): Dossier {
  return {
    id: d.id,
    source: "demande",
    nom: d.nomEntreprise,
    adresse: d.adresse,
    telephone: d.telephone,
    email: d.contactEmail,
    responsableNom: d.responsableNom,
    responsablePrenom: d.responsablePrenom,
    responsableEmail: d.responsableEmail,
    responsableNumero: d.responsableNumero,
    documentJustificatifUrl: d.documentJustificatifUrl,
    documentJustificatifNom: d.documentJustificatifNom,
    dateCreation: d.dateCreation,
    statutValidation: d.statutValidation,
    motifRejet: d.motifRejet,
  };
}

export function entrepriseToDossier(e: Entreprise): Dossier {
  return {
    id: e.id,
    source: "entreprise",
    nom: e.nom,
    adresse: e.adresse,
    telephone: e.telephone,
    email: e.email,
    // Une fois approuvée, l'entreprise n'a plus de "responsable désigné" —
    // ces informations n'existaient que sur la demande d'origine, qui a été
    // supprimée à l'approbation.
    responsableNom: null,
    responsablePrenom: null,
    responsableEmail: null,
    responsableNumero: null,
    documentJustificatifUrl: e.documentJustificatifUrl,
    documentJustificatifNom: e.documentJustificatifNom,
    dateCreation: e.dateCreation,
    statutValidation: e.statutValidation,
    motifRejet: e.motifRejet,
  };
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
  accessToken: string;
  refreshToken: string;
}

export interface ApiErrorBody {
  statut?: number;
  erreur?: string;
  message?: string;
}
