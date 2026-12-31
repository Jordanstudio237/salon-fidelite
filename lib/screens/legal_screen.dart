import 'package:material_ui/material_ui.dart';

import '../services/app_update_service.dart';
import '../services/brand_helpers.dart';
import '../theme/dynamic_theme.dart';

enum LegalDocTab { privacy, terms, about }

/// Displays SalonFidèle's full, long-form Privacy Policy, Terms of Use (CGU),
/// and About section without exposing internal technical or security details.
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
                    s.paragraphs.any((p) => p.toLowerCase().contains(q)),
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
                  hintText: 'Rechercher dans le document...',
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
                : _buildDocumentView(filtered),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentView(List<_LegalSection> sections) {
    final isPrivacy = _tab == LegalDocTab.privacy;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
      children: [
        Text(
          isPrivacy
              ? 'Politique de confidentialité de SalonFidèle'
              : 'Conditions Générales d’Utilisation de SalonFidèle',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isPrivacy
              ? 'Dernière mise à jour : Décembre 2026 • Version 3.0'
              : 'Dernière mise à jour : Décembre 2026 • Version 3.0',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isPrivacy
              ? 'La confiance que vous accordez à SalonFidèle est essentielle pour nous. La présente Politique de confidentialité a pour objectif de vous expliquer, dans un langage clair et accessible, quelles informations sont recueillies lorsque vous utilisez notre application et nos services associés, pourquoi elles sont nécessaires, comment elles sont protégées et de quels droits vous disposez pour les maîtriser.'
              : 'Bienvenue sur SalonFidèle. Les présentes Conditions Générales d’Utilisation (ci-après les « CGU ») définissent les règles applicables à l’accès et à l’utilisation de notre plateforme par les professionnels de la coiffure, de la beauté, du bien-être et leurs équipes. Nous vous invitons à lire ce document attentivement avant d’utiliser le service.',
          style: const TextStyle(
            fontSize: 14.5,
            height: 1.65,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 22),
        if (sections.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'Aucun article ne correspond à votre recherche.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        for (final section in sections) ...[
          const Divider(height: 36),
          Text(
            section.title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          for (final paragraph in section.paragraphs) ...[
            Text(
              paragraph,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.65,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        const Divider(height: 36),
        Text(
          'SalonFidèle • Édité par Jordan Noussi',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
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
                  'Version ${AppReleaseInfo.currentVersionName} • Service professionnel',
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
                    height: 1.5,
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
                leading: Icon(Icons.verified_user_outlined),
                title: Text(
                  'Confidentialité & Protection',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Vos données sont traitées avec soin selon les standards professionnels en vigueur.',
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
                      'Bonjour, je vous contacte depuis « À propos » de SalonFidèle.',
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
  const _LegalSection(this.title, this.paragraphs);
  final String title;
  final List<String> paragraphs;
}

const List<_LegalSection> _privacySections = [
  _LegalSection(
    '1. Qui sommes-nous et que couvre cette politique ?',
    [
      'SalonFidèle est une application professionnelle éditée et développée par Jordan Noussi, dédiée à la gestion quotidienne et à la fidélisation de la clientèle des salons de coiffure, barbershops, instituts de beauté et espaces de soins.',
      'La présente politique s’applique à l’ensemble des services fournis sous la marque SalonFidèle, incluant l’application mobile destinée aux gérants et la carte de fidélité numérique accessible aux clients via QR Code. Elle décrit nos engagements vis-à-vis de vous en matière de respect de la vie privée et de transparence.',
      'Lorsque vous créez un compte pour votre salon, vous êtes invité à prendre connaissance de cette politique et à l’accepter avant d’utiliser la plateforme.',
    ],
  ),
  _LegalSection(
    '2. Rôles respectifs concernant les données',
    [
      'Concernant les informations relatives à votre compte professionnel (nom de votre établissement, coordonnées de contact, préférences d’affichage et suivi de votre abonnement), SalonFidèle agit en tant que responsable du traitement.',
      'Concernant les fiches clients que vous enregistrez dans votre espace (nom, prénom, préférences de prestations, historique de visites, points et récompenses), votre salon demeure le responsable principal auprès de sa propre clientèle. SalonFidèle agit alors comme prestataire de service afin de stocker et restituer ces informations selon vos instructions.',
      'Nous nous appuyons également sur des prestataires d’hébergement et de services numériques reconnus à l’échelle internationale, soumis à des engagements stricts de confidentialité et de conformité.',
    ],
  ),
  _LegalSection(
    '3. Quelles informations sont collectées ?',
    [
      'Nous limitons la collecte aux informations strictement utiles au bon fonctionnement de votre activité quotidienne. Nous ne demandons jamais d’informations superflues ou sans rapport avec l’usage du service.',
      'Informations relatives au salon : lorsque vous ouvrez un compte, nous recueillons le nom commercial de votre établissement, votre ville ou quartier, votre secteur d’activité, votre numéro de téléphone professionnel, ainsi que vos préférences visuelles (couleur principale et logo). Si vous choisissez d’indiquer votre emplacement sur la carte, les coordonnées associées sont enregistrées afin de faciliter l’orientation de vos clients.',
      'Informations relatives aux clients fidèles : selon ce que vous choisissez de saisir, une fiche client peut contenir un prénom ou un nom, un surnom éventuel, un numéro de téléphone facultatif, une note de préférence, un code de carte fidélité, l’historique des visites, le solde de points et les membres de la famille rattachés.',
      'Informations de gestion courante : l’application conserve également la liste de vos prestations et tarifs, vos encaissements, vos dépenses, votre stock de produits et, si vous l’activez, les prénoms de vos collaborateurs afin d’assurer le suivi de votre activité.',
      'Informations nécessaires à la continuité et au support : certaines informations techniques générales liées au fonctionnement du compte et de la synchronisation sont traitées dans le seul but de garantir la fiabilité du service, de prévenir les usages abusifs et d’assurer l’assistance clientèle.',
    ],
  ),
  _LegalSection(
    '4. Pourquoi utilisons-nous ces informations ?',
    [
      'Les informations recueillies servent exclusivement à vous fournir les fonctionnalités de SalonFidèle et à améliorer votre expérience au quotidien. Elles permettent notamment de créer et gérer votre espace professionnel, d’enregistrer vos ventes, de suivre vos dépenses et de vous alerter lorsque votre stock est bas.',
      'Elles sont également nécessaires pour faire fonctionner votre programme de fidélité (cumul de points, comptage de visites, récompenses offertes et parrainages), pour afficher votre carte fidélité numérique lorsqu’un client scanne votre QR Code et pour faciliter la prise de rendez-vous ou l’itinéraire vers votre salon.',
      'Enfin, ces informations nous aident à assurer le suivi de votre abonnement, à vous informer des mises à jour importantes de l’application, à lutter contre la fraude ou les abus et à répondre rapidement à vos demandes via notre support WhatsApp.',
    ],
  ),
  _LegalSection(
    '5. Partage et absence de vente de vos données',
    [
      'SalonFidèle ne vend, ne loue et n’échange jamais vos données personnelles ni celles de vos clients à des fins publicitaires ou commerciales. Vos informations restent strictement réservées à l’usage de votre salon et à l’exploitation légitime du service.',
      'Vos données ne peuvent être communiquées qu’à des prestataires techniques indispensables à l’hébergement et à la continuité du service, ou aux autorités compétentes si une obligation légale l’exige.',
      'Les messages ou annonces qui peuvent apparaître occasionnellement dans l’application proviennent uniquement de l’équipe officielle SalonFidèle et concernent la vie du service, les nouveautés ou l’accompagnement des gérants.',
    ],
  ),
  _LegalSection(
    '6. Autorisations demandées sur votre appareil',
    [
      'Pour vous offrir un confort d’utilisation optimal, certaines fonctionnalités peuvent solliciter une autorisation ponctuelle de votre téléphone. Vous restez libre d’accepter ou de refuser chacune de ces autorisations à tout moment dans les réglages de votre appareil.',
      'Localisation : utilisée uniquement lorsque vous choisissez volontairement d’indiquer l’emplacement de votre salon sur la carte. Elle n’est jamais suivie en arrière-plan.',
      'Photos et galerie : utilisée uniquement si vous décidez d’importer le logo de votre salon depuis votre téléphone.',
      'Connexion réseau : nécessaire pour sauvegarder vos informations à distance, afficher la carte et vérifier la disponibilité des mises à jour.',
    ],
  ),
  _LegalSection(
    '7. Utilisation hors connexion et conservation sur l’appareil',
    [
      'Parce que votre activité ne doit jamais s’arrêter en cas de coupure internet, SalonFidèle conserve une copie de travail de vos données directement sur votre téléphone. Cela vous permet de continuer à enregistrer vos clients et vos ventes normalement.',
      'Dès que votre appareil retrouve une connexion stable, vos dernières modifications sont automatiquement transmises afin que votre espace reste à jour.',
      'Si vous décidez de créer une copie de sauvegarde manuelle depuis les réglages, vous êtes responsable du lieu où vous choisissez de l’enregistrer ou de l’envoyer (par exemple dans vos notes privées ou votre messagerie personnelle).',
    ],
  ),
  _LegalSection(
    '8. Protection et sécurité de vos informations',
    [
      'Nous mettons en œuvre des mesures techniques et organisationnelles raisonnables et adaptées afin de préserver la confidentialité, l’intégrité et la disponibilité des données qui nous sont confiées contre tout accès non autorisé, perte accidentelle ou divulgation.',
      'Chaque salon dispose d’un espace strictement séparé des autres établissements. De votre côté, nous vous recommandons vivement de choisir un mot de passe robuste, de ne pas le partager avec des personnes non autorisées et de vous déconnecter lorsque vous n’utilisez plus un appareil partagé.',
      'Malgré tous nos efforts, aucun service numérique ne peut garantir un risque nul. Si vous constatez une activité inhabituelle sur votre compte, veuillez contacter immédiatement notre support.',
    ],
  ),
  _LegalSection(
    '9. Comptes famille et protection des mineurs',
    [
      'SalonFidèle permet à un salon de rattacher des enfants ou des proches à la fiche d’un client adulte (parent ou représentant légal) afin de regrouper les avantages fidélité au sein d’une même famille.',
      'Les informations associées se limitent au strict nécessaire (prénom et lien familial) et sont gérées sous la responsabilité du parent titulaire de la carte.',
    ],
  ),
  _LegalSection(
    '10. Durée de conservation des données',
    [
      'Les informations liées à votre salon sont conservées tant que votre compte demeure actif. En cas de fin d’abonnement ou d’inactivité prolongée, elles peuvent être conservées temporairement afin de vous permettre de reprendre votre activité sans tout recommencer, puis supprimées ou anonymisées sur simple demande.',
      'Les fiches clients que vous enregistrez restent présentes dans votre espace tant que vous choisissez de les conserver, ou jusqu’à la demande de suppression du client concerné.',
      'Certaines traces minimales nécessaires au respect de nos obligations légales, à la prévention des abus ou à la résolution de litiges peuvent être conservées pour la durée strictement requise.',
    ],
  ),
  _LegalSection(
    '11. Vos droits et comment les exercer',
    [
      'Vous gardez la maîtrise de vos informations personnelles. Conformément aux principes applicables en matière de protection des données (y compris la législation camerounaise en vigueur et les standards internationaux tels que le RGPD), vous disposez des droits d’accès, de rectification, de portabilité, d’opposition et d’effacement.',
      'Depuis l’application, vous pouvez à tout moment consulter et modifier les informations de votre salon, vos tarifs, vos règles de fidélité et les fiches de vos clients. Vous pouvez également copier une sauvegarde de vos données ou exporter vos rapports de caisse.',
      'Pour toute demande de suppression définitive de compte ou pour toute question relative à vos droits, il vous suffit de nous écrire via le support WhatsApp indiqué dans l’onglet « À propos ».',
    ],
  ),
  _LegalSection(
    '12. Évolution de cette politique',
    [
      'Nous sommes amenés à faire évoluer cette Politique de confidentialité afin de refléter les améliorations apportées à SalonFidèle ou les évolutions réglementaires. En cas de changement significatif, la date de mise à jour affichée en haut du document sera modifiée et les utilisateurs en seront informés dans l’application.',
    ],
  ),
  _LegalSection(
    '13. Nous contacter',
    [
      'Si vous avez des questions, des remarques ou des préoccupations concernant la gestion de vos données personnelles, vous pouvez contacter directement l’éditeur de SalonFidèle (Jordan Noussi) via le bouton Support WhatsApp disponible dans l’onglet « À propos » ou depuis l’écran de connexion.',
    ],
  ),
];

const List<_LegalSection> _termsSections = [
  _LegalSection(
    '1. Objet et acceptation',
    [
      'Les présentes Conditions Générales d’Utilisation régissent l’accès à SalonFidèle et l’ensemble des services associés proposés aux gérants de salons, barbershops et instituts de beauté.',
      'La création d’un compte professionnel implique l’acceptation pleine et entière des présentes CGU ainsi que de la Politique de confidentialité.',
    ],
  ),
  _LegalSection(
    '2. Inscription, essai gratuit et abonnements',
    [
      'Chaque nouvel établissement peut bénéficier d’une période d’essai gratuite selon les conditions affichées lors de l’inscription. Cet essai est limité à un seul compte par établissement.',
      'À la fin de la période d’essai, la poursuite de l’utilisation de l’application nécessite le renouvellement d’un abonnement actif aux tarifs communiqués par l’administration SalonFidèle.',
    ],
  ),
  _LegalSection(
    '3. Bonne utilisation et responsabilité du compte',
    [
      'Vous êtes responsable des informations que vous saisissez dans votre espace, de la confidentialité de vos identifiants et de l’usage qui est fait de votre compte par votre équipe.',
      'Toute utilisation abusive, frauduleuse, contraire à la loi ou portant atteinte au bon fonctionnement du service peut entraîner la suspension ou la fermeture définitive du compte concerné.',
    ],
  ),
  _LegalSection(
    '4. Disponibilité, maintenance et mises à jour',
    [
      'Nous mettons tout en œuvre pour assurer un service fiable, accessible et régulièrement amélioré. Des interruptions temporaires peuvent toutefois survenir pour maintenance ou en cas de problème réseau indépendant de notre volonté.',
      'Des mises à jour de l’application sont proposées régulièrement afin d’apporter de nouvelles fonctionnalités et de maintenir la qualité du service.',
    ],
  ),
  _LegalSection(
    '5. Propriété intellectuelle',
    [
      'Le nom SalonFidèle, son identité visuelle, ses contenus et l’ensemble de l’application demeurent la propriété exclusive de Jordan Noussi.',
      'Le nom commercial de votre salon, votre logo et les données relatives à votre clientèle vous appartiennent entièrement.',
    ],
  ),
  _LegalSection(
    '6. Résiliation et support',
    [
      'Vous pouvez cesser d’utiliser SalonFidèle à tout moment et sauvegarder vos données avant votre départ. Pour toute question, demande d’assistance ou de résiliation, notre support reste joignable via WhatsApp depuis l’application.',
    ],
  ),
];
