import '../theme/app_theme.dart';

/// Agrégats calculés côté serveur pour un chantier — miroir de
/// `ChantierIndicateursDto` (backend) et équivalent des calculs de
/// lib/logic/regles_metier.dart (§12.1-12.3), désormais calculés une seule
/// fois côté API pour éviter toute divergence entre mobile et serveur.
class ChantierIndicateurs {
  final String chantierId;
  final double avancementReel;
  final double avancementTheorique;
  final double budgetRealise;
  final double tauxConsommationBudget;
  final Indicateur indicateurSante;
  final List<double> courbePlanifiee;
  final List<double> courbeReelle;

  const ChantierIndicateurs({
    required this.chantierId,
    required this.avancementReel,
    required this.avancementTheorique,
    required this.budgetRealise,
    required this.tauxConsommationBudget,
    required this.indicateurSante,
    required this.courbePlanifiee,
    required this.courbeReelle,
  });

  factory ChantierIndicateurs.fromJson(Map<String, dynamic> json) {
    return ChantierIndicateurs(
      chantierId: json['chantierId'] as String,
      avancementReel: (json['avancementReel'] as num).toDouble(),
      avancementTheorique: (json['avancementTheorique'] as num).toDouble(),
      budgetRealise: (json['budgetRealise'] as num).toDouble(),
      tauxConsommationBudget: (json['tauxConsommationBudget'] as num).toDouble(),
      indicateurSante: Indicateur.values.byName(json['indicateurSante'] as String),
      courbePlanifiee: (json['courbePlanifiee'] as List)
          .map((e) => (e as num).toDouble())
          .toList(),
      courbeReelle: (json['courbeReelle'] as List)
          .map((e) => (e as num).toDouble())
          .toList(),
    );
  }
}
