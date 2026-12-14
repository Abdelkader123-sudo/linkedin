// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'تتبع GPS';

  @override
  String get homeGreeting => 'مرحبًا!';

  @override
  String get homeTab => 'الرئيسية';

  @override
  String get languageFrench => 'الفرنسية';

  @override
  String get languageArabic => 'العربية';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get languageSelection => 'اختيار اللغة';

  @override
  String get identifyCollarTitle => 'تحديد الطوق';

  @override
  String get identifyCollarSubtitle => 'اعثر على طوقك بسهولة';

  @override
  String get identifyCollarBluetoothPending => 'في انتظار البلوتوث';

  @override
  String get identifyCollarIntroTitle => 'التعرّف على الطوق عبر البلوتوث';

  @override
  String get identifyCollarIntro =>
      'أدخل الرقم الموجود على طوقك لبدء البحث عنه بالقرب منك.';

  @override
  String get identifyCollarNumber => 'رقم الطوق';

  @override
  String get identifyCollarExample => 'مثال: 50';

  @override
  String get identifyCollarSearch => 'ابحث عن الطوق';

  @override
  String get identifyCollarSearchInProgress => 'جارٍ البحث عن الطوق…';

  @override
  String get identifyCollarInvalidNumber => 'أدخل رقمًا من 0 إلى 999.';

  @override
  String identifyCollarScanning(Object name) {
    return 'جارٍ البحث عن $name…';
  }

  @override
  String get identifyCollarScanDuration =>
      'قد يستغرق البحث حتى 5 دقائق. اقترب من الحيوانات.';

  @override
  String identifyCollarDetected(Object name) {
    return 'تم اكتشاف $name';
  }

  @override
  String get identifyCollarVeryClose => 'قريب جدًا';

  @override
  String get identifyCollarClose => 'قريب';

  @override
  String get identifyCollarFar => 'بعيد';

  @override
  String get identifyCollarNotDetectedTitle => 'لم يتم العثور على الطوق';

  @override
  String get identifyCollarNotDetected =>
      'تحقق من الرقم، واقترب من الطوق، ثم حرّكه لتنشيط البلوتوث وأعد البحث.';

  @override
  String get identifyCollarRetry => 'إعادة البحث';

  @override
  String get identifyCollarConfirmAnimal => 'هذا هو الحيوان المقصود';

  @override
  String get identifyCollarChooseAnimal => 'اختر الحيوان لربطه بالطوق';

  @override
  String get identifyCollarNoAnimals =>
      'لا توجد حيوانات موجودة للاختيار من القائمة.';

  @override
  String get identifyCollarAssociationFailed => 'تعذر ربط الطوق.';

  @override
  String get identifyCollarRetryAssociation => 'إعادة محاولة الربط';

  @override
  String get identifyCollarPermissionDenied =>
      'يلزم السماح باستخدام البلوتوث للبحث عن الطوق.';

  @override
  String get identifyCollarPermissionSettings =>
      'تم رفض إذن البلوتوث. اسمح به من إعدادات التطبيق.';

  @override
  String get identifyCollarOpenSettings => 'فتح الإعدادات';

  @override
  String get identifyCollarSettingsFailed => 'تعذر فتح إعدادات التطبيق.';

  @override
  String get identifyCollarBluetoothOff => 'البلوتوث متوقف.';

  @override
  String get identifyCollarEnableBluetooth => 'تشغيل البلوتوث';

  @override
  String get identifyCollarBluetoothEnableFailed =>
      'تعذر تشغيل البلوتوث. شغّله من إعدادات الهاتف.';

  @override
  String get identifyCollarScanError => 'فشل البحث عبر البلوتوث.';

  @override
  String get identifyCollarUnsupported =>
      'هذا الهاتف لا يدعم البحث المطلوب عبر البلوتوث.';

  @override
  String identifyCollarAssociated(Object animalId) {
    return 'تم حفظ الصورة وربط الطوق بالحيوان $animalId.';
  }

  @override
  String get manageUsers => 'إدارة المستخدمين';

  @override
  String get usersSubtitle => 'أدِر مستخدمي تطبيقك';

  @override
  String get usersTitle => 'المستخدمون';

  @override
  String get usersSearch => 'ابحث عن مستخدم...';

  @override
  String get usersClientRole => 'العميل';

  @override
  String get usersAccessiblePages => 'الصفحات المتاحة';

  @override
  String get usersSelectPage => 'اختر صفحة واحدة على الأقل.';

  @override
  String get usersNotificationsBackendUnsupported =>
      'الخادم لا يدعم صفحة الإشعارات بعد. أزل تحديدها أو حدّث الخادم.';

  @override
  String get usersBackendRequiresAge =>
      'يجب تحديث الخادم: ما زال يطلب حقل العمر الذي أزيل من النموذج.';

  @override
  String get usersAdministrators => 'المسؤولون';

  @override
  String get usersAdministrator => 'مسؤول';

  @override
  String get usersAdminRole => 'مسؤول';

  @override
  String get usersAdd => 'إضافة';

  @override
  String get usersDelete => 'حذف';

  @override
  String get usersDeleteTitle => 'حذف هذا الحساب؟';

  @override
  String usersDeleteMessage(Object name) {
    return 'لن يتمكن $name من تسجيل الدخول بعد الآن.';
  }

  @override
  String get usersEmpty =>
      'لا يوجد مستخدمون حاليًا.\nاضغط على «إضافة» لإنشاء أول مستخدم.';

  @override
  String get usersNoAdministrators => 'لا يوجد مسؤولون.';

  @override
  String get usersNoUsers => 'لا يوجد مستخدمون.';

  @override
  String get usersActions => 'الإجراءات';

  @override
  String get usersNewUser => 'مستخدم جديد';

  @override
  String get usersNewUserSubtitle => 'أنشئ إمكانية وصول لأحد أفراد مزرعتك';

  @override
  String get usersPagesDescription =>
      'حدد الميزات التي يمكن لهذا المستخدم الوصول إليها.';

  @override
  String get usersCreateUser => 'إنشاء المستخدم';

  @override
  String get usersPermissionGroupTracking => 'التنقل والتتبع';

  @override
  String get usersPermissionGroupHerd => 'إدارة القطيع';

  @override
  String get usersPermissionGroupCommunication => 'التواصل والإشعارات';

  @override
  String get usersPermissionGroupAssistant => 'المساعد الذكي';

  @override
  String get usersPermissionGroupOther => 'ميزات أخرى';

  @override
  String get usersRole => 'الدور';

  @override
  String get usersFirstName => 'الاسم الأول';

  @override
  String get usersLoginNameHint => 'الاسم الذي يظهر للمستخدمين الآخرين';

  @override
  String get usersAgeLabel => 'العمر';

  @override
  String usersAge(int age) {
    return '$age سنة';
  }

  @override
  String get usersResidence => 'مكان الإقامة';

  @override
  String get usersPhone => 'رقم الهاتف';

  @override
  String get usersCinPassword => 'رقم الهوية (كلمة المرور)';

  @override
  String get usersCinHint => '8 أرقام: ستُستخدم كلمة مرور';

  @override
  String get usersRequiredField => 'هذا الحقل مطلوب.';

  @override
  String get usersAgeRequired => 'العمر مطلوب.';

  @override
  String get usersAgeRange => 'يجب أن يكون العمر بين 0 و120.';

  @override
  String get usersPhoneInvalid => 'رقم الهاتف غير صالح.';

  @override
  String get usersCinInvalid => 'يجب أن يتكون رقم الهوية من 8 أرقام.';

  @override
  String usersFieldTooLong(Object field, int limit) {
    return '$field: الحد الأقصى $limit حرفًا.';
  }

  @override
  String get usersSaving => 'جارٍ الحفظ…';

  @override
  String get profileTitle => 'ملف المالك';

  @override
  String get profileDescription => 'أدِر معلوماتك الشخصية وأمان حسابك';

  @override
  String get profileSaveChanges => 'حفظ التعديلات';

  @override
  String profileAccountNumber(Object number) {
    return 'رقم العميل: $number';
  }

  @override
  String get profilePersonalDetails => 'المعلومات الشخصية';

  @override
  String get profileSecurity => 'أمان الحساب';

  @override
  String get profilePasswordChangeHint =>
      'اترك الحقول فارغة للإبقاء على كلمة المرور الحالية.';

  @override
  String get profileCurrentPassword => 'كلمة المرور الحالية';

  @override
  String get profileNewPassword => 'كلمة المرور الجديدة';

  @override
  String get profileConfirmPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get profileNameInvalid => 'يجب ألا يقل الاسم عن حرفين.';

  @override
  String get profileCurrentPasswordRequired => 'أدخل كلمة المرور الحالية.';

  @override
  String get profileNewPasswordInvalid =>
      'يجب ألا تقل كلمة المرور الجديدة عن 8 أحرف.';

  @override
  String get profilePasswordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get profilePasswordIncorrect => 'كلمة المرور الحالية غير صحيحة.';

  @override
  String get profilePasswordFieldsRequired =>
      'أدخل كلمة المرور الحالية والجديدة.';

  @override
  String get profileDuplicateName => 'يوجد حساب بهذا الاسم لهذا العميل بالفعل.';

  @override
  String get profileSaved => 'تم حفظ الملف الشخصي.';

  @override
  String get profilePasswordSaved =>
      'تم حفظ الملف وكلمة المرور. ستحتاج الأجهزة الأخرى إلى تسجيل الدخول مجددًا.';

  @override
  String get profileSaveFailed =>
      'تعذّر حفظ الملف الشخصي. تحقق من اتصالك ثم حاول مجددًا.';

  @override
  String get profileClientUnavailable => 'ملف المالك غير متاح.';

  @override
  String get mapTab => 'الخريطة';

  @override
  String get weatherTitle => 'طقس اليوم';

  @override
  String get weatherMenuDescription => 'اطلع على حالة الطقس اليوم في موقعك.';

  @override
  String get weatherSubtitle => 'الظروف الحالية وتوقعات اليوم وفقًا لموقعك.';

  @override
  String get weatherEnableDescription =>
      'فعّل خدمة الموقع لمعرفة الطقس بالقرب منك.';

  @override
  String get weatherLocationDisclosure =>
      'سيتم إرسال موقعك إلى Open-Meteo لجلب التوقعات، ولن يُحفظ داخل التطبيق.';

  @override
  String get weatherEnableGps => 'تفعيل الموقع';

  @override
  String get weatherLoading => 'جارٍ تحديد الموقع وتحميل الطقس…';

  @override
  String get weatherGpsDisabled => 'خدمة الموقع في الهاتف متوقفة.';

  @override
  String get weatherPermissionDenied =>
      'تم رفض إذن الموقع. يمكنك المحاولة مرة أخرى.';

  @override
  String get weatherPermissionBlocked =>
      'تم حظر الإذن. اسمح باستخدام الموقع من إعدادات التطبيق.';

  @override
  String get weatherLocationUnavailable =>
      'الموقع الحالي غير متاح. تحقق من إشارة GPS ثم أعد المحاولة.';

  @override
  String get weatherNetworkError =>
      'تعذر الاتصال. تحقق من الشبكة ثم أعد المحاولة.';

  @override
  String get weatherApiError => 'خدمة الطقس غير متاحة مؤقتًا.';

  @override
  String get weatherDataError => 'البيانات المستلمة من خدمة الطقس غير صالحة.';

  @override
  String get weatherSettingsError => 'تعذر فتح إعدادات الموقع.';

  @override
  String get weatherOpenGpsSettings => 'التفعيل من الإعدادات';

  @override
  String get weatherOpenAppSettings => 'فتح إعدادات التطبيق';

  @override
  String get weatherTryAgain => 'إعادة المحاولة';

  @override
  String get weatherRefresh => 'تحديث';

  @override
  String weatherUpdatedAt(Object time) {
    return 'آخر تحديث في $time';
  }

  @override
  String weatherFeelsLike(Object temperature) {
    return 'المحسوس $temperature';
  }

  @override
  String get weatherHumidity => 'الرطوبة';

  @override
  String get weatherWind => 'الرياح';

  @override
  String get weatherPrecipitation => 'الهطول';

  @override
  String get weatherDailyRange => 'العظمى / الصغرى اليوم';

  @override
  String get weatherClear => 'سماء صافية';

  @override
  String get weatherPartlyCloudy => 'غائم جزئيًا';

  @override
  String get weatherOvercast => 'غائم';

  @override
  String get weatherFog => 'ضباب';

  @override
  String get weatherDrizzle => 'رذاذ';

  @override
  String get weatherRain => 'مطر';

  @override
  String get weatherSnow => 'ثلوج';

  @override
  String get weatherShowers => 'زخات مطر';

  @override
  String get weatherThunderstorm => 'عاصفة رعدية';

  @override
  String get weatherUnknown => 'أحوال جوية متغيرة';

  @override
  String get assistantTitle => 'مساعد المزرعة';

  @override
  String get assistantMenuDescription => 'اسأل عن إحصائيات مزرعتك.';

  @override
  String get assistantWelcome =>
      'يمكنني الإجابة عن أسئلتك حول إحصائيات مزرعتك، مثل عدد الحيوانات حسب النوع أو الفصيلة أو العمر.';

  @override
  String get assistantExamplesTitle => 'جرّب أحد هذه الأسئلة';

  @override
  String get assistantExampleAnimals => 'كم عدد الحيوانات المسجلة؟';

  @override
  String get assistantExampleCattle =>
      'كم عدد الأبقار التي يقل عمرها عن سنتين؟';

  @override
  String get assistantExampleUsers => 'كم عدد الموظفين المسجلين؟';

  @override
  String get assistantPrivacyTitle => 'البيانات والخصوصية';

  @override
  String get assistantPrivacyNotice =>
      'لصياغة الإجابة، تُرسل رسائلك الأخيرة والإحصائيات المجمعة للمزرعة (من دون أسماء أو معرّفات) إلى Google Gemini. في الخطة المجانية، قد تستخدم Google هذه البيانات لتحسين خدماتها وقد يراجعها أشخاص. لا ترسل معلومات شخصية أو حساسة أو سرية. لا يحتفظ التطبيق بالمحادثة.';

  @override
  String get assistantInputHint => 'اسأل عن مزرعتك…';

  @override
  String get assistantSend => 'إرسال';

  @override
  String get assistantThinking => 'جارٍ إعداد الإجابة…';

  @override
  String get assistantError => 'المساعد غير متاح مؤقتًا. حاول مرة أخرى.';

  @override
  String get assistantNotConfigured =>
      'المساعد الذكي غير مُعدّ. على المسؤول التحقق من إعداد Gemini على الخادم.';

  @override
  String get assistantInvalidKey =>
      'مفتاح Gemini أو الطلب غير صالح. على المسؤول التحقق من إعداد الخادم.';

  @override
  String get assistantQuota => 'تم بلوغ حصة Gemini أو حد الطلبات. حاول لاحقًا.';

  @override
  String get assistantModelMissing =>
      'نموذج Gemini المحدد غير موجود. على المسؤول التحقق من اسمه.';

  @override
  String get assistantBackendMissing =>
      'الخادم لا يدعم المساعد الذكي بعد. يجب تحديث الخادم.';

  @override
  String get assistantNetworkError =>
      'تعذر الاتصال. تحقق من الشبكة ثم أعد المحاولة.';

  @override
  String get assistantInvalidResponse =>
      'الإجابة المستلمة غير صالحة. حاول مرة أخرى.';

  @override
  String get assistantRetry => 'إعادة المحاولة';

  @override
  String get navigationShow => 'إظهار شريط التنقل';

  @override
  String get navigationHide => 'إخفاء شريط التنقل';

  @override
  String get navigationMore => 'المزيد';

  @override
  String get herdsTab => 'القطعان';

  @override
  String get alertsTab => 'التنبيهات';

  @override
  String get animalsTab => 'الحيوانات';

  @override
  String get historyTab => 'السجل';

  @override
  String get workTimeTab => 'وقت العمل';

  @override
  String get workTimeTitle => 'موعد العمل';

  @override
  String get workTimeSubtitle => 'تابع نشاطك اليومي.';

  @override
  String get workDay => 'يوم العمل';

  @override
  String get workDayNotStarted => 'لا يوجد يوم عمل جارٍ.';

  @override
  String get workDayActiveSince => 'بدأ يوم العمل في';

  @override
  String get workStartDay => 'بدء يوم العمل';

  @override
  String get workFinishDay => 'إنهاء يوم العمل';

  @override
  String get workDayStarted => 'بدأ يوم العمل.';

  @override
  String get workDayFinished => 'انتهى يوم العمل.';

  @override
  String get workTasks => 'المهام';

  @override
  String get workTaskName => 'اسم المهمة';

  @override
  String get workTaskHint => 'مثال: رعاية الحيوانات';

  @override
  String get workStartTask => 'بدء مهمة';

  @override
  String get workFinishTask => 'إنهاء المهمة';

  @override
  String get workTaskActiveSince => 'المهمة جارية منذ';

  @override
  String get workStartDayFirst => 'ابدأ يوم العمل لتسجيل مهمة.';

  @override
  String get workNoActiveTask => 'لا توجد مهمة جارية.';

  @override
  String get workTasksToday => 'المهام المسجلة';

  @override
  String get workTaskStarted => 'بدأت المهمة.';

  @override
  String get workTaskFinished => 'انتهت المهمة.';

  @override
  String get workHours => 'س';

  @override
  String get workMinutes => 'د';

  @override
  String get workOffline =>
      'أنت غير متصل. ستتم مزامنة الإجراءات عند عودة الاتصال.';

  @override
  String workPending(int count) {
    return '$count حدث بانتظار المزامنة.';
  }

  @override
  String get workEventSavedOffline => 'تم حفظ الإجراء دون اتصال.';

  @override
  String get workAdminTitle => 'أوقات عمل المستخدمين';

  @override
  String get salaryPageTitle => 'الرواتب';

  @override
  String get salaryPageDescription =>
      'حدد الأجر بالساعة واطلع على المبالغ المحسوبة حسب ساعات العمل.';

  @override
  String get salarySelectUser => 'اختر مستخدمًا';

  @override
  String get salaryHourlyRate => 'الأجر بالساعة';

  @override
  String get salaryHourlyRateHint => 'مثال: 8,500';

  @override
  String get salarySaveRate => 'حفظ الأجر';

  @override
  String get salaryRateSaved => 'تم حفظ الأجر بالساعة.';

  @override
  String get salaryRateInvalid => 'أدخل مبلغًا صحيحًا أكبر من الصفر.';

  @override
  String get salaryRateNotSet => 'لم يتم تحديد أجر بالساعة لهذا المستخدم.';

  @override
  String salaryPeriod(Object start, Object end) {
    return 'الفترة من $start إلى $end';
  }

  @override
  String get salaryTotal => 'إجمالي الراتب التقديري';

  @override
  String get salaryDaily => 'التفصيل اليومي';

  @override
  String salaryDailyAmount(Object amount) {
    return 'الأجر: $amount';
  }

  @override
  String get salaryNoUsers => 'لا يوجد مستخدمون متاحون لحساب الرواتب.';

  @override
  String get salaryLoadError => 'تعذر تحميل الرواتب.';

  @override
  String get workPresenceTitle => 'حضور المستخدمين';

  @override
  String get workPresenceDescription =>
      'يتم التحقق من الحضور عبر GPS كل 10 دقائق أثناء يوم العمل النشط فقط. يحتفظ الخادم بحالة الحضور ولا يحتفظ بالإحداثيات الدقيقة.';

  @override
  String get workPresenceZoneMissing =>
      'يجب على المالك تحديد مركز المزرعة من جهازه أثناء وجوده في الموقع.';

  @override
  String get workPresenceSetZone => 'تحديد المركز من موقعي الحالي';

  @override
  String get workPresenceRadius => 'نطاق منطقة العمل (م)';

  @override
  String get workPresenceRadiusInvalid =>
      'يجب أن يكون النطاق بين 30 و5000 متر.';

  @override
  String get workPresenceZoneSaved => 'تم حفظ منطقة العمل.';

  @override
  String get workPresenceStatusInside => 'داخل المزرعة';

  @override
  String get workPresenceStatusOutside => 'خارج المزرعة';

  @override
  String get workPresenceStatusUnverified => 'الحضور غير مؤكد';

  @override
  String get workPresenceStatusNotWorking => 'لا يوجد يوم عمل نشط';

  @override
  String get workPresenceStatusZoneMissing => 'المنطقة غير محددة';

  @override
  String get workPresenceStatusLowAccuracy => 'الدقة غير كافية';

  @override
  String get workPresenceLastCheck => 'آخر تحقق';

  @override
  String workPresenceTask(String task) {
    return 'المهمة المعلنة: $task';
  }

  @override
  String get workPresenceNoEmployees => 'لا يوجد مستخدمون للإشراف عليهم.';

  @override
  String get workPresenceRequestAdminDescription =>
      'اضغط على مستخدم لإرسال طلب. لن يُرسل موقعه إلا بعد موافقته.';

  @override
  String get workPresenceRequestTitle => 'طلب مشاركة الموقع';

  @override
  String get workPresenceRequestDescription =>
      'يطلب منك المسؤول مشاركة موقعك الحالي. عند الموافقة، سيُرسل موقع واحد فقط وسيظهر على الخريطة لمدة 15 دقيقة.';

  @override
  String get workPresenceRequestAccept => 'مشاركة موقعي';

  @override
  String get workPresenceRequestDecline => 'رفض الطلب';

  @override
  String get workPresenceRequestSent => 'تم إرسال موقعك إلى المسؤول.';

  @override
  String get workPresenceRequestDeclined => 'لقد رفضت طلب الموقع.';

  @override
  String get workPresenceRequestSentAdmin =>
      'تم إرسال الطلب. سيظهر الموقع بعد موافقة المستخدم.';

  @override
  String get workPresenceRequestPending => 'تم إرسال الطلب: بانتظار الرد';

  @override
  String get workPresenceRequestReceived =>
      'تمت مشاركة الموقع بموافقة المستخدم';

  @override
  String get workPresenceRequestRefused => 'تم رفض الطلب';

  @override
  String get workPresenceViewMap => 'عرض الموقع على الخريطة';

  @override
  String get workPresenceTrackingActive =>
      'التحقق من GPS نشط خلال يوم العمل هذا.';

  @override
  String get workPresenceTrackingUnavailable =>
      'الحضور غير مؤكد: تتبع GPS غير نشط.';

  @override
  String get workPresenceResumeTracking => 'استئناف تتبع GPS';

  @override
  String get workPresencePermission =>
      'اسمح بالوصول إلى الموقع أثناء استخدام التطبيق.';

  @override
  String get workPresenceBackgroundPermission =>
      'اسمح بالوصول إلى الموقع في الخلفية للتحقق من الحضور عند إغلاق التطبيق.';

  @override
  String get workPresenceLocationUnavailable =>
      'الموقع غير متاح. فعّل GPS وحاول مجددًا.';

  @override
  String get workPresenceOpenLocationSettings => 'فتح إعدادات الموقع';

  @override
  String get workPresenceLocationImprecise =>
      'موقع GPS غير دقيق بما يكفي. فعّل الموقع الدقيق وأعد المحاولة في مكان مفتوح.';

  @override
  String get workPresenceMockLocation =>
      'لا يمكن استخدام موقع محاكى لتحديد منطقة المزرعة.';

  @override
  String get workPresenceZoneDescription =>
      'هذه المنطقة منفصلة عن منطقة الحيوانات. يتم إرسال حالة «داخل المزرعة / خارج المزرعة» فقط إلى الإشراف.';

  @override
  String get workPresenceServiceUnavailable => 'تعذر بدء تتبع الحضور.';

  @override
  String get workPresenceAndroidOnly =>
      'تتبع الحضور متاح حاليًا على Android فقط.';

  @override
  String get workStatsPeriod => 'الوقت المصرّح به خلال آخر 30 يومًا';

  @override
  String get workStatsEmpty => 'لا يوجد نشاط مسجّل خلال هذه الفترة.';

  @override
  String get workStatsError => 'تعذّر تحميل الإحصائيات.';

  @override
  String workDaysCount(int count) {
    return '$count يوم';
  }

  @override
  String get settingsTab => 'الإعدادات';

  @override
  String get account => 'الحساب';

  @override
  String get toggleBackgroundImage => 'تخفيف صورة الخلفية';

  @override
  String get showBackgroundImage => 'إظهار الصورة بالألوان';

  @override
  String get disconnect => 'تسجيل الخروج';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get register => 'إنشاء حساب';

  @override
  String get start => 'ابدأ';

  @override
  String get authorizedAccess => 'وصول محجوز للحسابات المصرح لها';

  @override
  String get authConnecting => 'جارٍ الاتصال بالخادم…';

  @override
  String get authWelcome => 'مرحبًا';

  @override
  String get authCreateMainAccount => 'إنشاء الحساب الرئيسي';

  @override
  String get authFirstAccountDescription =>
      'لا يوجد أي حساب حتى الآن. سيكون هذا الحساب مالك مساحة العميل، وسيتمكن من إضافة المستخدمين واختيار الصفحات المتاحة لهم.';

  @override
  String get authLoginDescription => 'سجّل الدخول للوصول إلى متابعة قطيعك.';

  @override
  String get loginFarmCode => 'رمز المزرعة (8 أرقام)';

  @override
  String get loginLinkFarm => 'ربط مزرعة';

  @override
  String get loginChangeFarm => 'تغيير المزرعة المرتبطة';

  @override
  String get loginLink => 'ربط';

  @override
  String get authName => 'الاسم';

  @override
  String get authEnterName => 'أدخل اسمك';

  @override
  String get authNameRequired => 'الاسم مطلوب.';

  @override
  String get authMinNameLength => 'يجب ألا يقل الاسم عن حرفين.';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authPasswordRequired => 'كلمة المرور مطلوبة.';

  @override
  String get authMinPasswordLength => 'يجب ألا تقل كلمة المرور عن 8 أحرف.';

  @override
  String get authConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get authPasswordsMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get authShowPassword => 'إظهار';

  @override
  String get authHidePassword => 'إخفاء';

  @override
  String get authCreateAccount => 'إنشاء الحساب';

  @override
  String get authNetworkError =>
      'تعذّر الاتصال. تحقق من اتصال الشبكة ثم حاول مجددًا.';

  @override
  String get authInvalidInformation => 'بعض المعلومات غير صالحة.';

  @override
  String authServerError(int statusCode) {
    return 'خطأ في الخادم ($statusCode).';
  }

  @override
  String get roleTitle => 'دور التطبيق';

  @override
  String get appRoleDescription =>
      'يسمح لك التطبيق بتتبع حيواناتك في الوقت الحقيقي ومراقبة حركتها والتحذير عند مغادرة الحيوان للمساحة المسموح بها.';

  @override
  String get trackingByGps => 'تتبع القطيع عبر GPS';

  @override
  String get configuration => 'الإعدادات';

  @override
  String get liveLocation => 'الموقع المباشر';

  @override
  String get liveLocationDescription =>
      'شاهد موقع كل حيوان على الخريطة في الوقت الحقيقي.';

  @override
  String get securityZone => 'منطقة الأمان';

  @override
  String get securityZoneDescription =>
      'حدد محيطًا حول المرعى للحفاظ على القطيع تحت السيطرة.';

  @override
  String get instantAlerts => 'تنبيهات فورية';

  @override
  String get instantAlertsDescription =>
      'احصل على تنبيه فوري في حال خروج الحيوان من المنطقة أو وجود أي خلل.';

  @override
  String get routeHistory => 'سجل المسارات';

  @override
  String get routeHistoryDescription =>
      'استعرض الحركات السابقة لفهم سلوك القطيع بشكل أفضل.';

  @override
  String get herdMonitoring => 'مراقبة القطيع';

  @override
  String get herdMonitoringDescription =>
      'خصص العتبات والتنبيهات وفق احتياجاتك.';

  @override
  String availableParameters(Object count) {
    return '$count إعدادات متاحة';
  }

  @override
  String get loadingParameters => 'جارٍ تحميل الإعدادات…';

  @override
  String get loadingImpossible => 'تعذّر التحميل';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get saveParameters => 'حفظ الإعدادات';

  @override
  String get settingsLanguageSection => 'اللغة';

  @override
  String get languageToggleHint => 'اختر لغتك المفضلة';

  @override
  String get settingsSubtitle => 'خصص تجربتك ومتابعة قطيعك';

  @override
  String get settingsAppearanceTitle => 'المظهر';

  @override
  String get settingsAppearanceDescription => 'اختر وضع عرض التطبيق.';

  @override
  String get settingsThemeLight => 'فاتح';

  @override
  String get settingsThemeDark => 'داكن';

  @override
  String get settingsThresholdsTitle => 'مراقبة القطيع وحدود التنبيه';

  @override
  String get distanceAlertSection => 'تنبيهات المسافة';

  @override
  String get distanceAlertSectionDescription =>
      'اكتشف الحيوانات التي تبتعد عن القطيع أكثر من المسافة المحددة.';

  @override
  String get parameterGroupingDistance => 'مسافة تجميع القطيع';

  @override
  String get parameterGroupingDistanceDescription =>
      'يكون الحيوانان في المجموعة نفسها إذا كانت المسافة بينهما أقل من هذه القيمة.';

  @override
  String get parameterMaximumDistance => 'أقصى مسافة للابتعاد';

  @override
  String get parameterMaximumDistanceDescription =>
      'يُعد الحيوان منعزلًا إذا تجاوزت المسافة بينه وبين القطيع هذه القيمة.';

  @override
  String get parameterMinimumHerdSize => 'الحد الأدنى لحجم القطيع';

  @override
  String get parameterMinimumHerdSizeDescription =>
      'الحد الأدنى لعدد الحيوانات لتكوين قطيع.';

  @override
  String get parameterMaximumSpeed => 'السرعة القصوى';

  @override
  String get parameterMaximumSpeedDescription =>
      'يُكتشف تجاوز السرعة عند تخطي هذه القيمة.';

  @override
  String get parameterImmobilityDuration => 'مدة عدم الحركة';

  @override
  String get parameterImmobilityDurationDescription =>
      'المدة التي تمر دون حركة قبل إطلاق تنبيه.';

  @override
  String get parameterCollarSignalDelay => 'مدة انقطاع إشارة الطوق';

  @override
  String get parameterCollarSignalDelayDescription =>
      'المدة دون بيانات جديدة قبل إطلاق تنبيه.';

  @override
  String get herdGroupingSection => 'تجميع القطيع';

  @override
  String get herdGroupingSectionDescription =>
      'كيفية تجميع الحيوانات ومتابعتها.';

  @override
  String get speedAndImmobilitySection => 'السرعة وعدم الحركة';

  @override
  String get speedAndImmobilitySectionDescription =>
      'حدود سرعة الحيوانات وفترات راحتها.';

  @override
  String get collarSignalSection => 'إشارة الطوق';

  @override
  String get collarSignalSectionDescription =>
      'مراقبة الإشارة التي يرسلها الطوق.';

  @override
  String get settingsLoadError =>
      'تعذّر تحميل الإعدادات. تحقق من اتصالك بالإنترنت ثم حاول مجددًا.';

  @override
  String get settingsSaveSuccess => 'تم حفظ الإعدادات بنجاح.';

  @override
  String get settingsSaveError =>
      'تعذّر حفظ الإعدادات. تحقق من اتصالك بالإنترنت ثم حاول مجددًا.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsControlCenter => 'مركز التحكم';

  @override
  String get notificationsSubtitle => 'ابقَ على اطلاع بحالة قطيعك';

  @override
  String get notificationsDescription =>
      'راقب التنبيهات الخاصة بقطيعك طوال المدة التي تختارها.';

  @override
  String get monitoringDurationLabel => 'مدة المراقبة';

  @override
  String get monitoringStart => 'تفعيل المراقبة';

  @override
  String get monitoringStop => 'إيقاف المراقبة';

  @override
  String get monitoringActive => 'المراقبة مفعّلة';

  @override
  String get monitoringInactive => 'المراقبة غير مفعّلة';

  @override
  String get monitoringStatusLoading => 'جارٍ التحميل';

  @override
  String get monitoringStatusActive => 'مفعّلة';

  @override
  String get monitoringStatusInactive => 'غير مفعّلة';

  @override
  String get monitoringStatusError => 'خطأ';

  @override
  String get monitoringRunningDescription =>
      'يتم التحقق من التنبيهات كل 30 ثانية طوال المدة المحددة. يلزم اتصال بالإنترنت.';

  @override
  String get monitoringPermissionDenied =>
      'اسمح بالإشعارات في Android لاستقبال التنبيهات.';

  @override
  String get monitoringOperationError => 'تعذّر تغيير مراقبة التنبيهات.';

  @override
  String get messagesNotifications => 'إشعارات الرسائل';

  @override
  String get messagesNotificationsDescription =>
      'استقبل إشعارًا عند وصول رسالة جديدة، حتى عند إغلاق التطبيق.';

  @override
  String get messagesNotificationsEnabled => 'تم تفعيل إشعارات الرسائل.';

  @override
  String get messagesNotificationsDisabled => 'تم إيقاف إشعارات الرسائل.';

  @override
  String get notificationsPermissionRequired =>
      'اسمح بالإشعارات من إعدادات Android للمتابعة.';

  @override
  String notificationDurationMinutes(int minutes) {
    return '$minutes دقيقة';
  }

  @override
  String notificationDurationHours(int hours) {
    return '$hours ساعة';
  }

  @override
  String get settingsUnexpectedError => 'حدث خطأ ما.';

  @override
  String settingsServerError(int statusCode) {
    return 'استجاب الخادم برمز الحالة $statusCode.';
  }

  @override
  String settingsInvalidValue(Object label) {
    return '$label: أدخل قيمة صحيحة.';
  }

  @override
  String get requiredField => 'هذا الحقل مطلوب.';

  @override
  String get integerRequired => 'يجب إدخال عدد صحيح.';

  @override
  String get numberRequired => 'يجب إدخال رقم.';

  @override
  String get settingsSaving => 'جارٍ الحفظ…';

  @override
  String get settingsChangesApplied => 'تُطبّق التغييرات بعد حفظها.';

  @override
  String get languageFrenchOption => 'الفرنسية';

  @override
  String get languageArabicOption => 'العربية';

  @override
  String get close => 'إغلاق';

  @override
  String countAlerts(Object count) {
    return '$count في حالة تنبيه';
  }

  @override
  String get searchAnimalsAndCoordinates => 'ابحث عن حيوان أو إحداثيات';

  @override
  String zoneLabel(Object name) {
    return 'المنطقة: $name';
  }

  @override
  String get unknownZone => 'مرعى';

  @override
  String get positionLive => 'موقع مباشر';

  @override
  String get collarNoSignal => 'قلادة بدون إشارة';

  @override
  String get alertActive => 'تنبيه فعال';

  @override
  String get largestGroupTitle => 'أكبر مجموعة';

  @override
  String get herdGroupLabel => 'قطيع كبير';

  @override
  String smallHerdLabel(Object number) {
    return 'قطيع صغير $number';
  }

  @override
  String isolatedCow(Object id) {
    return 'بقرة منعزلة · $id';
  }

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSection => 'اللغة';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String countAnimals(Object count) {
    return '$count حيوان';
  }

  @override
  String get onlineStatus => 'متصل';

  @override
  String get offlineStatus => 'غير متصل';

  @override
  String get alertsTitle => 'التنبيهات';

  @override
  String get alertsMonitoring => 'مراقبة القطيع';

  @override
  String get alertsToHandle => 'تنبيهات تحتاج إلى معالجة';

  @override
  String get alertsToHandleMessage => 'يتم تحديث التنبيهات مباشرة.';

  @override
  String get active => 'نشط';

  @override
  String get information => 'معلومة';

  @override
  String get alertSection => 'التنبيهات';

  @override
  String get infoSection => 'معلومة';

  @override
  String get noAlertsActive => 'لا توجد تنبيهات نشطة';

  @override
  String get noAlertsMessage =>
      'يتم مراقبة القطيع، وستظهر التنبيهات الجديدة هنا.';

  @override
  String get connectionInterrupted => 'تمت مقاطعة الاتصال';

  @override
  String get connectionInterruptedMessage =>
      'تمت مقاطعة الاتصال. ستظهر التنبيهات عند استعادة الاتصال.';

  @override
  String get animalLeftHerd => 'ابتعد هذا الحيوان عن بقية القطيع';

  @override
  String get animalOutsidePasture => 'خرج هذا الحيوان خارج المرعى';

  @override
  String animalAtDistanceFromLimit(Object distance) {
    return 'يقع على بعد $distance م من الحد.';
  }

  @override
  String get animalInactive =>
      'لم يتحرك هذا الحيوان تقريبًا منذ فترة طويلة. تحقق من عدم إصابته أو مرضه.';

  @override
  String get abnormalMovement =>
      'يتحرك هذا الحيوان بسرعة أو مسافة أكبر من المعتاد.';

  @override
  String get collarSilent =>
      'لا ترسل القلادة إشارة بعد الآن. تحقق من البطارية.';

  @override
  String get abnormalBehavior => 'تغير سلوك هذا الحيوان مقارنة بعاداته.';

  @override
  String get noDetailProvided => 'لا توجد تفاصيل.';

  @override
  String get dateUnavailable => 'التاريخ غير متوفر';

  @override
  String get lstmPageTitle => 'تحركات القطيع غير المعتادة';

  @override
  String get lstmPageSubtitle => 'مراقبة القطيع تلقائيًا';

  @override
  String get lstmEventTitle => 'حركة غير معتادة للقطيع';

  @override
  String get lstmExpectedPosition => 'الموقع المتوقع';

  @override
  String get lstmActualPosition => 'الموقع الفعلي';

  @override
  String lstmDistanceLabel(Object distance) {
    return 'الفرق: $distance';
  }

  @override
  String lstmMeters(int distance) {
    return '$distance م';
  }

  @override
  String lstmKilometers(Object distance) {
    return '$distance كم';
  }

  @override
  String lstmMovementDescription(Object distance) {
    return 'وفقًا لتحركات القطيع المعتادة، كان من المفترض أن يكون مركزه عند النقطة الزرقاء. تم رصده عند النقطة الحمراء، على بُعد نحو $distance.';
  }

  @override
  String get lstmAdviceStrong =>
      'هذه الحركة للقطيع غير معتادة جدًا. ننصح بالتحقق من وضعه.';

  @override
  String get lstmAdviceMarked =>
      'هذه الحركة للقطيع غير معتادة. يُنصح بالتحقق من وضعه.';

  @override
  String get lstmAdviceModerate =>
      'هذه الحركة للقطيع غير معتادة قليلًا؛ يُفضّل مراقبة وضعه.';

  @override
  String get lstmLegacyPositionUnavailable =>
      'مواقع هذا التنبيه القديم غير متاحة. ستظهر الخريطة مع التنبيهات الجديدة.';

  @override
  String lstmTodayAt(Object time) {
    return 'اليوم في $time';
  }

  @override
  String lstmYesterdayAt(Object time) {
    return 'أمس في $time';
  }

  @override
  String lstmDateAt(Object day, Object month, int year, Object time) {
    return '$day/$month/$year في $time';
  }

  @override
  String get lstmLoadError =>
      'تعذّر تحميل البيانات. تحقق من اتصالك ثم حاول مجددًا.';

  @override
  String get lstmNoEvents => 'لم تُرصد حركات غير معتادة للقطيع';

  @override
  String get lstmNoEventsMessage =>
      'يبدو أن القطيع يتحرك بشكل طبيعي. ستظهر التنبيهات الجديدة هنا.';

  @override
  String get startedAt => 'البداية ·';

  @override
  String get viewActivityHistory => 'عرض سجل النشاط';

  @override
  String get animalNotIdentified => 'حيوان غير محدد';

  @override
  String get unknownAlert => 'تنبيه';

  @override
  String get animalSeparatedFromGroup => 'حيوان منفصل عن المجموعة حاليًا';

  @override
  String get animalsSeparatedFromGroup => 'حيوانات منفصلة عن المجموعة حاليًا';

  @override
  String get alertTypeOutOfZone => 'حيوان بعيد عن القطيع';

  @override
  String get alertTypeOutsidePasture => 'حيوان خارج المرعى';

  @override
  String get alertTypeInactive => 'حيوان ساكن لفترة طويلة';

  @override
  String get alertTypeUnusualMovement => 'حركة غير طبيعية';

  @override
  String get alertTypeCollarSilent => 'قلادة بدون إشارة';

  @override
  String get alertTypeUnusualBehavior => 'سلوك غير معتاد';

  @override
  String get herdOverviewTitle => 'نظرة عامة على المجموعات';

  @override
  String get herdManagementSubtitle => 'إدارة ذكية لحيواناتك';

  @override
  String get herdConnectionActive => 'المتابعة متصلة';

  @override
  String get herdConnectionOffline => 'غير متصل';

  @override
  String get herdActiveAnimals => 'الحيوانات النشطة';

  @override
  String get herdGroupsToWatch => 'مجموعات تحتاج إلى متابعة';

  @override
  String get herdAtRisk => 'مُعرّض للخطر';

  @override
  String get herdNoGroupsToWatch => 'لم تتجاوز أي مجموعة حد المسافة.';

  @override
  String get herdViewAnimals => 'عرض الحيوانات';

  @override
  String get waitingForData => 'في انتظار البيانات';

  @override
  String get groupsWillAppearHere =>
      'ستظهر المجموعات هنا بمجرد استقبال أول البيانات.';

  @override
  String get herdDataIncomplete => 'بيانات القطيع غير مكتملة';

  @override
  String get grandHerdNotYetDisplayed =>
      'لا يمكن عرض القطيع الكبير بعد. يرجى التحقق من البيانات المستلمة.';

  @override
  String get noHerdDetected => 'لم يتم اكتشاف قطيع بعد';

  @override
  String get groupAppearsWhenEnoughAnimals =>
      'ستظهر مجموعة عندما يتوفر عدد كافٍ من الحيوانات النشطة.';

  @override
  String get zoomIn => 'تكبير';

  @override
  String get zoomOut => 'تصغير';

  @override
  String get centerPasture => 'توسيط على منطقة الرعي';

  @override
  String get centerAnimals => 'توسيط على الحيوانات';

  @override
  String get waitingForFirstPositions => 'في انتظار أول المواقع…';

  @override
  String get trackingConnectionInterrupted => 'تمت مقاطعة اتصال المتابعة';

  @override
  String get noPositionsAvailable => 'لا توجد مواقع متاحة حاليًا';

  @override
  String get noPastureRecorded => 'لم يتم تسجيل أي منطقة رعي';

  @override
  String noAnimalMatches(Object query) {
    return 'لا يوجد حيوان يطابق «$query»';
  }

  @override
  String get enterCoordinatesFormat => 'أدخل الإحداثيات بالصيغة 36.80, 10.18';

  @override
  String get invalidCoordinatesExample =>
      'إحداثيات غير صالحة. مثال: 36.80, 10.18';

  @override
  String get pastureName => 'المرعى';

  @override
  String get mainPastureName => 'المرعى الرئيسي';

  @override
  String get automaticModeLabel => 'تلقائي';

  @override
  String get noGroupsDetected => 'لم يتم اكتشاف أي مجموعة';

  @override
  String groupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مجموعة',
      many: '$count مجموعة',
      few: '$count مجموعات',
      two: 'مجموعتان',
      one: 'مجموعة واحدة',
      zero: 'لا توجد مجموعات',
    );
    return '$_temp0';
  }

  @override
  String get detectedGroups => 'المجموعات المكتشفة';

  @override
  String get liveTrackedAnimals => 'الحيوانات المتابعة مباشرة';

  @override
  String get animalInAlert => 'حيوان في حالة تنبيه';

  @override
  String get alertSuffix => 'تنبيه';

  @override
  String get pastureZone => 'منطقة الرعي';

  @override
  String get distanceToMainHerd => 'المسافة إلى القطيع الرئيسي';

  @override
  String animalsInGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حيوان',
      many: '$count حيوانًا',
      few: '$count حيوانات',
      two: 'حيوانان',
      one: 'حيوان واحد',
      zero: '0 حيوان',
    );
    return '$_temp0';
  }

  @override
  String animalsOutsideZone(int count, Object ids) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# حيوان خارج المنطقة: $ids',
      many: '# حيوانًا خارج المنطقة: $ids',
      few: '# حيوانات خارج المنطقة: $ids',
      two: 'حيوانان خارج المنطقة: $ids',
      one: 'حيوان واحد خارج المنطقة: $ids',
    );
    return '$_temp0';
  }

  @override
  String get openStreetMapAttribution => '© مساهمو OpenStreetMap';

  @override
  String get herdTracking => 'مراقبة القطيع';

  @override
  String get currentComposition => 'التركيبة الحالية';

  @override
  String get herdCompositionDescription =>
      'تعرّف على المجموعات والحيوانات المنعزلة.';

  @override
  String get isolatedGroups => 'المجموعات المنعزلة';

  @override
  String get animalsAlone => 'الحيوانات المنعزلة';

  @override
  String get animalsInGroupLabel => 'الحيوانات في المجموعة';

  @override
  String get otherGroups => 'مجموعات أخرى';

  @override
  String get noOtherGroups => 'لم يتم اكتشاف مجموعات أخرى حاليًا.';

  @override
  String get isolatedAnimal => 'حيوان منعزل';

  @override
  String get smallHerd => 'قطيع صغير';

  @override
  String get distanceUnavailable => 'المسافة غير متاحة';

  @override
  String distanceFromMainHerd(Object distance) {
    return 'على بُعد $distance م من القطيع الرئيسي';
  }

  @override
  String get thresholdExceeded => 'تم تجاوز الحد';

  @override
  String get belowThreshold => 'ضمن الحد';

  @override
  String get animalIdsUnavailable => 'معرّفات الحيوانات غير متاحة.';

  @override
  String get myHerd => 'قطيعي';

  @override
  String get animalTrackingPageTitle => 'متابعة الحيوانات';

  @override
  String get animalTrackingPageSubtitle => 'تصفّح حيواناتك وأدرها';

  @override
  String get animalListTitle => 'قائمة الحيوانات';

  @override
  String get filterAnimals => 'تصفية الحيوانات';

  @override
  String get allAnimals => 'الكل';

  @override
  String get animalTrackingLive => 'متابعة الحيوانات مباشرة';

  @override
  String get trackedAnimals => 'الحيوانات المتابعة';

  @override
  String get searchAnimalsGroupsTypes => 'ابحث عن حيوان أو مجموعة أو نوع';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get cardsView => 'بطاقات';

  @override
  String get tableView => 'جدول';

  @override
  String get animalsHeading => 'الحيوانات';

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      many: '$count نتيجة',
      few: '$count نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
      zero: 'لا توجد نتائج',
    );
    return '$_temp0';
  }

  @override
  String get identifier => 'المعرّف';

  @override
  String get group => 'المجموعة';

  @override
  String get type => 'النوع';

  @override
  String get sex => 'الجنس';

  @override
  String get age => 'العمر';

  @override
  String get weight => 'الوزن';

  @override
  String get gps => 'الموقع';

  @override
  String get lastMeasurement => 'آخر قياس';

  @override
  String get action => 'إجراء';

  @override
  String get edit => 'تعديل';

  @override
  String get editInformation => 'تعديل المعلومات';

  @override
  String get unknownGroup => 'مجموعة غير معروفة';

  @override
  String get addAnimalDetails => 'استكمال المعلومات';

  @override
  String animalInfoSaved(Object id) {
    return 'تم حفظ معلومات $id';
  }

  @override
  String get animalInfoUnavailable => 'معلومات الحيوانات غير متاحة.';

  @override
  String get now => 'الآن';

  @override
  String timeAgo(Object count, Object unit) {
    return 'قبل $count $unit';
  }

  @override
  String get secondsShort => 'ث';

  @override
  String get minutesShort => 'د';

  @override
  String get hoursShort => 'س';

  @override
  String get daysShort => 'ي';

  @override
  String get gpsUnavailable => 'موقع GPS غير متاح';

  @override
  String get animalFeatures => 'معلومات الحيوان';

  @override
  String get typeAndBreed => 'النوع / السلالة';

  @override
  String get currentValue => 'القيمة الحالية';

  @override
  String get female => 'أنثى';

  @override
  String get male => 'ذكر';

  @override
  String get yearsUnit => 'سنة';

  @override
  String get monthsUnit => 'شهر';

  @override
  String ageYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سنة',
      many: '$count سنة',
      few: '$count سنوات',
      two: 'سنتان',
      one: 'سنة واحدة',
      zero: '0 سنة',
    );
    return '$_temp0';
  }

  @override
  String ageMonths(Object count) {
    return '$count شهر';
  }

  @override
  String get invalidNumber => 'الرقم غير صالح';

  @override
  String get ageRangeError => 'يجب أن يكون العمر بين 0 و480 شهرًا';

  @override
  String get weightRangeError => 'يجب أن يكون الوزن بين 1 و1500 كغ';

  @override
  String get saveFailed => 'تعذّر الحفظ.';

  @override
  String get waitingPositions => 'في انتظار المواقع…';

  @override
  String get trackingOffline => 'المتابعة غير متصلة';

  @override
  String get noAnimalFound => 'لم يتم العثور على حيوان';

  @override
  String get animalsAppearOnGps =>
      'ستظهر الحيوانات هنا عند وصول تحديث GPS التالي.';

  @override
  String get connectionInterruptedAnimals =>
      'الاتصال مقطوع. ستظهر المواقع مجددًا عند استعادة الاتصال.';

  @override
  String get tryDifferentSearch => 'جرّب معرّفًا أو مجموعة أو نوعًا آخر.';

  @override
  String get resetSearch => 'إعادة ضبط البحث';

  @override
  String get speciesCattle => 'الأبقار';

  @override
  String get speciesSheep => 'الأغنام';

  @override
  String get speciesHorses => 'الخيول';

  @override
  String get breedHolstein => 'هولشتاين (أبيض وأسود)';

  @override
  String get breedBrownSwiss => 'براون سويس (بنية)';

  @override
  String get breedTarentaise => 'تارانتيس';

  @override
  String get breedMontbeliarde => 'مونبيليارد';

  @override
  String get breedNormande => 'نورماند';

  @override
  String get breedRedPied => 'بي روج';

  @override
  String get breedJersey => 'جيرسي';

  @override
  String get breedAtlasBrown => 'بنية الأطلس (أربي)';

  @override
  String get breedCapBonBlonde => 'شقراء الوطن القبلي';

  @override
  String get breedCrossbred => 'سلالات مهجنة';

  @override
  String get breedBarbarine => 'برابرين (عربي)';

  @override
  String get breedFineTail => 'رفيعة الذيل الغربية (غربي)';

  @override
  String get breedThibar => 'سوداء تيبار';

  @override
  String get breedSiciloSarde => 'صقلية سردينية';

  @override
  String get breedCherki => 'شرقي (هجين)';

  @override
  String get breedBarb => 'بربري تونسي';

  @override
  String get breedArabian => 'عربي أصيل';

  @override
  String get breedArabBarb => 'عربي بربري';

  @override
  String get breedMogodsPony => 'مهر المغود';

  @override
  String get breedThoroughbred => 'إنجليزي أصيل';

  @override
  String get historyTitle => 'سجل النشاط';

  @override
  String get recentAnimalActivity => 'متابعة حديثة لحيواناتك';

  @override
  String get searchAnimalId => 'ابحث باستخدام المعرّف (مثال: cow01)';

  @override
  String get clear => 'مسح';

  @override
  String get yourAnimals => 'حيواناتك';

  @override
  String get selectAnimalForActivity => 'اختر حيوانًا للاطلاع على نشاطه.';

  @override
  String get viewActivityForSevenDays => 'عرض النشاط خلال 7 أيام';

  @override
  String get noHistoryAnimals => 'لا توجد حيوانات لعرض سجلها.';

  @override
  String get noSearchResults => 'لا توجد نتائج';

  @override
  String get noAnimalToDisplay => 'لا توجد حيوانات لعرضها';

  @override
  String noAnimalMatchesSearch(Object query) {
    return 'لا يوجد حيوان يطابق «$query».';
  }

  @override
  String get lstmAnalysisTitle => 'تحليل النشاط باستخدام LSTM';

  @override
  String get purposeOfPage => 'ما فائدة هذه الصفحة؟';

  @override
  String get lstmExplanation =>
      'تعرض هذه الصفحة سجل نشاط كل حيوان. يحلل نموذج LSTM، وهو شبكة عصبية مصممة لفهم التسلسلات الزمنية، بيانات الطوق مثل موقع GPS والحركة. فهو لا ينظر إلى قياس منفرد، بل إلى كيفية تغير السلوك ساعة بعد ساعة.';

  @override
  String get collection => 'جمع البيانات';

  @override
  String get collarSendsMovement => 'يرسل الطوق موقع الحيوان وحركته بانتظام.';

  @override
  String get lstmAnalysis => 'تحليل LSTM';

  @override
  String get modelStudiesData =>
      'يدرس النموذج تسلسل البيانات للتعرف على النشاط: الراحة والمشي والجري…';

  @override
  String get result => 'النتيجة';

  @override
  String get historyHighlightsBehavior =>
      'يسلط السجل الضوء على السلوك غير المعتاد لمساعدتك على التدخل مبكرًا.';

  @override
  String get historyAnalysisTooltip => 'تحليل LSTM: الحركات النشطة';

  @override
  String get aiAnalysis => 'تحليل الذكاء الاصطناعي';

  @override
  String get historyPeriod => 'الفترة المراد عرضها';

  @override
  String get historyPeriodHint => 'اختر عدد الأيام الأخيرة لعرضها';

  @override
  String get dayShort => 'ي';

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: '0 يوم',
    );
    return '$_temp0';
  }

  @override
  String get loadingHistory => 'جارٍ تحميل السجل…';

  @override
  String get errorOccurred => 'حدث خطأ.';

  @override
  String get noMeasurementForAnimal => 'لا توجد قياسات لهذا الحيوان.';

  @override
  String get analysisServiceUnavailable => 'خدمة التحليل غير متاحة مؤقتًا.';

  @override
  String get historyNetworkError =>
      'تعذر الاتصال بالخادم. تحقق من اتصالك أو حاول لاحقًا؛ قد تكون خدمة التحليل متوقفة لهذا الحيوان.';

  @override
  String get invalidHistoryPeriod => 'الفترة المطلوبة غير صالحة.';

  @override
  String get historyLoadError => 'حدث خطأ أثناء تحميل السجل.';

  @override
  String get historyUnavailable => 'السجل غير متاح';

  @override
  String get insufficientAiReference =>
      'بيانات مرجعية غير كافية للذكاء الاصطناعي';

  @override
  String get insufficientHistoryExplanation =>
      'لا يملك النموذج نقاطًا مرجعية كافية لحساب النشاط المعتاد.';

  @override
  String get activityChartTitle => 'نشاط الحيوان';

  @override
  String get noDataYet => 'لا توجد بيانات بعد';

  @override
  String get noActivityForAnimal => 'لا يوجد نشاط لعرضه لهذا الحيوان.';

  @override
  String get noActivityData => 'لا توجد بيانات نشاط لعرضها.';

  @override
  String get normalActivity => 'طبيعي';

  @override
  String get calmerThanUsual => 'أقل نشاطًا من المعتاد';

  @override
  String get moreActiveThanUsual => 'أكثر نشاطًا من المعتاد';

  @override
  String get usualRhythmAi => 'النشاط المعتاد (ذكاء اصطناعي)';

  @override
  String get noMeasurement => 'لا توجد قياسات';

  @override
  String get calm => 'هادئ';

  @override
  String get measured => 'تم القياس';

  @override
  String get partial => 'جزئي';

  @override
  String get noMeasurementThisDay => 'لا توجد قياسات في هذا اليوم';

  @override
  String get usualActivity => 'النشاط طبيعي';

  @override
  String get noReferenceForComparison => 'لا توجد بيانات مرجعية للمقارنة بعد';

  @override
  String incompleteDayNoEvaluation(Object hours) {
    return 'يوم غير مكتمل ($hours ساعة من القياسات): لا يمكن التقييم';
  }

  @override
  String get calmerThanUsualLong => 'أقل نشاطًا من المعتاد';

  @override
  String get moreActiveThanUsualLong => 'أكثر نشاطًا من المعتاد';

  @override
  String get daysMondayShort => 'اثن.';

  @override
  String get daysTuesdayShort => 'ثلا.';

  @override
  String get daysWednesdayShort => 'أرب.';

  @override
  String get daysThursdayShort => 'خمي.';

  @override
  String get daysFridayShort => 'جمع.';

  @override
  String get daysSaturdayShort => 'سبت';

  @override
  String get daysSundayShort => 'أحد';

  @override
  String usualStepsTooltip(Object steps) {
    return 'المعتاد: $steps خطوة';
  }

  @override
  String stepCount(Object steps) {
    return '$steps خطوة';
  }

  @override
  String get historyIncompleteDay => 'بيانات غير مكتملة';

  @override
  String get messengerTab => 'الرسائل';

  @override
  String get messengerTitle => 'المراسلة';

  @override
  String get messengerSearch => 'البحث في المحادثات';

  @override
  String get messengerAll => 'الكل';

  @override
  String get messengerPrivate => 'شخصية';

  @override
  String get messengerGroups => 'المجموعات';

  @override
  String get messengerNewConversation => 'محادثة جديدة';

  @override
  String get messengerNewDiscussion => 'محادثة جديدة';

  @override
  String get messengerCreateGroup => 'إنشاء مجموعة';

  @override
  String get messengerChoosePeople => 'اختيار المشاركين';

  @override
  String get messengerGroupName => 'اسم المجموعة';

  @override
  String get messengerMembers => 'مشاركون';

  @override
  String get messengerNoConversations => 'لا توجد محادثات بعد.';

  @override
  String get messengerNoConversationsDescription => 'ستظهر محادثاتك هنا.';

  @override
  String get messengerNoSearchResults => 'لم يتم العثور على نتائج.';

  @override
  String get messengerRecentContacts => 'جهات اتصال حديثة';

  @override
  String get messengerNoUsers => 'لا يوجد مستخدمون آخرون.';

  @override
  String get messengerLoadingError => 'تعذر تحميل المحادثات.';

  @override
  String get messengerRetry => 'إعادة المحاولة';

  @override
  String get messengerMessageHint => 'اكتب رسالة…';

  @override
  String get messengerSend => 'إرسال';

  @override
  String get messengerNoMessages => 'أرسل أول رسالة.';

  @override
  String get messengerYou => 'أنت';

  @override
  String get messengerCancel => 'إلغاء';

  @override
  String get messengerCreate => 'إنشاء';

  @override
  String get messengerContinue => 'متابعة';

  @override
  String get messengerSelectOne => 'اختر مستخدمًا واحدًا على الأقل.';

  @override
  String get messengerGroupNameRequired => 'أدخل اسم المجموعة.';

  @override
  String get messengerAddMembers => 'إضافة مشاركين';

  @override
  String get messengerGroupCreated => 'تم إنشاء المجموعة';

  @override
  String get messengerConnectionError => 'المراسلة غير متاحة مؤقتًا.';

  @override
  String get messengerMessageError => 'تعذر إرسال الرسالة.';

  @override
  String get messengerDeleteMessage => 'حذف الرسالة';

  @override
  String get messengerDeleteForMe => 'حذف لديّ';

  @override
  String get messengerDeleteForEveryone => 'حذف لدى الجميع';

  @override
  String get messengerMessageDeleted => 'تم حذف هذه الرسالة.';

  @override
  String get messengerToday => 'اليوم';

  @override
  String get editAnimalPhoto => 'تعديل الصورة';

  @override
  String animalPhotoUpdated(Object id) {
    return 'تم تحديث صورة $id';
  }

  @override
  String get animalPhotoUpdateFailed => 'تعذر حفظ الصورة.';

  @override
  String get animalPhotoBackendNeedsUpdate =>
      'يجب تحديث الخادم لدعم الصور. أعد المحاولة بعد نشر التحديث.';

  @override
  String get animalPhotoSavedOffline =>
      'تم حفظ الصورة على هذا الجهاز؛ ستتم مزامنتها عند عودة الاتصال.';

  @override
  String get healthTab => 'الصحة';

  @override
  String get healthTitle => 'صحة الحيوانات';

  @override
  String get healthSync => 'مزامنة';

  @override
  String get healthSavedOffline =>
      'تم حفظ الرعاية على هذا الجهاز؛ ستتم مزامنتها عند عودة الاتصال.';

  @override
  String get healthSaved => 'تم حفظ سجل الرعاية.';

  @override
  String healthSyncComplete(int count) {
    return 'تمت مزامنة $count عنصرًا.';
  }

  @override
  String get healthSaveError => 'تعذر تأكيد حفظ سجل الرعاية.';

  @override
  String get healthSyncError => 'تعذرت المزامنة.';

  @override
  String get healthNoAnimals => 'لا توجد حيوانات متتبعة.';

  @override
  String get healthOfflineNoAnimals =>
      'لم يتم تنزيل أي حيوان على هذا الجهاز بعد. اتصل بالإنترنت مرة واحدة لعرضها دون اتصال لاحقًا.';

  @override
  String get healthChooseAnimal => 'اختر حيوانًا';

  @override
  String get healthOfflineBanner =>
      'لا يوجد اتصال: يتم عرض البيانات المحفوظة. ستتم مزامنة سجلات الرعاية عند عودة الاتصال.';

  @override
  String healthPendingCount(int count) {
    return '$count عنصرًا بانتظار المزامنة.';
  }

  @override
  String get healthHistory => 'سجل الرعاية';

  @override
  String get healthAdd => 'إضافة';

  @override
  String get healthAddTitle => 'إضافة سجل صحي';

  @override
  String get healthType => 'نوع الرعاية';

  @override
  String get healthTypeVaccination => 'تلقيح';

  @override
  String get healthTypeTreatment => 'علاج';

  @override
  String get healthTypeConsultation => 'زيارة الطبيب البيطري';

  @override
  String get healthTypeWeight => 'وزن';

  @override
  String get healthTypeNote => 'ملاحظة';

  @override
  String get healthTitleField => 'العنوان';

  @override
  String get healthRequired => 'هذا الحقل مطلوب.';

  @override
  String get healthWeightKg => 'الوزن (كغ)';

  @override
  String get healthWeightInvalid => 'أدخل وزنًا أكبر من 0 ولا يتجاوز 1500 كغ.';

  @override
  String get healthDate => 'التاريخ';

  @override
  String get healthAddDueDate => 'إضافة موعد قادم (اختياري)';

  @override
  String get healthDueDate => 'الموعد القادم';

  @override
  String get healthNote => 'ملاحظات (اختياري)';

  @override
  String get healthPendingSync => 'بانتظار المزامنة';

  @override
  String get healthEmpty => 'لا توجد سجلات رعاية لهذا الحيوان.';

  @override
  String get offlineCacheBanner => 'البيانات محفوظة على الجهاز';

  @override
  String get offlineSaveQueued => 'تم حفظ التعديل محليًا وبانتظار المزامنة.';

  @override
  String get animalSaleTab => 'بطاقات البيع';

  @override
  String get animalSaleTitle => 'بيع الحيوانات بسرية';

  @override
  String get animalSaleAdd => 'بطاقة جديدة';

  @override
  String get animalSaleFormTitle => 'بطاقة سرية';

  @override
  String get animalSalePrivacyHint =>
      'تبقى هذه البطاقة خاصة. لا يمكن الاطلاع عليها إلا من قبل المستلمين الذين تختارهم.';

  @override
  String get animalSaleEmpty => 'لا توجد بطاقات بيع.';

  @override
  String get animalSaleError => 'تعذر تحميل البطاقة أو حفظها.';

  @override
  String get animalSaleSaved => 'تم حفظ البطاقة الخاصة.';

  @override
  String get animalSaleId => 'معرّف الحيوان';

  @override
  String get animalSaleBreed => 'النوع / السلالة';

  @override
  String get animalSaleAgeSex => 'العمر / الجنس';

  @override
  String get animalSalePrice => 'السعر المطلوب';

  @override
  String get animalSalePriceInvalid => 'أدخل سعرًا أكبر من صفر.';

  @override
  String get animalSaleHealth => 'الحالة الصحية';

  @override
  String get animalSaleNotes => 'ملاحظات';

  @override
  String get animalSaleSavePrivate => 'حفظ بشكل خاص';

  @override
  String get animalSaleShare => 'مشاركة مع مستخدم';

  @override
  String get animalSaleShareTitle => 'اختر مستلمًا';

  @override
  String get animalSaleNoRecipients =>
      'لا يوجد مستخدم آخر متاح في هذه المزرعة.';

  @override
  String get animalSaleShared => 'تمت مشاركة البطاقة مع المستلم المختار.';

  @override
  String get animalSaleSharedWith => 'المستلمون المصرح لهم';

  @override
  String get animalSaleRevokeTitle => 'هل تريد إلغاء الوصول إلى البطاقة؟';

  @override
  String animalSaleRevokeConfirmation(Object name) {
    return 'هل تريد إلغاء وصول $name إلى هذه البطاقة؟';
  }

  @override
  String get animalSaleRevoke => 'إلغاء الوصول';

  @override
  String animalSaleSharedBy(Object name) {
    return 'تمت المشاركة بواسطة $name';
  }

  @override
  String get animalContractCreate => 'إنشاء عقد بيع PDF';

  @override
  String get animalContractTitle => 'عقد بيع حيوانات';

  @override
  String get animalContractSeller => 'اسم البائع';

  @override
  String get animalContractBuyer => 'اسم المشتري';

  @override
  String get animalContractAnimals => 'الحيوان/الحيوانات المبيعة';

  @override
  String get animalContractAnimalsHint =>
      'أدخل معرّفًا واحدًا في كل سطر أو افصل بين المعرّفات بفواصل.';

  @override
  String get animalContractDate => 'تاريخ البيع';

  @override
  String get animalContractTime => 'وقت البيع';

  @override
  String get animalContractPlace => 'مكان البيع';

  @override
  String get animalContractPrice => 'إجمالي سعر البيع';

  @override
  String get animalContractPriceInvalid => 'أدخل مبلغًا أكبر من صفر.';

  @override
  String get animalContractStatement =>
      'يقر الطرفان باتفاقهما على بيع الحيوانات المذكورة أعلاه.';

  @override
  String get animalContractSellerSignature => 'توقيع البائع';

  @override
  String get animalContractBuyerSignature => 'توقيع المشتري';

  @override
  String get animalContractGeneratePdf => 'إنشاء ملف PDF';

  @override
  String get animalContractPrintDialogOpened =>
      'تم فتح نافذة الطباعة. اختر «حفظ بتنسيق PDF» لحفظ العقد.';

  @override
  String get animalContractPdfError => 'تعذر فتح نافذة حفظ ملف PDF.';

  @override
  String get animalContractFormIntro =>
      'أدخل بيانات الطرفين وتفاصيل البيع بوضوح.';

  @override
  String get animalContractPartiesSection => 'بيانات الأطراف';

  @override
  String get animalContractAnimalsSection => 'الحيوانات المبيعة';

  @override
  String get animalContractMeetingSection => 'التاريخ والوقت والمكان';

  @override
  String get animalContractPdfSubtitle =>
      'وثيقة تثبت الاتفاق بين البائع والمشتري.';

  @override
  String get animalContractSellerData => 'بيانات البائع';

  @override
  String get animalContractBuyerData => 'بيانات المشتري';

  @override
  String get animalContractSaleDetails => 'تفاصيل البيع';

  @override
  String get phoneDirectoryTitle => 'دليل الهاتف';

  @override
  String get phoneDirectoryMyNumber => 'رقمي';

  @override
  String get phoneDirectoryPrivacyHint =>
      'الأرقام المسجلة ظاهرة لمستخدمي هذه المزرعة. يمكنك تعديل رقمك أو حذفه.';

  @override
  String get phoneDirectoryNumberEdit => 'تعديل رقمي';

  @override
  String get phoneDirectoryNumberDelete => 'حذف رقمي';

  @override
  String get phoneDirectoryDeleteConfirmation =>
      'سيُحذف رقمك من دليل المزرعة. هل تؤكد الحذف؟';

  @override
  String get phoneDirectoryNoPhone => 'لم يتم تسجيل رقم بعد.';

  @override
  String get phoneDirectoryNumberSaved => 'تم حفظ الرقم.';

  @override
  String get phoneDirectoryNumberRemoved => 'تم حذف الرقم من الدليل.';

  @override
  String get phoneDirectoryUpdateError => 'تعذر تحديث الرقم.';

  @override
  String get phoneDirectoryLoadError => 'تعذر تحميل دليل الهاتف.';

  @override
  String get phoneDirectoryContacts => 'جهات اتصال المزرعة';

  @override
  String get phoneDirectorySearch => 'ابحث عن جهة اتصال...';

  @override
  String get phoneDirectoryEmpty => 'لم يسجل أي مستخدم آخر رقمه بعد.';

  @override
  String get phoneDirectoryCopied => 'تم نسخ الرقم.';

  @override
  String get phoneDirectoryCopy => 'نسخ الرقم';

  @override
  String get toWatch => 'للمتابعة';

  @override
  String get statusAllGrouped => 'جميع الحيوانات مجتمعة';

  @override
  String get statusAllGroupedDesc => 'لا يوجد حيوان بعيد عن القطيع الرئيسي.';

  @override
  String get statusWatch => 'حيوانات تحتاج إلى متابعة';

  @override
  String statusAwayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# حيوان بعيد',
      many: '# حيوانًا بعيدًا',
      few: '# حيوانات بعيدة',
      two: 'حيوانان بعيدان',
      one: 'حيوان واحد بعيد',
      zero: 'لا توجد حيوانات بعيدة',
    );
    return '$_temp0';
  }

  @override
  String get statusAlert => 'تنبيه: توجد حيوانات بعيدة';

  @override
  String get totalAnimals => 'الإجمالي';

  @override
  String get inHerd => 'في القطيع';

  @override
  String get awayLabel => 'بعيد';

  @override
  String get fromMainHerd => 'عن القطيع الرئيسي';

  @override
  String get seeOnMap => 'عرض على الخريطة';

  @override
  String get showLess => 'عرض أقل';

  @override
  String showAll(int count) {
    return 'عرض جميع الحيوانات ($count)';
  }

  @override
  String get plusMenuSubtitle => 'كل أدواتك في مكان واحد';

  @override
  String get plusMenuClose => 'إغلاق القائمة';

  @override
  String get plusMenuLivestockSection => 'إدارة تربية الماشية';

  @override
  String get plusMenuActivitySection => 'إدارة النشاط';

  @override
  String get plusMenuAccountSection => 'الحساب';

  @override
  String get plusMenuAdministrationSection => 'الإدارة';

  @override
  String get plusMenuOtherSection => 'أدوات أخرى';

  @override
  String get plusMenuNotificationsDescription => 'عرض التنبيهات';

  @override
  String get plusMenuAnimalsDescription => 'إدارة حيواناتك';

  @override
  String get plusMenuHealthDescription => 'المتابعة الصحية';

  @override
  String get plusMenuHistoryDescription => 'عرض نشاط الحيوانات';

  @override
  String get plusMenuMessagesDescription => 'محادثاتك';

  @override
  String get plusMenuSettingsDescription => 'تخصيص التطبيق';

  @override
  String get plusMenuWorkTimeDescription => 'متابعة ساعات العمل';

  @override
  String get plusMenuSalesDescription => 'إدارة المبيعات';

  @override
  String get plusMenuWorkAdminDescription => 'متابعة نشاط المستخدمين';

  @override
  String get plusMenuProfileDescription => 'معلومات الحساب';

  @override
  String get plusMenuUsersDescription => 'إدارة المستخدمين';

  @override
  String get plusMenuFallbackDescription => 'فتح هذه الميزة';
}
