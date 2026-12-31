import 'package:material_ui/material_ui.dart';

import '../services/brand_helpers.dart';
import '../theme/dynamic_theme.dart';

enum LegalDocTab { privacy, terms, about }

/// Displays SalonFidèle's comprehensive Privacy Policy, Terms of Use (CGU),
/// and About section (including developer attribution: Jordan Noussi).
class LegalScreen extends StatefulWidget {
  const LegalScreen({
    super.key,
    this.initialTab = LegalDocTab.privacy,
    this.supportWhatsApp = '+237 677 22 58 89',
  });

  final LegalDocTab initialTab;
  final String supportWhatsApp;

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  late LegalDocTab _tab;
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sections = switch (_tab) {
      LegalDocTab.privacy => _privacySections,
      LegalDocTab.terms => _termsSections,
      LegalDocTab.about => const <_LegalSection>[],
    };
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? sections
        : sections
              .where(
                (s) =>
                    s.title.toLowerCase().contains(q) ||
                    s.body.toLowerCase().contains(q),
              )
              .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          switch (_tab) {
            LegalDocTab.privacy => 'Politique de confidentialité',
            LegalDocTab.terms => 'Conditions d’utilisation',
            LegalDocTab.about => 'À propos de l’application',
          },
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Confidentialité'),
                  selected: _tab == LegalDocTab.privacy,
                  onSelected: (_) => setState(() => _tab = LegalDocTab.privacy),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('CGU'),
                  selected: _tab == LegalDocTab.terms,
                  onSelected: (_) => setState(() => _tab = LegalDocTab.terms),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('À propos'),
                  selected: _tab == LegalDocTab.about,
                  onSelected: (_) => setState(() => _tab = LegalDocTab.about),
                ),
              ],
            ),
          ),
          if (_tab != LegalDocTab.about)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Rechercher un article...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
          Expanded(
            child: _tab == LegalDocTab.about
                ? _buildAboutView(context)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    itemCount: filtered.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            color: AppColors.surfaceWarm,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                _tab == LegalDocTab.privacy
                                    ? 'Dernière mise à jour : Décembre 2026 • Version 2.0\nCe document détaille la collecte, la protection, l’hébergement et vos droits sur vos données dans SalonFidèle (conforme aux principes du RGPD et à la loi camerounaise n°2010/012).'
                                    : 'Dernière mise à jour : Décembre 2026 • Version 2.0\nLes présentes Conditions Générales d’Utilisation encadrent l’accès au logiciel SaaS SalonFidèle pour les gérants de salons, instituts et leurs équipes.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                      final section = filtered[index - 1];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ExpansionTile(
                            initiallyExpanded: index <= 2 || q.isNotEmpty,
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              16,
                            ),
                            title: Text(
                              section.title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  section.body,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.55,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutView(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B211B),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFFF0D7A5),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'SalonFidèle',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Version 1.0 • Plateforme SaaS',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Solution mobile et web conçue pour aider les salons de coiffure, barbershops et instituts de beauté à fidéliser leurs clients, suivre leur caisse en FCFA et gérer leur stock — même sans connexion internet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.code_rounded),
                title: Text(
                  'Conception & Développement',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Développé par Jordan Noussi'),
              ),
              const Divider(indent: 16, endIndent: 16),
              const ListTile(
                leading: Icon(Icons.shield_outlined),
                title: Text(
                  'Protection des données',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Chiffrement HTTPS/TLS, Firebase Auth & mode hors-ligne sécurisé',
                ),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.chat_rounded),
                title: const Text(
                  'Support WhatsApp',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(widget.supportWhatsApp),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => openSupportWhatsApp(
                  message:
                      'Bonjour Jordan Noussi, je vous contacte depuis « À propos » de SalonFidèle.',
                  phoneRaw: widget.supportWhatsApp,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegalSection {
  const _LegalSection(this.title, this.body);
  final String title;
  final String body;
}

const List<_LegalSection> _privacySections = [
  _LegalSection(
    'Article 1 — Objet et champ d’application',
    'La présente Politique de confidentialité explique de manière claire et transparente comment la plateforme SaaS SalonFidèle (« l’Application »), éditée et développée par Jordan Noussi, collecte, utilise, stocke, synchronise, protège et supprime les données à caractère personnel des gérants de salons, instituts de beauté, barbershops, employés autorisés et clients finaux inscrits via un salon partenaire.\n\nEn créant un compte salon ou en utilisant l’Application, l’utilisateur reconnaît avoir pris connaissance de l’intégralité de la présente politique et l’accepter sans réserve.',
  ),
  _LegalSection(
    'Article 2 — Responsable de traitement & Sous-traitants',
    '• Éditeur de la plateforme SaaS : Jordan Noussi (contact WhatsApp support officiel intégré à l’Application).\n• Pour les données des clients finaux d’un salon (nom, surnom, téléphone partiel, visites, points, préférences) : le gérant du salon concerné agit en qualité de responsable de traitement auprès de sa clientèle, tandis que SalonFidèle agit comme sous-traitant technique.\n• Hébergement et services cloud : Google Firebase (Authentication, Cloud Firestore, Hosting) soumis aux normes internationales de sécurité ISO 27001 et SOC 2.',
  ),
  _LegalSection(
    'Article 3 — Catégories de données collectées',
    'Nous appliquons le principe strict de minimisation des données :\n1. Données du compte salon : nom du salon/institut, ville/quartier, secteur d’activité, numéro de téléphone WhatsApp (identifiant), mot de passe haché/géré par Firebase Auth, préférences visuelles (couleur, logo).\n2. Données des clients fidèles : nom ou prénom, surnom optionnel, téléphone optionnel (un client peut être enregistré sans numéro), note de préférence de prestation, code membre unique, historique de visites, points, récompenses, parrainages et membres famille rattachés.\n3. Données de gestion : prestations et tarifs en FCFA, encaissements, dépenses, stock et alertes de rupture.\n4. Données techniques et de sécurité : horodatage monotone anti-fraude (lastSeenAt), compteur de tentatives de connexion échouées (anti-bruteforce), statut d’abonnement (bail signé hors-ligne) et file de synchronisation locale.',
  ),
  _LegalSection(
    'Article 4 — Finalités du traitement',
    'Les données collectées sont utilisées exclusivement pour :\n• Créer, authentifier et sécuriser l’espace professionnel de chaque salon ;\n• Faire fonctionner le programme de fidélité (visites, points, remises, parrainage, famille) ;\n• Afficher le Pass VIP client via QR Code sans téléchargement d’application ;\n• Permettre la tenue de la caisse, du budget et du stock en FCFA ;\n• Assurer la continuité hors-ligne et la synchronisation cloud dès le retour du réseau ;\n• Gérer les abonnements, périodes d’essai gratuit de 30 jours et renouvellements ;\n• Prévenir les fraudes (doubles essais gratuits, force brute, recul d’horloge) ;\n• Fournir le support technique via WhatsApp et diffuser des annonces de service.',
  ),
  _LegalSection(
    'Article 5 — Absence de vente de données & Publicité',
    'SalonFidèle ne vend, ne loue et ne cède jamais les données personnelles des salons ni celles de leurs clients finaux à des tiers commerciaux, courtiers en données ou régies publicitaires externes.\n\nLes bannières d’information affichées occasionnellement dans l’espace gérant proviennent uniquement de l’administration officielle SalonFidèle (mises à jour, offres d’abonnement, conseils métiers) et ne reposent sur aucun pistage inter-sites.',
  ),
  _LegalSection(
    'Article 6 — Base légale & Consentement',
    'Le traitement des données repose sur :\n• L’exécution du contrat SaaS conclu lors de l’inscription du gérant ;\n• Le consentement explicite matérialisé par les deux cases à cocher obligatoires lors de la création du compte ;\n• L’intérêt légitime lié à la sécurité de la plateforme et à la lutte contre la fraude ;\n• Le respect des obligations légales applicables en matière de protection des données (notamment la loi camerounaise n°2010/012 relative à la cybersécurité et à la cybercriminalité ainsi que les principes européens du RGPD).',
  ),
  _LegalSection(
    'Article 7 — Stockage local hors-ligne (Offline-First)',
    'Afin de fonctionner même en cas de coupure internet, l’Application enregistre une copie locale des données de travail dans le stockage interne de l’appareil (SharedPreferences et cache Firestore).\n\nEn mode hors-ligne, une file de synchronisation (sync_queue) horodatée avec identifiants uniques (UUID) met les modifications en attente et les transmet automatiquement vers Firebase Cloud dès le rétablissement de la connexion. Aucune donnée sensible (mot de passe Super Admin, données de démonstration) n’est embarquée dans le code source.',
  ),
  _LegalSection(
    'Article 8 — Sécurité technique & Anti-intrusion',
    'SalonFidèle met en œuvre des mesures de sécurité avancées :\n• Chiffrement systématique des communications réseau via HTTPS/TLS ;\n• Authentification sécurisée gérée par Firebase Authentication ;\n• Cloisonnement strict multi-salons via les règles de sécurité Firestore (firestore.rules, principe du refus par défaut) ;\n• Protection anti-force brute persistante et progressive (5 échecs : 30s, puis 2 min, 10 min et 30 min) ;\n• Messages d’erreur génériques empêchant l’énumération des comptes ;\n• Vérification d’intégrité du bail d’abonnement hors-ligne et détection du recul d’horloge ;\n• Désactivation de la sauvegarde Android non chiffrée (allowBackup="false").',
  ),
  _LegalSection(
    'Article 9 — Comptes famille & Données des mineurs',
    'Les salons peuvent rattacher des enfants ou proches à la fiche d’un client adulte (parent ou tuteur). Ces informations se limitent strictement au prénom et au lien de parenté dans le but de cumuler des visites ou points fidélité sous la responsabilité du parent titulaire du compte.',
  ),
  _LegalSection(
    'Article 10 — Durée de conservation des données',
    '• Données de compte salon actif : conservées pendant toute la durée de l’abonnement ou de la période d’essai.\n• Données après expiration ou résiliation : conservées pendant une période maximale de 12 mois afin de permettre une réactivation sans perte d’historique, puis supprimées ou anonymisées sur demande.\n• Données clients finaux : conservées tant que le gérant maintient sa fiche client ou jusqu’à demande de suppression.\n• Empreinte anti-abus d’essai gratuit (hash irréversible du numéro WhatsApp) : conservée afin d’empêcher l’ouverture répétée de mois gratuits.',
  ),
  _LegalSection(
    'Article 11 — Vos droits (Accès, Rectification, Suppression, Export)',
    'Conformément aux standards de protection des données, tout utilisateur dispose des droits suivants :\n• Droit d’accès : consulter l’ensemble de ses informations dans l’Application ;\n• Droit de rectification : modifier à tout moment le nom, logo, téléphone, tarifs, fiches clients et réglages ;\n• Droit à la portabilité : exporter les données de caisse et de stock au format CSV compatible Excel ;\n• Droit à l’effacement : demander la suppression définitive d’un salon ou d’une fiche client via le support WhatsApp officiel ;\n• Droit d’opposition et de limitation : désactiver les moyens de paiement ou notifications optionnelles.',
  ),
  _LegalSection(
    'Article 12 — QR Code & Pass VIP Web',
    'Le QR Code généré pour chaque salon encode uniquement des paramètres publics d’affichage (identifiant du salon, nom, secteur, ville, couleur, règles de fidélité et numéro WhatsApp professionnel de réservation). Il ne contient aucune donnée personnelle de client tiers, aucun mot de passe et aucune information financière de caisse.',
  ),
  _LegalSection(
    'Article 13 — Cookies, LocalStorage & Service Worker',
    'La page Pass VIP Web n’utilise aucun cookie publicitaire ni traceur tiers. Elle emploie uniquement le stockage local du navigateur (localStorage) pour conserver la carte fidélité du visiteur sur son propre téléphone et un Service Worker technique pour afficher les alertes lorsque le client active volontairement les notifications.',
  ),
  _LegalSection(
    'Article 14 — Modifications de la politique',
    'La présente politique peut évoluer afin de refléter l’ajout de nouvelles fonctionnalités, des exigences légales ou des améliorations de sécurité. En cas de modification majeure, la date de mise à jour est actualisée et les gérants en sont informés via l’Application.',
  ),
  _LegalSection(
    'Article 15 — Contact & Réclamations',
    'Pour toute question relative à la confidentialité, à l’exercice de vos droits ou pour signaler un incident de sécurité, veuillez contacter directement le support SalonFidèle (Jordan Noussi) via le bouton WhatsApp disponible dans l’onglet « À propos » ou sur l’écran de connexion.',
  ),
];

const List<_LegalSection> _termsSections = [
  _LegalSection(
    'Article 1 — Acceptation des CGU',
    'Les présentes Conditions Générales d’Utilisation régissent l’accès et l’utilisation de SalonFidèle. L’inscription d’un salon vaut acceptation pleine et entière des présentes CGU.',
  ),
  _LegalSection(
    'Article 2 — Essai gratuit & Abonnements',
    'Tout nouveau salon bénéficie d’un essai gratuit de 30 jours (un seul essai par numéro WhatsApp). À l’issue de cette période, le maintien de l’accès aux fonctionnalités complètes nécessite la souscription à une formule Standard ou Pro aux tarifs affichés par l’administrateur.',
  ),
  _LegalSection(
    'Article 3 — Responsabilité du compte gérant',
    'Le gérant est responsable de la confidentialité de ses identifiants et de l’usage effectué par ses employés. Toute tentative d’intrusion, de contournement de licence ou de modification non autorisée entraîne la suspension immédiate du compte.',
  ),
  _LegalSection(
    'Article 4 — Disponibilité & Mises à jour',
    'SalonFidèle s’efforce d’assurer une disponibilité maximale du service cloud et des mises à jour régulières sans perte des données synchronisées. Les opérations courantes restent accessibles hors-ligne sur l’appareil.',
  ),
  _LegalSection(
    'Article 5 — Propriété intellectuelle',
    'L’architecture, le code source, le nom SalonFidèle, les interfaces et le design général sont la propriété exclusive de Jordan Noussi. Les logos, noms commerciaux et données clients saisis par chaque salon demeurent la propriété du salon concerné.',
  ),
  _LegalSection(
    'Article 6 — Résiliation',
    'Le gérant peut cesser d’utiliser l’Application à tout moment et exporter ses données CSV avant résiliation. L’administrateur se réserve le droit de suspendre tout compte en cas de non-paiement d’abonnement ou d’utilisation frauduleuse.',
  ),
];
