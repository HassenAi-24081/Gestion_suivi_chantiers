import '../models/chantier.dart';
import '../models/tache.dart';
import '../models/rapport_journalier.dart';
import '../models/photo_chantier.dart';
import '../models/depense.dart';
import '../models/alerte.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';

/// Données factices utilisées pour construire l'interface.
/// À remplacer par des appels au repository / à l'API Spring Boot
/// (voir backend/) une fois le backend branché.
class MockData {
  static final utilisateurs = <Utilisateur>[
    Utilisateur(
      id: 'u1',
      nom: 'Ba',
      prenom: 'Aliou',
      role: RoleUtilisateur.conducteur,
      chantiersAssignes: ['c1', 'c2', 'c3'],
      initiales: 'AB',
      email: 'aliou.ba@suivichantiers.mr',
      telephone: '+222 22 34 56 78',
      dateCreation: DateTime(2025, 9, 1),
    ),
    Utilisateur(
      id: 'u2',
      nom: 'Lemine',
      prenom: 'Mohamed',
      role: RoleUtilisateur.chefChantier,
      chantiersAssignes: ['c1'],
      initiales: 'ML',
      email: 'mohamed.lemine@suivichantiers.mr',
      telephone: '+222 22 11 22 33',
      dateCreation: DateTime(2025, 9, 3),
    ),
    Utilisateur(
      id: 'u3',
      nom: 'Mint Salem',
      prenom: 'Fatimetou',
      role: RoleUtilisateur.chefChantier,
      chantiersAssignes: ['c2', 'c4'],
      initiales: 'FS',
      email: 'fatimetou.salem@suivichantiers.mr',
      telephone: '+222 22 44 55 66',
      dateCreation: DateTime(2025, 10, 12),
    ),
    Utilisateur(
      id: 'u4',
      nom: 'Ahmed',
      prenom: 'Sidi',
      role: RoleUtilisateur.chefChantier,
      chantiersAssignes: ['c3'],
      initiales: 'SA',
      email: 'sidi.ahmed@suivichantiers.mr',
      telephone: '+222 22 77 88 99',
      dateCreation: DateTime(2025, 11, 5),
    ),
    Utilisateur(
      id: 'u5',
      nom: 'Mint Cheikh',
      prenom: 'Khadijetou',
      role: RoleUtilisateur.direction,
      chantiersAssignes: ['c1', 'c2', 'c3', 'c4'],
      initiales: 'KC',
      email: 'khadijetou.cheikh@suivichantiers.mr',
      telephone: '+222 22 00 11 22',
      dateCreation: DateTime(2025, 8, 15),
    ),
  ];

  static final utilisateurCourant = utilisateurs[0];

  static Utilisateur? utilisateurById(String id) {
    for (final u in utilisateurs) {
      if (u.id == id) return u;
    }
    return null;
  }

  static final chantiers = <Chantier>[
    Chantier(
      id: 'c1',
      nom: 'Résidence Al Waha',
      description: 'Immeuble R+3 de 24 logements avec parking sous-sol.',
      adresse: 'Tevragh Zeina, Nouakchott',
      latitude: 18.1201,
      longitude: -15.9780,
      dateDebut: DateTime(2026, 2, 1),
      dateFin: DateTime(2026, 11, 30),
      budget: 185000000,
      statut: ChantierStatut.enCours,
    ),
    Chantier(
      id: 'c2',
      nom: 'Centre commercial Ksar',
      description: 'Centre commercial de 3 niveaux avec 40 boutiques.',
      adresse: 'Ksar, Nouakchott',
      latitude: 18.0858,
      longitude: -15.9785,
      dateDebut: DateTime(2025, 10, 15),
      dateFin: DateTime(2026, 9, 1),
      budget: 420000000,
      statut: ChantierStatut.enCours,
      seuilAlerteBudget: 0.75,
    ),
    Chantier(
      id: 'c3',
      nom: 'Voirie Route de l\'Espoir - Lot 4',
      description: 'Réhabilitation de 6km de voirie et réseau d\'assainissement.',
      adresse: 'Arafat, Nouakchott',
      latitude: 18.0479,
      longitude: -15.9440,
      dateDebut: DateTime(2025, 8, 1),
      dateFin: DateTime(2026, 3, 1),
      budget: 96000000,
      statut: ChantierStatut.enCours,
      toleranceRetard: 3,
    ),
    Chantier(
      id: 'c4',
      nom: 'École primaire Riyad 3',
      description: 'Construction d\'une école de 12 salles de classe.',
      adresse: 'Riyad, Nouakchott',
      latitude: 18.0333,
      longitude: -15.9582,
      dateDebut: DateTime(2026, 4, 10),
      dateFin: DateTime(2026, 12, 20),
      budget: 62000000,
      statut: ChantierStatut.planifie,
    ),
  ];

  static Chantier chantierById(String id) =>
      chantiers.firstWhere((c) => c.id == id);

  static final taches = <Tache>[
    Tache(
      id: 't1',
      chantierId: 'c1',
      titre: 'Terrassement',
      dateDebut: DateTime(2026, 2, 1),
      dateFin: DateTime(2026, 2, 20),
      avancement: 100,
      statut: TacheStatut.terminee,
      responsableId: 'u2',
    ),
    Tache(
      id: 't2',
      chantierId: 'c1',
      titre: 'Fondations',
      dateDebut: DateTime(2026, 2, 18),
      dateFin: DateTime(2026, 3, 15),
      avancement: 100,
      statut: TacheStatut.terminee,
      responsableId: 'u2',
      dependances: ['t1'],
    ),
    Tache(
      id: 't3',
      chantierId: 'c1',
      titre: 'Élévation RDC',
      dateDebut: DateTime(2026, 3, 10),
      dateFin: DateTime(2026, 4, 25),
      avancement: 90,
      statut: TacheStatut.enCours,
      responsableId: 'u2',
      dependances: ['t2'],
    ),
    Tache(
      id: 't4',
      chantierId: 'c1',
      titre: 'Élévation étage 1',
      dateDebut: DateTime(2026, 4, 20),
      dateFin: DateTime(2026, 6, 5),
      avancement: 65,
      statut: TacheStatut.enCours,
      priorite: TachePriorite.haute,
      responsableId: 'u2',
      dependances: ['t3'],
    ),
    Tache(
      id: 't5',
      chantierId: 'c1',
      titre: 'Toiture',
      dateDebut: DateTime(2026, 6, 1),
      dateFin: DateTime(2026, 6, 25),
      avancement: 10,
      statut: TacheStatut.aFaire,
      responsableId: 'u2',
      dependances: ['t4'],
    ),
    Tache(
      id: 't6',
      chantierId: 'c1',
      titre: 'Second œuvre',
      dateDebut: DateTime(2026, 6, 20),
      dateFin: DateTime(2026, 9, 30),
      avancement: 0,
      statut: TacheStatut.aFaire,
      responsableId: 'u2',
      dependances: ['t5'],
    ),
  ];

  static List<Tache> tachesDuChantier(String chantierId) =>
      taches.where((t) => t.chantierId == chantierId).toList();

  static final rapports = <RapportJournalier>[
    RapportJournalier(
      id: 'r1',
      chantierId: 'c1',
      utilisateurId: 'u2',
      date: DateTime(2026, 7, 10),
      meteo: 'Ensoleillé, 34°C',
      effectif: 22,
      incidents: 'Aucun incident signalé.',
      signe: true,
      statutSync: SyncStatus.synced,
      statutValidation: StatutValidationRapport.valide,
      avancementDuJour: 1.2,
    ),
    RapportJournalier(
      id: 'r2',
      chantierId: 'c1',
      utilisateurId: 'u2',
      date: DateTime(2026, 7, 9),
      meteo: 'Vent de sable modéré',
      effectif: 19,
      incidents: 'Arrêt de 2h en matinée à cause du vent.',
      signe: true,
      statutSync: SyncStatus.synced,
      statutValidation: StatutValidationRapport.enAttenteValidation,
      avancementDuJour: 0.6,
    ),
    RapportJournalier(
      id: 'r3',
      chantierId: 'c1',
      utilisateurId: 'u2',
      date: DateTime(2026, 7, 11),
      meteo: 'Ensoleillé, 36°C',
      effectif: 20,
      incidents: '',
      signe: false,
      statutSync: SyncStatus.offline,
      statutValidation: StatutValidationRapport.brouillon,
      avancementDuJour: 0,
    ),
  ];

  static List<RapportJournalier> rapportsDuChantier(String chantierId) =>
      rapports.where((r) => r.chantierId == chantierId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  static final photos = <PhotoChantier>[
    PhotoChantier(
      id: 'p1',
      chantierId: 'c1',
      rapportId: 'r1',
      tacheId: 't4',
      tacheNom: 'Élévation étage 1',
      url: 'asset://chantier1.jpg',
      latitude: 18.1201,
      longitude: -15.9780,
      horodatage: DateTime(2026, 7, 10, 9, 15),
    ),
    PhotoChantier(
      id: 'p2',
      chantierId: 'c1',
      rapportId: 'r1',
      tacheId: 't4',
      tacheNom: 'Élévation étage 1',
      url: 'asset://chantier2.jpg',
      latitude: 18.1202,
      longitude: -15.9781,
      horodatage: DateTime(2026, 7, 10, 14, 40),
      annotations: ['Fissure à surveiller — angle nord-est'],
    ),
    PhotoChantier(
      id: 'p3',
      chantierId: 'c1',
      rapportId: 'r2',
      tacheId: 't3',
      tacheNom: 'Élévation RDC',
      url: 'asset://chantier3.jpg',
      latitude: 18.1199,
      longitude: -15.9779,
      horodatage: DateTime(2026, 7, 9, 11, 5),
    ),
    PhotoChantier(
      id: 'p4',
      chantierId: 'c1',
      rapportId: 'r2',
      tacheId: 't2',
      tacheNom: 'Fondations',
      url: 'asset://chantier4.jpg',
      latitude: 18.1200,
      longitude: -15.9780,
      horodatage: DateTime(2026, 7, 9, 16, 20),
    ),
  ];

  static List<PhotoChantier> photosDuChantier(String chantierId) =>
      photos.where((p) => p.chantierId == chantierId).toList();

  static final depenses = <Depense>[
    Depense(
        id: 'd1',
        chantierId: 'c1',
        utilisateurId: 'u1',
        categorie: 'Matériaux',
        montant: 52000000,
        date: DateTime(2026, 5, 12),
        statut: StatutDepense.validee),
    Depense(
        id: 'd2',
        chantierId: 'c1',
        utilisateurId: 'u1',
        categorie: 'Main d\'œuvre',
        montant: 28000000,
        date: DateTime(2026, 6, 20),
        statut: StatutDepense.validee),
    Depense(
        id: 'd3',
        chantierId: 'c1',
        utilisateurId: 'u1',
        categorie: 'Location engins',
        montant: 9500000,
        date: DateTime(2026, 6, 28),
        statut: StatutDepense.validee),
    Depense(
        id: 'd4',
        chantierId: 'c1',
        utilisateurId: 'u1',
        categorie: 'Transport',
        montant: 6500000,
        date: DateTime(2026, 7, 2),
        statut: StatutDepense.enAttente),
  ];

  static List<Depense> depensesDuChantier(String chantierId) =>
      depenses.where((d) => d.chantierId == chantierId).toList();

  /// Répartition par catégorie — uniquement les dépenses validées, cohérent
  /// avec la règle de gestion §12.3 (budget consommé = dépenses validées).
  static Map<String, double> repartitionParCategorie(String chantierId) {
    final map = <String, double>{};
    for (final d in depensesDuChantier(chantierId)) {
      if (d.statut != StatutDepense.validee) continue;
      map[d.categorie] = (map[d.categorie] ?? 0) + d.montant;
    }
    return map;
  }

  static final alertes = <Alerte>[
    Alerte(
      id: 'a1',
      chantierId: 'c3',
      chantierNom: 'Voirie Route de l\'Espoir - Lot 4',
      utilisateurId: 'u1',
      type: TypeAlerte.retard,
      seuil: 3,
      message: 'Avancement réel inférieur de plus de 20 points à l\'avancement théorique.',
      dateDeclenchement: DateTime(2026, 7, 8),
    ),
    Alerte(
      id: 'a2',
      chantierId: 'c3',
      chantierNom: 'Voirie Route de l\'Espoir - Lot 4',
      utilisateurId: 'u5',
      type: TypeAlerte.budget,
      seuil: 0.80,
      message: 'Budget consommé à plus de 95% du budget prévu.',
      dateDeclenchement: DateTime(2026, 7, 9),
    ),
  ];

  static List<Alerte> alertesNonLues() => alertes.where((a) => !a.lue).toList();

  /// Courbe en S — points (jour, %) pour planifié vs réel.
  static List<double> courbePlanifiee(String chantierId) =>
      const [0, 4, 10, 18, 28, 40, 50, 62, 74, 84, 92, 100];

  static List<double> courbeReelle(String chantierId) =>
      const [0, 3, 8, 15, 24, 36, 47, 58, 68];
}
