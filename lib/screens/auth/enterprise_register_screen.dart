import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/mock_data.dart';
import '../../data/storage_service.dart';
import '../../theme/app_theme.dart';

/// Inscription d'une entreprise sur la plateforme, avec dépôt du document
/// prouvant que la personne qui crée le compte y est autorisée. La demande
/// créée reste EN_ATTENTE jusqu'à approbation par un Super Admin (voir
/// AdminEntrepriseQueueScreen, côté interface d'administration).
///
/// À l'approbation, le backend crée l'Entreprise et un compte
/// ADMIN_ENTREPRISE pour le responsable désigné ici, et lui envoie ses
/// identifiants temporaires par e-mail — aucun mot de passe n'est saisi
/// dans ce formulaire.
class EnterpriseRegisterScreen extends StatefulWidget {
  const EnterpriseRegisterScreen({super.key});

  @override
  State<EnterpriseRegisterScreen> createState() =>
      _EnterpriseRegisterScreenState();
}

class _EnterpriseRegisterScreenState extends State<EnterpriseRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Entreprise
  final _nomController = TextEditingController();
  final _adresseController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _contactEmailController = TextEditingController();

  // Responsable (futur administrateur du compte entreprise)
  final _responsableNomController = TextEditingController();
  final _responsablePrenomController = TextEditingController();
  final _responsableNumeroController = TextEditingController();
  final _responsableEmailController = TextEditingController();

  PlatformFile? _document;
  bool _chargement = false;

  @override
  void dispose() {
    _nomController.dispose();
    _adresseController.dispose();
    _telephoneController.dispose();
    _contactEmailController.dispose();
    _responsableNomController.dispose();
    _responsablePrenomController.dispose();
    _responsableNumeroController.dispose();
    _responsableEmailController.dispose();
    super.dispose();
  }

  Future<void> _choisirDocument() async {
    try {
      final fichier = await StorageService.choisirDocument();
      if (fichier != null) setState(() => _document = fichier);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible d'ouvrir le sélecteur de fichiers."),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    }
  }

  Future<void> _soumettre() async {
    if (!_formKey.currentState!.validate()) return;
    if (_document == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text("Veuillez joindre le document justificatif d'autorisation."),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }

    setState(() => _chargement = true);
    try {
      final televerse =
          await StorageService.televerserDocumentEntreprise(_document!);
      final demande = await ApiService.creerDemandeEntreprise(
        nomEntreprise: _nomController.text.trim(),
        adresse: _adresseController.text.trim(),
        telephone: _telephoneController.text.trim(),
        contactEmail: _contactEmailController.text.trim(),
        responsableNom: _responsableNomController.text.trim(),
        responsablePrenom: _responsablePrenomController.text.trim(),
        responsableNumero: _responsableNumeroController.text.trim(),
        responsableEmail: _responsableEmailController.text.trim(),
        documentJustificatifUrl: televerse.url,
        documentJustificatifNom: televerse.nomFichier,
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Demande envoyée'),
          content: Text(
            "Votre demande a été soumise et est en attente d'approbation par un administrateur.\n\n"
            "N° de demande : ${demande.id}\n\n"
            "Une fois approuvée, les identifiants de connexion du compte administrateur "
            "(${demande.responsableEmail}) seront envoyés par e-mail.",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Compris'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } catch (e, stackTrace) {
      // debugPrint('================ ERROR ================');
      // print(Supabase.instance.client.auth.currentUser);
      // debugPrint(e.toString());
      // debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inscrire une entreprise')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Renseignez les informations de votre entreprise. Un document prouvant '
                'que vous êtes autorisé(e) à créer ce compte sera vérifié par un '
                'administrateur avant activation.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _fieldLabel("Nom de l'entreprise"),
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.apartment_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Veuillez saisir le nom'
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Adresse'),
              TextFormField(
                controller: _adresseController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.place_outlined, size: 20)),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Téléphone'),
              TextFormField(
                controller: _telephoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_outlined, size: 20)),
              ),
              const SizedBox(height: 16),
              _fieldLabel('E-mail de contact'),
              TextFormField(
                controller: _contactEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 20)),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "Veuillez saisir l'e-mail de contact";
                  }
                  if (!v.contains('@')) return 'E-mail invalide';
                  return null;
                },
              ),
              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 12),
              const Text(
                'Responsable du compte',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
              ),
              const SizedBox(height: 4),
              const Text(
                "Cette personne recevra par e-mail les identifiants du compte "
                'administrateur de votre entreprise une fois la demande approuvée.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Nom du responsable'),
              TextFormField(
                controller: _responsableNomController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.badge_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Veuillez saisir le nom du responsable'
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Prénom du responsable'),
              TextFormField(
                controller: _responsablePrenomController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.badge_outlined, size: 20)),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Numéro du responsable'),
              TextFormField(
                controller: _responsableNumeroController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_iphone_outlined, size: 20)),
              ),
              const SizedBox(height: 16),
              _fieldLabel('E-mail du responsable (identifiant de connexion)'),
              TextFormField(
                controller: _responsableEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.alternate_email_rounded, size: 20)),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "Veuillez saisir l'e-mail du responsable";
                  }
                  if (!v.contains('@')) return 'E-mail invalide';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _fieldLabel("Document justificatif d'autorisation"),
              InkWell(
                onTap: _choisirDocument,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _document == null
                          ? AppColors.divider
                          : AppColors.statusOk,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _document == null
                            ? Icons.upload_file_outlined
                            : Icons.check_circle_outline,
                        color: _document == null
                            ? AppColors.textSecondary
                            : AppColors.statusOk,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _document?.name ??
                              'PDF ou image — cliquez pour joindre',
                          style: const TextStyle(
                              fontSize: 13.5, color: AppColors.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _chargement ? null : _soumettre,
                  child: _chargement
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text("Soumettre l'inscription"),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
      );
}
