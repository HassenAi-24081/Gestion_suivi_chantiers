import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data/mock_data.dart';
import '../../data/storage_service.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_form.dart';
import '../../widgets/screen_header.dart';

/// Inscription d'une entreprise sur la plateforme — c'est l'équivalent
/// « créer un compte » de build-track (pas d'auto-inscription individuelle
/// comme dans la maquette de référence : ici on inscrit une entreprise,
/// avec dépôt du document prouvant que la personne qui crée le compte y
/// est autorisée). La demande créée reste EN_ATTENTE jusqu'à approbation
/// par un Super Admin (voir AdminEntrepriseQueueScreen).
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
        SnackBar(
          content: Text(AppLocalizations.of(context).documentPickerError),
          backgroundColor: AppColors.destructive,
        ),
      );
    }
  }

  Future<void> _soumettre() async {
    if (!_formKey.currentState!.validate()) return;
    if (_document == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).documentRequiredError),
          backgroundColor: AppColors.destructive,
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
      final t = AppLocalizations.of(context);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
          title: Text(t.requestSentTitle, style: AppTheme.display(fontSize: 18)),
          content: Text(
            t.requestSentBody(demande.id, demande.responsableEmail),
            style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: Text(t.understoodButton),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.destructive),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.destructive),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  InputDecoration _decoration(IconData icon) =>
      appFieldDecoration().copyWith(prefixIcon: Icon(icon, size: 20, color: AppColors.mutedForeground));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.registerScreenTitle),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.registerIntro,
                  style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.4),
                ),
                const SizedBox(height: 32),
                AppField(
                  label: t.enterpriseName,
                  child: TextFormField(
                    controller: _nomController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.building2),
                    validator: (v) => (v == null || v.trim().isEmpty) ? t.nameRequired : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.addressLabel,
                  child: TextFormField(
                    controller: _adresseController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.mapPin),
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.phoneLabel,
                  child: TextFormField(
                    controller: _telephoneController,
                    keyboardType: TextInputType.phone,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.phone),
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.contactEmailLabel,
                  child: TextFormField(
                    controller: _contactEmailController,
                    keyboardType: TextInputType.emailAddress,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.mail),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return t.contactEmailRequired;
                      if (!v.contains('@')) return t.invalidEmail;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 28),
                Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 20),
                Text(t.accountManagerTitle, style: AppTheme.display(fontSize: 17)),
                const SizedBox(height: 4),
                Text(
                  t.accountManagerDesc,
                  style: AppTheme.sans(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
                ),
                const SizedBox(height: 20),
                AppField(
                  label: t.managerNameLabel,
                  child: TextFormField(
                    controller: _responsableNomController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.idCard),
                    validator: (v) => (v == null || v.trim().isEmpty) ? t.managerNameRequired : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.managerFirstNameLabel,
                  child: TextFormField(
                    controller: _responsablePrenomController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.idCard),
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.managerPhoneLabel,
                  child: TextFormField(
                    controller: _responsableNumeroController,
                    keyboardType: TextInputType.phone,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.smartphone),
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.managerEmailLabel,
                  child: TextFormField(
                    controller: _responsableEmailController,
                    keyboardType: TextInputType.emailAddress,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(LucideIcons.atSign),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return t.managerEmailRequired;
                      if (!v.contains('@')) return t.invalidEmail;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 24),
                AppField(
                  label: t.authDocumentLabel,
                  child: InkWell(
                    onTap: _choisirDocument,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(
                          color: _document == null ? AppColors.border : AppColors.success,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _document == null ? LucideIcons.upload : LucideIcons.circleCheck,
                            size: 20,
                            color: _document == null ? AppColors.mutedForeground : AppColors.success,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _document?.name ?? t.documentPlaceholder,
                              style: AppTheme.sans(fontSize: 13.5, color: AppColors.foreground),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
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
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.submitRegistrationButton),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
