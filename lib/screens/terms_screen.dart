import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Écran "Conditions d'utilisation" — texte statique des CGU, accessible
/// depuis Profil, Paramètres et À propos.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const List<_Section> _sections = [
    _Section(
      "1. Objet",
      "Les présentes conditions régissent l'utilisation de l'application BuildTrack "
          "par les entreprises du bâtiment et travaux publics (BTP) et leurs collaborateurs "
          "(ci-après « les Utilisateurs »), pour le suivi de leurs chantiers, tâches, "
          "rapports journaliers, photos, dépenses et alertes.",
    ),
    _Section(
      "2. Compte et accès",
      "L'accès à l'application nécessite un compte rattaché à une entreprise validée. "
          "Chaque Utilisateur est responsable de la confidentialité de ses identifiants "
          "et de toute activité effectuée depuis son compte. Les droits d'accès (rôle, "
          "chantiers assignés) sont attribués par l'administrateur de son entreprise.",
    ),
    _Section(
      "3. Cloisonnement des données",
      "Les données d'une entreprise (chantiers, utilisateurs, tâches, rapports, photos, "
          "budgets et alertes) ne sont accessibles qu'aux membres de cette entreprise, "
          "selon leur rôle et leurs droits. Aucune entreprise ne peut accéder aux données "
          "d'une autre entreprise utilisant l'application.",
    ),
    _Section(
      "4. Utilisation autorisée",
      "L'application est destinée exclusivement au suivi professionnel de chantiers de "
          "construction. L'Utilisateur s'engage à ne pas y déposer de contenu illicite, "
          "trompeur ou portant atteinte aux droits de tiers, et à utiliser les fonctionnalités "
          "conformément à leur finalité.",
    ),
    _Section(
      "5. Fonctionnement hors ligne",
      "Certaines fonctionnalités (saisie de rapports, photos) restent disponibles sans "
          "connexion et sont synchronisées automatiquement dès le retour du réseau. "
          "L'Utilisateur reste responsable de synchroniser ses données dans un délai "
          "raisonnable pour éviter toute perte en cas de changement d'appareil.",
    ),
    _Section(
      "6. Propriété des données",
      "Les données saisies par une entreprise (chantiers, rapports, photos, dépenses) "
          "restent la propriété de cette entreprise. L'éditeur de l'application agit en "
          "tant qu'hébergeur technique et ne revendique aucun droit de propriété sur "
          "ce contenu.",
    ),
    _Section(
      "7. Disponibilité et évolutions",
      "L'éditeur s'efforce d'assurer la disponibilité et la fiabilité du service, sans "
          "garantie d'absence totale d'interruption. Les fonctionnalités peuvent évoluer "
          "afin d'améliorer l'application ; les Utilisateurs en seront informés au sein "
          "de l'application.",
    ),
    _Section(
      "8. Résiliation",
      "L'entreprise peut demander la clôture de son compte à tout moment. En cas de "
          "manquement grave aux présentes conditions, l'éditeur se réserve le droit de "
          "suspendre ou de résilier l'accès d'un compte, après notification lorsque cela "
          "est possible.",
    ),
    _Section(
      "9. Modification des conditions",
      "Les présentes conditions peuvent être mises à jour. Toute modification substantielle "
          "sera communiquée aux Utilisateurs au sein de l'application avant son entrée en "
          "vigueur.",
    ),
    _Section(
      "10. Contact",
      "Pour toute question relative à ces conditions d'utilisation, l'Utilisateur peut "
          "contacter l'administrateur de son entreprise ou le support de l'application.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Conditions d'utilisation")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Dernière mise à jour : Août 2026',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 20),
          for (final section in _sections) ...[
            Text(section.titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 8),
            Text(section.corps, style: const TextStyle(fontSize: 13.5, height: 1.55, color: AppColors.textPrimary)),
            const SizedBox(height: 22),
          ],
        ],
      ),
    );
  }
}

class _Section {
  final String titre;
  final String corps;
  const _Section(this.titre, this.corps);
}
