import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/mock_data.dart';
import '../../data/storage_service.dart';
import '../../theme/app_theme.dart';

/// Inscription d'une entreprise sur la plateforme, avec dépôt du document
/// prouvant que la personne qui crée le compte y est autorisée. L'entreprise
/// créée reste EN_ATTENTE jusqu'à validation par un Super Admin (voir
/// AdminEntrepriseQueueScreen, côté interface d'administration).
///
/// Une fois l'entreprise validée, l'ID renvoyé ici est celui à saisir dans
/// le champ « ID entreprise » de l'écran d'ajout d'utilisateur
/// (AddUserScreen), pré-rempli lorsqu'un administrateur de cette
/// entreprise y crée un nouveau membre.
class EnterpriseRegisterScreen extends StatefulWidget {
  const EnterpriseRegisterScreen({super.key});

  @override
  State<EnterpriseRegisterScreen> createState() =>
      _EnterpriseRegisterScreenState();
}

class _EnterpriseRegisterScreenState extends State<EnterpriseRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _adresseController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _emailController = TextEditingController();

  PlatformFile? _document;
  bool _chargement = false;

  @override
  void dispose() {
    _nomController.dispose();
    _adresseController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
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
      final entreprise = await ApiService.creerEntreprise(
        nom: _nomController.text.trim(),
        adresse: _adresseController.text.trim(),
        telephone: _telephoneController.text.trim(),
        email: _emailController.text.trim(),
        documentJustificatifUrl: televerse.url,
        documentJustificatifNom: televerse.nomFichier,
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Entreprise inscrite'),
          content: Text(
            "Votre entreprise a été soumise et est en attente de validation par un administrateur.\n\n"
            "ID entreprise : ${entreprise.id}\n\n"
            "Conservez cet identifiant : il sera demandé lors de la création des comptes de vos employés.",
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
      backgroundColor: AppColors.background,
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
              _fieldLabel('E-mail'),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 20)),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "Veuillez saisir l'e-mail de l'entreprise";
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
