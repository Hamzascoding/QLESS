import 'package:flutter/material.dart';

/// Réglages de l'application partagés par tous les écrans :
/// langue (fr / ar / en) et notifications. Mémorisés dans users/{uid} (voir UserSettingsService).
class AppSettings {
  static const supportedLocales = [Locale('fr'), Locale('ar'), Locale('en')];

  /// Nom de chaque langue, écrit dans cette langue (sélecteurs de langue).
  static const languageNames = {'fr': 'Français', 'ar': 'العربية', 'en': 'English'};

  /// Langue affichée. Avant la connexion : langue du téléphone si arabe ou anglais, sinon français.
  static final locale = ValueNotifier<Locale>(const Locale('fr'));

  /// Notifications « votre tour » activées.
  static final notifications = ValueNotifier<bool>(true);

  static void initFromDevice(Locale device) {
    final code = device.languageCode;
    locale.value = Locale(languageNames.containsKey(code) ? code : 'fr');
  }
}

/// Textes de l'application. Une classe par langue : le compilateur signale tout texte manquant.
abstract class AppText {
  const AppText();

  static AppText of(BuildContext context) => forCode(Localizations.localeOf(context).languageCode);
  static AppText forCode(String code) => switch (code) {
        'ar' => const _Ar(),
        'en' => const _En(),
        _ => const _Fr(),
      };

  /// Pour le code sans contexte (notifications).
  static AppText get current => forCode(AppSettings.locale.value.languageCode);

  // Connexion
  String get welcome;
  String get loginSubtitle;
  String get registerSubtitle;
  String get nameLabel;
  String get emailLabel;
  String get passwordLabel;
  String get createAccount;
  String get signIn;
  String get haveAccount;
  String get noAccount;
  String get errName;
  String get errEmail;
  String get errPasswordShort;
  String get errGeneric;
  String authMessage(String code);

  // Navigation
  String get navHome;
  String get navTickets;
  String get navProfile;

  // Accueil
  String hello(String name);
  String get defaultName;
  String activeTicket(String label, String service);
  String get searchHint;
  String get categoryAll;
  /// Groupe des établissements sans catégorie.
  String get categoryOther;
  String category(String value);
  String get errLoadEstablishments;
  String get noEstablishmentFound;
  String get noEstablishments;
  String get seedDemo;
  String error(Object e);
  String get open;
  String get closed;

  // Établissement et confirmation
  String get servicesAvailable;
  String get errLoadServices;
  String get noService;
  String peopleInQueue(int n);
  String get queueClosed;
  /// « 2/3 services ouverts » : services qu'au moins un guichet ouvert traite.
  String servicesOpen(int open, int total);
  String get noServiceOpen;
  /// Le citoyen a déjà un ticket actif dans ce service.
  String ticketHere(String label);
  String get seeMyTicket;
  String get takeTicket;
  String get establishmentClosed;
  String get confirmTitle;
  String get estimatedWait;
  String get byCurrentQueue;
  String get ahead;
  String get peopleWaiting;
  String get confirmTicket;
  String get cancel;
  String get errCreateTicket;
  String minutes(int n);
  String ticketError(String code);

  // Mon ticket
  String get myTicket;
  String get errLoadTicket;
  String get position;
  String get wait;
  String get nowServing;
  String get queueProgress;
  String get realtime;
  String get cancelMyTicket;
  String get ticketCancelled;
  String get ticketDone;
  String get ticketAbsent;
  String inService(String? guichet);
  String get cancelTitle;
  String cancelBody(String label);
  String get no;
  String get yesCancel;
  String get noConnection;
  String get yourTurn;
  String get turnSoon;
  String goToCounter(String label, String? guichet);
  String peopleBefore(int n);
  String notifPeopleBefore(int n);

  // Mes tickets
  String get tabCurrent;
  String get tabHistory;
  String get errLoadTickets;
  String get noCurrent;
  String get noHistory;
  String get justNow;

  // Statuts
  String get statusWaiting;
  String get statusCalled;
  String get statusInService;
  String get statusDone;
  String get statusCancelled;
  String get statusAbsent;

  // Profil
  String get account;
  String get settings;
  String get support;
  String get editName;
  String get save;
  String get nameSaved;
  String get language;
  String get notifications;
  String get notificationsHint;
  String get changePassword;
  String resetSent(String email);
  String get help;
  List<(String, String)> get helpItems;
  String get feedback;
  String get feedbackHint;
  String get send;
  String get feedbackThanks;
  String get signOut;
  String get close;
}

class _Fr extends AppText {
  const _Fr();

  @override String get welcome => 'Bienvenue sur QLESS';
  @override String get loginSubtitle => 'Prenez votre ticket sans vous déplacer.';
  @override String get registerSubtitle => 'Créez votre compte citoyen.';
  @override String get nameLabel => 'Nom';
  @override String get emailLabel => 'E-mail';
  @override String get passwordLabel => 'Mot de passe';
  @override String get createAccount => 'Créer mon compte';
  @override String get signIn => 'Se connecter';
  @override String get haveAccount => 'Déjà un compte ? Se connecter';
  @override String get noAccount => 'Pas de compte ? Créer un compte';
  @override String get errName => 'Indiquez votre nom.';
  @override String get errEmail => 'Adresse e-mail invalide.';
  @override String get errPasswordShort => 'Mot de passe trop court (6 caractères minimum).';
  @override String get errGeneric => 'Une erreur est survenue. Réessayez.';
  @override
  String authMessage(String code) => switch (code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'Mot de passe incorrect. Réessayez ou créez un compte.',
        'invalid-email' => 'Adresse e-mail invalide.',
        'email-already-in-use' => 'Un compte existe déjà avec cet e-mail.',
        'weak-password' => 'Mot de passe trop court (6 caractères minimum).',
        'network-request-failed' => 'Pas de connexion internet. Réessayez.',
        'too-many-requests' => 'Trop de tentatives. Patientez un instant.',
        _ => 'Une erreur est survenue ($code).',
      };

  @override String get navHome => 'Accueil';
  @override String get navTickets => 'Mes tickets';
  @override String get navProfile => 'Profil';

  @override String hello(String name) => 'Bonjour, $name';
  @override String get defaultName => 'citoyen';
  @override String activeTicket(String label, String service) => 'Ticket $label · $service';
  @override String get searchHint => 'Rechercher un établissement';
  @override String get categoryAll => 'Tous';
  @override String get categoryOther => 'Autres';
  @override String category(String value) => value;
  @override String get errLoadEstablishments => 'Impossible de charger les établissements.';
  @override String get noEstablishmentFound => 'Aucun établissement trouvé.';
  @override String get noEstablishments => 'Aucun établissement pour le moment.';
  @override String get seedDemo => 'Ajouter des données de démonstration';
  @override String error(Object e) => 'Erreur : $e';
  @override String get open => 'Ouvert';
  @override String get closed => 'Fermé';

  @override String get servicesAvailable => 'Services disponibles';
  @override String get errLoadServices => 'Impossible de charger les services.';
  @override String get noService => 'Aucun service disponible.';
  @override String peopleInQueue(int n) => '$n personne${n > 1 ? 's' : ''} en file';
  @override String get queueClosed => 'File fermée pour le moment';
  @override String servicesOpen(int open, int total) =>
      '$open/$total service${total > 1 ? 's' : ''} ouvert${open > 1 ? 's' : ''}';
  @override String get noServiceOpen => 'Aucun service ouvert';
  @override String ticketHere(String label) => 'Vous avez un ticket ici : $label';
  @override String get seeMyTicket => 'Voir mon ticket';
  @override String get takeTicket => 'Prendre un ticket';
  @override String get establishmentClosed => 'Cet établissement est fermé.';
  @override String get confirmTitle => 'Confirmer votre ticket';
  @override String get estimatedWait => 'Attente estimée';
  @override String get byCurrentQueue => 'Selon la file actuelle';
  @override String get ahead => 'Devant vous';
  @override String get peopleWaiting => 'Personnes en attente';
  @override String get confirmTicket => 'Confirmer le ticket';
  @override String get cancel => 'Annuler';
  @override String get errCreateTicket => 'Impossible de créer le ticket. Réessayez.';
  @override String minutes(int n) => '~$n min';
  @override
  String ticketError(String code) => switch (code) {
        'not-signed-in' => 'Vous devez être connecté.',
        'queue-closed' => 'Cette file est fermée pour le moment.',
        'already-active' => 'Vous avez déjà un ticket actif pour ce service.',
        'not-found' => 'Ticket introuvable.',
        'not-owner' => 'Ce ticket ne vous appartient pas.',
        'cannot-cancel' => 'Ce ticket ne peut plus être annulé.',
        _ => 'Une erreur est survenue. Réessayez.',
      };

  @override String get myTicket => 'Mon ticket';
  @override String get errLoadTicket => 'Impossible de charger le ticket.';
  @override String get position => 'Position';
  @override String get wait => 'Attente';
  @override String get nowServing => 'En cours';
  @override String get queueProgress => 'Progression de la file';
  @override String get realtime => 'Mise à jour en temps réel';
  @override String get cancelMyTicket => 'Annuler mon ticket';
  @override String get ticketCancelled => 'Ce ticket a été annulé.';
  @override String get ticketDone => 'Ce ticket est terminé.';
  @override String get ticketAbsent => 'Vous étiez absent lors de l\'appel. Prenez un nouveau ticket si besoin.';
  @override String inService(String? guichet) => 'Vous êtes en cours de service${guichet == null ? '' : ' au $guichet'}.';
  @override String get cancelTitle => 'Annuler le ticket ?';
  @override String cancelBody(String label) => 'Le ticket $label sera annulé et vous perdrez votre place.';
  @override String get no => 'Non';
  @override String get yesCancel => 'Oui, annuler';
  @override String get noConnection => 'Pas de connexion. Réessayez.';
  @override String get yourTurn => 'C\'est votre tour !';
  @override String get turnSoon => 'Votre tour approche';
  @override String goToCounter(String label, String? guichet) =>
      'Ticket $label : présentez-vous ${guichet == null ? 'au guichet' : 'au $guichet'}.';
  @override
  String notifPeopleBefore(int n) => n <= 0
      ? 'Vous êtes le prochain. Rendez-vous au guichet.'
      : 'Plus que $n personne${n > 1 ? 's' : ''} avant vous.';
  @override
  String peopleBefore(int n) => n <= 0
      ? 'Vous êtes le prochain. Rendez-vous au guichet.'
      : 'Plus que $n personne${n > 1 ? 's' : ''} avant vous. Rendez-vous bientôt au guichet.';

  @override String get tabCurrent => 'En cours';
  @override String get tabHistory => 'Historique';
  @override String get errLoadTickets => 'Impossible de charger vos tickets.';
  @override String get noCurrent => 'Aucun ticket en cours.';
  @override String get noHistory => 'Aucun ticket dans l\'historique.';
  @override String get justNow => 'À l\'instant';

  @override String get statusWaiting => 'En attente';
  @override String get statusCalled => 'Appelé';
  @override String get statusInService => 'En service';
  @override String get statusDone => 'Terminé';
  @override String get statusCancelled => 'Annulé';
  @override String get statusAbsent => 'Absent';

  @override String get account => 'Compte';
  @override String get settings => 'Paramètres';
  @override String get support => 'Assistance';
  @override String get editName => 'Modifier le nom';
  @override String get save => 'Enregistrer';
  @override String get nameSaved => 'Nom enregistré.';
  @override String get language => 'Langue';
  @override String get notifications => 'Notifications';
  @override String get notificationsHint => 'Alerte quand votre tour approche ou arrive.';
  @override String get changePassword => 'Changer le mot de passe';
  @override String resetSent(String email) => 'Un e-mail de réinitialisation a été envoyé à $email.';
  @override String get help => 'Aide';
  @override
  List<(String, String)> get helpItems => const [
        ('Comment prendre un ticket ?',
            'Choisissez un établissement, sélectionnez un service, appuyez sur « Prendre un ticket » puis confirmez.'),
        ('Comment est calculée l\'attente ?',
            'Nombre de personnes devant vous × temps moyen du service. C\'est une estimation.'),
        ('Quand suis-je prévenu ?',
            'Quand 3 personnes ou moins sont devant vous, puis quand un guichet vous appelle. L\'application doit être ouverte ou en arrière-plan.'),
        ('Puis-je annuler ?',
            'Oui, tant que le ticket est en attente : ouvrez « Mon ticket » puis « Annuler mon ticket ».'),
        ('Et si je suis absent à l\'appel ?',
            'Le guichet peut marquer votre ticket « Absent ». Prenez alors un nouveau ticket.'),
      ];
  @override String get feedback => 'Donner votre avis';
  @override String get feedbackHint => 'Votre message…';
  @override String get send => 'Envoyer';
  @override String get feedbackThanks => 'Merci pour votre avis !';
  @override String get signOut => 'Se déconnecter';
  @override String get close => 'Fermer';
}

class _Ar extends AppText {
  const _Ar();

  @override String get welcome => 'مرحبًا بك في QLESS';
  @override String get loginSubtitle => 'احصل على تذكرتك دون أن تتنقّل.';
  @override String get registerSubtitle => 'أنشئ حسابك كمواطن.';
  @override String get nameLabel => 'الاسم';
  @override String get emailLabel => 'البريد الإلكتروني';
  @override String get passwordLabel => 'كلمة المرور';
  @override String get createAccount => 'إنشاء حسابي';
  @override String get signIn => 'تسجيل الدخول';
  @override String get haveAccount => 'لديك حساب؟ سجّل الدخول';
  @override String get noAccount => 'ليس لديك حساب؟ أنشئ حسابًا';
  @override String get errName => 'أدخل اسمك.';
  @override String get errEmail => 'عنوان البريد الإلكتروني غير صالح.';
  @override String get errPasswordShort => 'كلمة المرور قصيرة جدًا (6 أحرف على الأقل).';
  @override String get errGeneric => 'حدث خطأ. حاول مرة أخرى.';
  @override
  String authMessage(String code) => switch (code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'كلمة المرور غير صحيحة. حاول مرة أخرى أو أنشئ حسابًا.',
        'invalid-email' => 'عنوان البريد الإلكتروني غير صالح.',
        'email-already-in-use' => 'يوجد حساب بهذا البريد الإلكتروني.',
        'weak-password' => 'كلمة المرور قصيرة جدًا (6 أحرف على الأقل).',
        'network-request-failed' => 'لا يوجد اتصال بالإنترنت. حاول مرة أخرى.',
        'too-many-requests' => 'محاولات كثيرة. انتظر قليلًا.',
        _ => 'حدث خطأ ($code).',
      };

  @override String get navHome => 'الرئيسية';
  @override String get navTickets => 'تذاكري';
  @override String get navProfile => 'حسابي';

  @override String hello(String name) => 'مرحبًا، $name';
  @override String get defaultName => 'مواطن';
  @override String activeTicket(String label, String service) => 'التذكرة $label · $service';
  @override String get searchHint => 'ابحث عن مؤسسة';
  @override String get categoryAll => 'الكل';
  @override String get categoryOther => 'أخرى';
  @override
  String category(String value) => switch (value) {
        'Mairie' => 'البلدية',
        'Poste' => 'البريد',
        'Santé' => 'الصحة',
        _ => value,
      };
  @override String get errLoadEstablishments => 'تعذّر تحميل المؤسسات.';
  @override String get noEstablishmentFound => 'لم يتم العثور على أي مؤسسة.';
  @override String get noEstablishments => 'لا توجد مؤسسات حاليًا.';
  @override String get seedDemo => 'إضافة بيانات تجريبية';
  @override String error(Object e) => 'خطأ: $e';
  @override String get open => 'مفتوح';
  @override String get closed => 'مغلق';

  @override String get servicesAvailable => 'الخدمات المتاحة';
  @override String get errLoadServices => 'تعذّر تحميل الخدمات.';
  @override String get noService => 'لا توجد خدمة متاحة.';
  @override
  String peopleInQueue(int n) => switch (n) {
        0 => 'لا أحد في الانتظار',
        1 => 'شخص واحد في الانتظار',
        2 => 'شخصان في الانتظار',
        <= 10 => '$n أشخاص في الانتظار',
        _ => '$n شخصًا في الانتظار',
      };
  @override String get queueClosed => 'الطابور مغلق حاليًا';
  @override String servicesOpen(int open, int total) => 'الخدمات المفتوحة: $open/$total';
  @override String get noServiceOpen => 'لا توجد خدمة مفتوحة';
  @override String ticketHere(String label) => 'لديك تذكرة هنا: $label';
  @override String get seeMyTicket => 'عرض تذكرتي';
  @override String get takeTicket => 'احصل على تذكرة';
  @override String get establishmentClosed => 'هذه المؤسسة مغلقة.';
  @override String get confirmTitle => 'تأكيد تذكرتك';
  @override String get estimatedWait => 'مدة الانتظار المقدّرة';
  @override String get byCurrentQueue => 'حسب الطابور الحالي';
  @override String get ahead => 'أمامك';
  @override String get peopleWaiting => 'أشخاص في الانتظار';
  @override String get confirmTicket => 'تأكيد التذكرة';
  @override String get cancel => 'إلغاء';
  @override String get errCreateTicket => 'تعذّر إنشاء التذكرة. حاول مرة أخرى.';
  @override String minutes(int n) => '~$n د';
  @override
  String ticketError(String code) => switch (code) {
        'not-signed-in' => 'يجب تسجيل الدخول.',
        'queue-closed' => 'هذا الطابور مغلق حاليًا.',
        'already-active' => 'لديك تذكرة نشطة لهذه الخدمة.',
        'not-found' => 'التذكرة غير موجودة.',
        'not-owner' => 'هذه التذكرة ليست لك.',
        'cannot-cancel' => 'لم يعد بالإمكان إلغاء هذه التذكرة.',
        _ => 'حدث خطأ. حاول مرة أخرى.',
      };

  @override String get myTicket => 'تذكرتي';
  @override String get errLoadTicket => 'تعذّر تحميل التذكرة.';
  @override String get position => 'الترتيب';
  @override String get wait => 'الانتظار';
  @override String get nowServing => 'الرقم الحالي';
  @override String get queueProgress => 'تقدّم الطابور';
  @override String get realtime => 'تحديث مباشر';
  @override String get cancelMyTicket => 'إلغاء تذكرتي';
  @override String get ticketCancelled => 'تم إلغاء هذه التذكرة.';
  @override String get ticketDone => 'انتهت هذه التذكرة.';
  @override String get ticketAbsent => 'كنت غائبًا عند النداء. خذ تذكرة جديدة عند الحاجة.';
  @override String inService(String? guichet) => 'أنت الآن قيد الخدمة${guichet == null ? '' : ' في $guichet'}.';
  @override String get cancelTitle => 'إلغاء التذكرة؟';
  @override String cancelBody(String label) => 'سيتم إلغاء التذكرة $label وستفقد مكانك.';
  @override String get no => 'لا';
  @override String get yesCancel => 'نعم، إلغاء';
  @override String get noConnection => 'لا يوجد اتصال. حاول مرة أخرى.';
  @override String get yourTurn => 'حان دورك!';
  @override String get turnSoon => 'اقترب دورك';
  @override String goToCounter(String label, String? guichet) =>
      'التذكرة $label: توجّه إلى ${guichet ?? 'الشبّاك'}.';
  @override
  String notifPeopleBefore(int n) => switch (n) {
        <= 0 => 'أنت التالي. توجّه إلى الشبّاك.',
        1 => 'بقي أمامك شخص واحد.',
        2 => 'بقي أمامك شخصان.',
        _ => 'بقي أمامك $n أشخاص.',
      };
  @override
  String peopleBefore(int n) => switch (n) {
        <= 0 => 'أنت التالي. توجّه إلى الشبّاك.',
        1 => 'بقي أمامك شخص واحد. توجّه قريبًا إلى الشبّاك.',
        2 => 'بقي أمامك شخصان. توجّه قريبًا إلى الشبّاك.',
        _ => 'بقي أمامك $n أشخاص. توجّه قريبًا إلى الشبّاك.',
      };

  @override String get tabCurrent => 'الحالية';
  @override String get tabHistory => 'السجل';
  @override String get errLoadTickets => 'تعذّر تحميل تذاكرك.';
  @override String get noCurrent => 'لا توجد تذاكر حالية.';
  @override String get noHistory => 'لا توجد تذاكر في السجل.';
  @override String get justNow => 'الآن';

  @override String get statusWaiting => 'في الانتظار';
  @override String get statusCalled => 'تم النداء';
  @override String get statusInService => 'قيد الخدمة';
  @override String get statusDone => 'منتهية';
  @override String get statusCancelled => 'ملغاة';
  @override String get statusAbsent => 'غائب';

  @override String get account => 'الحساب';
  @override String get settings => 'الإعدادات';
  @override String get support => 'الدعم';
  @override String get editName => 'تعديل الاسم';
  @override String get save => 'حفظ';
  @override String get nameSaved => 'تم حفظ الاسم.';
  @override String get language => 'اللغة';
  @override String get notifications => 'الإشعارات';
  @override String get notificationsHint => 'تنبيه عند اقتراب دورك أو حلوله.';
  @override String get changePassword => 'تغيير كلمة المرور';
  @override String resetSent(String email) => 'تم إرسال رسالة إعادة تعيين كلمة المرور إلى $email.';
  @override String get help => 'مساعدة';
  @override
  List<(String, String)> get helpItems => const [
        ('كيف أحصل على تذكرة؟', 'اختر مؤسسة، ثم خدمة، واضغط على «احصل على تذكرة» ثم أكّد.'),
        ('كيف تُحسب مدة الانتظار؟', 'عدد الأشخاص أمامك × متوسط مدة الخدمة. إنها مدة تقديرية.'),
        ('متى يصلني تنبيه؟',
            'عندما يبقى أمامك 3 أشخاص أو أقل، ثم عندما يناديك الشبّاك. يجب أن يكون التطبيق مفتوحًا أو في الخلفية.'),
        ('هل يمكنني الإلغاء؟', 'نعم، ما دامت التذكرة في الانتظار: افتح «تذكرتي» ثم «إلغاء تذكرتي».'),
        ('ماذا لو كنت غائبًا عند النداء؟', 'قد يسجّل الشبّاك تذكرتك «غائب». خذ عندها تذكرة جديدة.'),
      ];
  @override String get feedback => 'أرسل ملاحظاتك';
  @override String get feedbackHint => 'رسالتك…';
  @override String get send => 'إرسال';
  @override String get feedbackThanks => 'شكرًا على ملاحظاتك!';
  @override String get signOut => 'تسجيل الخروج';
  @override String get close => 'إغلاق';
}


class _En extends AppText {
  const _En();

  @override String get welcome => 'Welcome to QLESS';
  @override String get loginSubtitle => 'Get your ticket without going there.';
  @override String get registerSubtitle => 'Create your citizen account.';
  @override String get nameLabel => 'Name';
  @override String get emailLabel => 'Email';
  @override String get passwordLabel => 'Password';
  @override String get createAccount => 'Create my account';
  @override String get signIn => 'Sign in';
  @override String get haveAccount => 'Already have an account? Sign in';
  @override String get noAccount => 'No account? Create one';
  @override String get errName => 'Enter your name.';
  @override String get errEmail => 'Invalid email address.';
  @override String get errPasswordShort => 'Password too short (at least 6 characters).';
  @override String get errGeneric => 'Something went wrong. Try again.';
  @override
  String authMessage(String code) => switch (code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'Incorrect password. Try again or create an account.',
        'invalid-email' => 'Invalid email address.',
        'email-already-in-use' => 'An account already exists with this email.',
        'weak-password' => 'Password too short (at least 6 characters).',
        'network-request-failed' => 'No internet connection. Try again.',
        'too-many-requests' => 'Too many attempts. Please wait a moment.',
        _ => 'Something went wrong ($code).',
      };

  @override String get navHome => 'Home';
  @override String get navTickets => 'My tickets';
  @override String get navProfile => 'Profile';

  @override String hello(String name) => 'Hello, $name';
  @override String get defaultName => 'citizen';
  @override String activeTicket(String label, String service) => 'Ticket $label · $service';
  @override String get searchHint => 'Search for an establishment';
  @override String get categoryAll => 'All';
  @override String get categoryOther => 'Other';
  @override
  String category(String value) => switch (value) {
        'Mairie' => 'Town hall',
        'Poste' => 'Post office',
        'Santé' => 'Health',
        _ => value,
      };
  @override String get errLoadEstablishments => 'Could not load establishments.';
  @override String get noEstablishmentFound => 'No establishment found.';
  @override String get noEstablishments => 'No establishments yet.';
  @override String get seedDemo => 'Add demo data';
  @override String error(Object e) => 'Error: $e';
  @override String get open => 'Open';
  @override String get closed => 'Closed';

  @override String get servicesAvailable => 'Available services';
  @override String get errLoadServices => 'Could not load services.';
  @override String get noService => 'No service available.';
  @override String peopleInQueue(int n) => '$n ${n == 1 ? 'person' : 'people'} in queue';
  @override String get queueClosed => 'Queue closed for now';
  @override String servicesOpen(int open, int total) =>
      '$open/$total service${total == 1 ? '' : 's'} open';
  @override String get noServiceOpen => 'No service open';
  @override String ticketHere(String label) => 'You have a ticket here: $label';
  @override String get seeMyTicket => 'See my ticket';
  @override String get takeTicket => 'Take a ticket';
  @override String get establishmentClosed => 'This establishment is closed.';
  @override String get confirmTitle => 'Confirm your ticket';
  @override String get estimatedWait => 'Estimated wait';
  @override String get byCurrentQueue => 'Based on the current queue';
  @override String get ahead => 'Ahead of you';
  @override String get peopleWaiting => 'People waiting';
  @override String get confirmTicket => 'Confirm ticket';
  @override String get cancel => 'Cancel';
  @override String get errCreateTicket => 'Could not create the ticket. Try again.';
  @override String minutes(int n) => '~$n min';
  @override
  String ticketError(String code) => switch (code) {
        'not-signed-in' => 'You must be signed in.',
        'queue-closed' => 'This queue is closed for now.',
        'already-active' => 'You already have an active ticket for this service.',
        'not-found' => 'Ticket not found.',
        'not-owner' => 'This ticket is not yours.',
        'cannot-cancel' => 'This ticket can no longer be cancelled.',
        _ => 'Something went wrong. Try again.',
      };

  @override String get myTicket => 'My ticket';
  @override String get errLoadTicket => 'Could not load the ticket.';
  @override String get position => 'Position';
  @override String get wait => 'Wait';
  @override String get nowServing => 'Now serving';
  @override String get queueProgress => 'Queue progress';
  @override String get realtime => 'Updated in real time';
  @override String get cancelMyTicket => 'Cancel my ticket';
  @override String get ticketCancelled => 'This ticket was cancelled.';
  @override String get ticketDone => 'This ticket is complete.';
  @override String get ticketAbsent => 'You were absent when called. Take a new ticket if needed.';
  @override String inService(String? guichet) => 'You are being served${guichet == null ? '' : ' at $guichet'}.';
  @override String get cancelTitle => 'Cancel the ticket?';
  @override String cancelBody(String label) => 'Ticket $label will be cancelled and you will lose your place.';
  @override String get no => 'No';
  @override String get yesCancel => 'Yes, cancel';
  @override String get noConnection => 'No connection. Try again.';
  @override String get yourTurn => 'It\'s your turn!';
  @override String get turnSoon => 'Your turn is coming up';
  @override String goToCounter(String label, String? guichet) =>
      'Ticket $label: go to ${guichet ?? 'the counter'}.';
  @override
  String notifPeopleBefore(int n) => n <= 0
      ? 'You are next. Go to the counter.'
      : 'Only $n ${n == 1 ? 'person' : 'people'} ahead of you.';
  @override
  String peopleBefore(int n) => n <= 0
      ? 'You are next. Go to the counter.'
      : 'Only $n ${n == 1 ? 'person' : 'people'} ahead of you. Head to the counter soon.';

  @override String get tabCurrent => 'Current';
  @override String get tabHistory => 'History';
  @override String get errLoadTickets => 'Could not load your tickets.';
  @override String get noCurrent => 'No current tickets.';
  @override String get noHistory => 'No tickets in history.';
  @override String get justNow => 'Just now';

  @override String get statusWaiting => 'Waiting';
  @override String get statusCalled => 'Called';
  @override String get statusInService => 'Being served';
  @override String get statusDone => 'Done';
  @override String get statusCancelled => 'Cancelled';
  @override String get statusAbsent => 'Absent';

  @override String get account => 'Account';
  @override String get settings => 'Settings';
  @override String get support => 'Support';
  @override String get editName => 'Edit name';
  @override String get save => 'Save';
  @override String get nameSaved => 'Name saved.';
  @override String get language => 'Language';
  @override String get notifications => 'Notifications';
  @override String get notificationsHint => 'Alert when your turn is near or has come.';
  @override String get changePassword => 'Change password';
  @override String resetSent(String email) => 'A password reset email was sent to $email.';
  @override String get help => 'Help';
  @override
  List<(String, String)> get helpItems => const [
        ('How do I take a ticket?',
            'Choose an establishment, select a service, tap "Take a ticket" and confirm.'),
        ('How is the wait calculated?',
            'Number of people ahead of you × the service\'s average time. It is an estimate.'),
        ('When am I notified?',
            'When 3 or fewer people are ahead of you, then when a counter calls you. The app must be open or in the background.'),
        ('Can I cancel?',
            'Yes, while the ticket is waiting: open "My ticket" then "Cancel my ticket".'),
        ('What if I am absent when called?',
            'The counter may mark your ticket "Absent". Then take a new ticket.'),
      ];
  @override String get feedback => 'Give feedback';
  @override String get feedbackHint => 'Your message…';
  @override String get send => 'Send';
  @override String get feedbackThanks => 'Thanks for your feedback!';
  @override String get signOut => 'Sign out';
  @override String get close => 'Close';
}
