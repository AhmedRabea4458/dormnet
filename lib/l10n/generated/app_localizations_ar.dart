// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'NetScope';

  @override
  String get navDashboard => 'الرئيسية';

  @override
  String get navHistory => 'السجل';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonDismiss => 'تجاهل';

  @override
  String get commonClear => 'مسح';

  @override
  String get unassigned => 'غير مُصنَّف';

  @override
  String get unassignedManual => 'غير مُصنَّف (يدوي)';

  @override
  String get unassignedRecovered => 'غير مُصنَّف (مستعاد)';

  @override
  String get unknownNetwork => 'شبكة غير معروفة';

  @override
  String get unknown => 'غير معروف';

  @override
  String get unknownDuration => 'مدة غير معروفة';

  @override
  String get notRecorded => 'غير مسجّل';

  @override
  String percentLabel(String percent) {
    return '$percent%';
  }

  @override
  String get onboardingTitle => 'قبل أن تبدأ';

  @override
  String get onboardingPoint1 =>
      'يقيس NetScope حركة مرور واجهة Wi-Fi بالكامل — وليس لكل شبكة محفوظة أو SSID على حدة.';

  @override
  String get onboardingPoint2 =>
      'التسميات تنظّم سجلك فقط. اختيار تسمية لا يوصّل جهازك بالـ Wi-Fi.';

  @override
  String get onboardingPoint3 =>
      'الإدخالات اليدوية منفصلة عن الاستخدام المقيس ولا تُحتسب في تنبيهات الحد اليومي.';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingFinish => 'إنهاء';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLanguageSection => 'اللغة';

  @override
  String get settingsLanguageSystem => 'افتراضي النظام';

  @override
  String get settingsLanguageSystemSubtitle => 'اتبع لغة جهازك';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsHelpEntry => 'كيف يعمل NetScope';

  @override
  String get settingsHelpSubtitle =>
      'كيف يعمل القياس والتسميات وأنواع السجلات والتنبيهات';

  @override
  String get settingsOnboardingReplay => 'إظهار المقدمة مرة أخرى';

  @override
  String get settingsOnboardingReplaySubtitle =>
      'راجع أساسيات القياس والتسميات في الرئيسية';

  @override
  String get helpTitle => 'كيف يعمل NetScope';

  @override
  String get helpIntro =>
      'NetScope مراقب محلي لحركة مرور الإنترنت على جهاز Android. إليك كيف ترتبط أرقامه وتسمياته ببعضها.';

  @override
  String get helpMeasurementTitle => 'كيف يتم قياس الاستخدام';

  @override
  String get helpMeasurementBody =>
      'يقيس NetScope حركة مرور واجهة Wi-Fi بالكامل على جهازك. يسجّل إجمالي التنزيل والرفع، وليس البايتات لكل شبكة محفوظة أو لكل SSID. حفظ تسمية شبكة أو اختيارها لا يوصّل جهازك بالـ Wi-Fi.';

  @override
  String get helpLabelsTitle => 'ماذا تفعل تسميات الشبكات';

  @override
  String get helpLabelsBody =>
      'أسماء الشبكات المحفوظة تنظّم سجل جلساتك وتصنّفه فقط. اختيار تسمية في الرئيسية يخبر NetScope كيف يسمّي الجلسة التالية؛ ولا يوصّل بالـ Wi-Fi ولا يبدّل الشبكات ولا يفصل حركة المرور.';

  @override
  String get helpRecordTypesTitle => 'السجلات المقيسة والمستعادة واليدوية';

  @override
  String get helpRecordTypesBody =>
      'السجلات المقيسة تمثّل الاستخدام المسجّل أثناء نشاط المراقبة. السجلات المستعادة تمثّل استخدامًا استُرجع بعد انقطاع غير متوقع وفق الأدلة المتاحة وحدود النظام، وتبقى غير مُصنَّفة عندما يتعذّر التحقق من الشبكة. الإدخالات اليدوية هي استخدام تاريخي تضيفه بنفسك ولا تُعامَل كجلسات مقيسة.';

  @override
  String get helpUnassignedTitle => 'الجلسات غير المُصنَّفة';

  @override
  String get helpUnassignedBody =>
      'الجلسات غير المُصنَّفة سجلات حقيقية ليس لها تسمية شبكة بعد. يمكنك تحديد جلسات غير مُصنَّفة في السجل وإعادة تصنيفها لاحقًا إلى شبكة محفوظة؛ تتغير التسمية فقط وتبقى البايتات المقيسة والأوقات كما هي.';

  @override
  String get helpAlertsTitle => 'تنبيهات الاستخدام اليومي';

  @override
  String get helpAlertsBody =>
      'يحتسب الحد اليومي استخدام المقيس + المستعاد في يوم التقارير الحالي بتوقيت Africa/Cairo. تُستبعد الإدخالات اليدوية من تنبيهات الحد اليومي. تُقيَّم التنبيهات عند 50% و80% و100% من الحد (أو العتبات التي تختارها)، وكل عتبة ترسل تنبيهًا مرة واحدة على الأكثر في يوم التقارير.';

  @override
  String get helpAlertsBackgroundTitle =>
      'تقييم التنبيهات وحدود العمل في الخلفية';

  @override
  String get helpAlertsBackgroundBody =>
      'تُقيَّم تنبيهات الاستخدام اليومي أثناء تشغيل NetScope وعند تحديث المراقبة. قد يؤخر Android أو يوقف العمل في الخلفية، لذا لا تُضمن وصول التنبيهات في اللحظة الدقيقة لتجاوز الحد أو أثناء إغلاق التطبيق تمامًا.';

  @override
  String get helpMonitoringTitle => 'بدء المراقبة وإيقافها';

  @override
  String get helpMonitoringBody =>
      'تبدأ المراقبة من الرئيسية عند اتصال Wi-Fi. تستمر في الخلفية بعد مغادرة التطبيق ويمكن إيقافها من الرئيسية أو من الإشعار المستمر. يمكن لشبكة واحدة فقط تسمية الجلسة النشطة في كل مرة؛ تغيير الشبكة أثناء المراقبة يقسّم الجلسة فتحتفظ حركة المرور السابقة بتسميتها القديمة.';

  @override
  String get helpManualTitle => 'إضافة استخدام تاريخي';

  @override
  String get helpManualBody =>
      'استخدم «إضافة استخدام» في السجل لتسجيل استخدام يعود إلى ما قبل بدء المراقبة. يمكن أن تتضمن الإدخالات اليدوية التاريخ وأوقات بدء وانتهاء اختيارية وكميات التنزيل والرفع وتسمية الشبكة وملاحظات. وهي منفصلة عن السجلات المقيسة ولا تُحتسب أبدًا في تنبيهات الحد اليومي.';

  @override
  String get helpOverviewTitle => 'قراءة نظرة عامة على الاستخدام والتحليل';

  @override
  String get helpOverviewBody =>
      'تلخّص «نظرة عامة على الاستخدام» في الرئيسية السجلات المكتملة للفترة المختارة وتستبعد الجلسة المباشرة. تجمّع «تحليل الاستخدام» في السجل السجلات المكتملة حسب الفترة والشبكة، وتعرض التوزيع حسب المصدر عند وجود بيانات مستعادة أو يدوية، وتدوّر الجلسات النشطة عند منتصف الليل بتوقيت Africa/Cairo ليبقى الإجمالي اليومي دقيقًا.';

  @override
  String get helpPrivacyTitle => 'الأذونات والخصوصية المحلية';

  @override
  String get helpPrivacyBody =>
      'يعمل NetScope دون اتصال بالإنترنت، ويخزّن سجلات الاستخدام والتسميات والملاحظات والإعدادات محليًا على جهازك. تم تعطيل Android Auto Backup. يُطلب إذن الموقع فقط عند الحاجة لقراءة اسم شبكة Wi-Fi الحالية (SSID)، ولا يجمع التطبيق الإحداثيات الجغرافية أو يخزّنها. تستمر مراقبة الاستخدام حتى في حالة رفض إذن الموقع. يؤدي مسح بيانات التطبيق أو إلغاء تثبيته إلى حذف البيانات المحلية.';

  @override
  String get dashboardAlertsTooltip => 'تنبيهات الاستخدام اليومي';

  @override
  String dashboardNetworkSavedAssigned(String name) {
    return 'تم حفظ الشبكة \"$name\" وتعيينها.';
  }

  @override
  String dashboardNetworkSaved(String name) {
    return 'تم حفظ الشبكة \"$name\".';
  }

  @override
  String dashboardNetworkChanged(String name) {
    return 'تم تغيير شبكة الجلسة إلى $name.';
  }

  @override
  String get dashboardMeasureNote =>
      'تُقاس حركة المرور لواجهة Wi-Fi بالكامل — وليس لكل SSID. الشبكات المحفوظة تنظّم الجلسات وتصنّفها فقط ولا تفصل الاستخدام.';

  @override
  String get currentSessionTitle => 'الجلسة الحالية';

  @override
  String get statusIdle => 'متوقف';

  @override
  String get statusMonitoring => 'قيد المراقبة';

  @override
  String get statusConnectionLost => 'انقطع الاتصال';

  @override
  String get statusError => 'خطأ';

  @override
  String get wifiNotConnected => 'Wi-Fi: غير متصل';

  @override
  String get wifiConnected => 'Wi-Fi: متصل';

  @override
  String get sessionNetworkNone => 'شبكة الجلسة: —';

  @override
  String get sessionNetworkUnassigned => 'شبكة الجلسة: غير مُصنَّفة';

  @override
  String sessionNetworkNamed(String name) {
    return 'شبكة الجلسة: $name';
  }

  @override
  String get connectionLostNotice => 'انقطع الاتصال — توقفت المراقبة';

  @override
  String get measurementUnavailable =>
      'قياس حركة المرور غير متاح على هذا الجهاز أو إصدار Android هذا';

  @override
  String ssidLine(String ssid) {
    return 'SSID: \"$ssid\"';
  }

  @override
  String get unavailableValue => 'غير متاح';

  @override
  String get totalTraffic => 'إجمالي حركة المرور';

  @override
  String get lastMeasured => 'آخر قياس';

  @override
  String get metricDownload => 'تنزيل';

  @override
  String get metricUpload => 'رفع';

  @override
  String get metricDuration => 'المدة';

  @override
  String get startMonitoring => 'بدء المراقبة';

  @override
  String get starting => 'جارٍ البدء...';

  @override
  String get connectToWifiToStart => 'اتصل بالـ Wi-Fi لبدء المراقبة';

  @override
  String get stopMonitoring => 'إيقاف المراقبة';

  @override
  String get stopping => 'جارٍ الإيقاف...';

  @override
  String get monitoringBackgroundNote =>
      'تستمر المراقبة في الخلفية — يمكنك إغلاق التطبيق.';

  @override
  String get monitoringCardTitle => 'المراقبة';

  @override
  String get monitoringNotMonitoring => 'غير قيد المراقبة';

  @override
  String get monitoringConnectionLostBadge => 'انقطع الاتصال';

  @override
  String wifiConnectedWithSsid(String ssid) {
    return 'Wi-Fi: متصل — \"$ssid\"';
  }

  @override
  String get wifiConnectedNoSsid => 'Wi-Fi: متصل — اسم الشبكة غير متاح';

  @override
  String get start => 'بدء';

  @override
  String get monitoringBackgroundNoteMenu =>
      'تستمر المراقبة في الخلفية — يمكنك إغلاق التطبيق. أوقفها من الإشعار أو القائمة.';

  @override
  String get alertCardTitle => 'تنبيه الاستخدام اليومي';

  @override
  String get alertLoading => 'جارٍ التحميل';

  @override
  String get alertLoadingSubtitle => 'جارٍ تحميل الاستخدام اليومي...';

  @override
  String get alertUnavailableSubtitle =>
      'الاستخدام غير متاح — تعذّر قراءة البيانات المؤكدة';

  @override
  String get alertNoLimit => 'لا يوجد حد';

  @override
  String alertNoLimitSubtitle(String used) {
    return '$used مستخدَم اليوم • لم يُحدَّد حد';
  }

  @override
  String alertSubtitleRemaining(String used, String limit, String remaining) {
    return '$used / $limit • $remaining متبقٍ';
  }

  @override
  String alertSubtitleLimitReached(String used, String limit) {
    return '$used / $limit • تم بلوغ الحد';
  }

  @override
  String get alertDisabled => 'معطّل';

  @override
  String get alertApproaching => 'قريب من الحد';

  @override
  String get alertLimitReached => 'تم بلوغ الحد';

  @override
  String get alertsTitle => 'تنبيهات الاستخدام اليومي';

  @override
  String get alertsValidationInvalidNumber =>
      'أدخل حدًا رقميًا صالحًا بالجيجابايت.';

  @override
  String get alertsValidationLimitRequired =>
      'أدخل حدًا يوميًا موجبًا بالجيجابايت لتفعيل التنبيهات.';

  @override
  String get alertsValidationSelectThreshold =>
      'اختر عتبة تنبيه واحدة على الأقل.';

  @override
  String get alertsSaved => 'تم حفظ إعدادات تنبيه الاستخدام اليومي.';

  @override
  String get alertsEnableTitle => 'تفعيل التنبيهات اليومية';

  @override
  String get alertsEnableSubtitle =>
      'حد واحد شامل لكل الشبكات (يوم Africa/Cairo)';

  @override
  String get alertsLimitLabel => 'الحد اليومي (جيجابايت)';

  @override
  String get alertsLimitHint => 'مثال: 2 أو 1.5';

  @override
  String get alertsThresholdsTitle => 'عتبات التنبيه';

  @override
  String get alertsCountsNote =>
      'يحتسب استخدام المقيس + المستعاد فقط. تُستبعد الإدخالات اليدوية.';

  @override
  String get alertsSaving => 'جارٍ الحفظ...';

  @override
  String get alertsSaveSettings => 'حفظ الإعدادات';

  @override
  String get alertsSummaryTitle => 'ملخص استخدام اليوم';

  @override
  String get alertsUsageUnavailable => 'الاستخدام غير متاح';

  @override
  String get alertsUnableReadUsage => 'تعذّرت قراءة الاستخدام المؤكد الآن.';

  @override
  String get alertsNoLimitConfigured => 'لم يُحدَّد حد يومي بعد.';

  @override
  String alertsLimitReachedSummary(String percent, String remaining) {
    return 'تم بلوغ الحد ($percent%) • $remaining متبقٍ';
  }

  @override
  String alertsUsedSummary(String percent, String remaining) {
    return '$percent% مستخدَم • $remaining متبقٍ';
  }

  @override
  String alertsIncludesRecovered(String measured, String recovered) {
    return 'يتضمن $measured مقيسًا و$recovered مستعادًا.';
  }

  @override
  String get alertsNotificationsEnabledTitle => 'الإشعارات مفعّلة';

  @override
  String get alertsNotificationsEnabledSubtitle =>
      'تُفحص التنبيهات أثناء تشغيل NetScope أو تحديثه؛ ويخضع الإرسال في الخلفية لقيود نظام Android.';

  @override
  String get alertsPermissionDenied =>
      'إذن الإشعارات مرفوض. فعّله من إعدادات Android لتلقي التنبيهات.';

  @override
  String get alertsAppNotificationsOff =>
      'إشعارات التطبيق متوقفة في إعدادات نظام Android.';

  @override
  String get alertsChannelDisabled =>
      'قناة «تنبيهات الاستخدام اليومي» معطّلة في إعدادات نظام Android.';

  @override
  String get alertsPermissionUnknown =>
      'تعذّر التحقق من حالة إذن الإشعارات على هذه المنصة.';

  @override
  String get alertsNotificationsDisabled => 'الإشعارات معطّلة';

  @override
  String get alertsOpenSettings => 'فتح إعدادات الإشعارات';

  @override
  String get alertsLoadFailed =>
      'تعذّر تحميل إعدادات التنبيهات. حاول مرة أخرى.';

  @override
  String get alertsSaveFailed => 'تعذّر حفظ إعدادات التنبيهات. حاول مرة أخرى.';

  @override
  String get overviewTitle => 'نظرة عامة على الاستخدام';

  @override
  String get overviewCompletedOnly =>
      'الجلسات المكتملة فقط • تستبعد الجلسة المباشرة';

  @override
  String get overviewNoSessionsTitle => 'لا توجد جلسات مكتملة في هذه الفترة';

  @override
  String get overviewNoSessionsSubtitle =>
      'تظهر الجلسات هنا بعد إيقاف المراقبة أو تدوير Wi-Fi.';

  @override
  String get metricTotal => 'الإجمالي';

  @override
  String get overviewAllSessionsNetworks => 'كل الجلسات · كل الشبكات';

  @override
  String get usageOverviewLoadFailed =>
      'تعذّر تحميل بيانات الاستخدام. حاول مرة أخرى.';

  @override
  String get dateToday => 'اليوم';

  @override
  String get dateYesterday => 'أمس';

  @override
  String get dateThisWeek => 'هذا الأسبوع';

  @override
  String get dateLast7Days => 'آخر 7 أيام';

  @override
  String get dateLast30Days => 'آخر 30 يومًا';

  @override
  String get dateThisMonth => 'هذا الشهر';

  @override
  String get dateAllTime => 'كل الأوقات';

  @override
  String get dateCustomRange => 'نطاق مخصص';

  @override
  String get filterNetworkLabel => 'الشبكة:';

  @override
  String get filterPeriodLabel => 'الفترة:';

  @override
  String get filterAllNetworks => 'كل الشبكات';

  @override
  String get deletedNetwork => 'شبكة محذوفة';

  @override
  String get analysisNoMatchFilters => 'لا يوجد استخدام يطابق هذه المرشحات';

  @override
  String get analysisNoUsageYet => 'لم يُسجَّل استخدام بعد';

  @override
  String analysisNoMatchDetail(String network, String period) {
    return 'لا توجد جلسات مكتملة تطابق \"$network\" في $period.';
  }

  @override
  String get analysisEmptyDetail =>
      'ستظهر هنا الجلسات المكتملة كتحليل يومي لحركة المرور.';

  @override
  String get resetFilters => 'إعادة تعيين المرشحات';

  @override
  String get analysisTitle => 'تحليل الاستخدام';

  @override
  String get totalUsage => 'إجمالي الاستخدام';

  @override
  String get completedSessions => 'الجلسات المكتملة';

  @override
  String get breakdownBySource => 'التوزيع حسب المصدر';

  @override
  String get measured => 'مقيس';

  @override
  String get recovered => 'مستعاد';

  @override
  String get manual => 'يدوي';

  @override
  String get analysisFootnote =>
      'يتضمن الجلسات المكتملة فقط. تُدوَّر الجلسات تلقائيًا عند منتصف الليل بتوقيت Africa/Cairo للحفاظ على دقة الإجماليات اليومية.';

  @override
  String get usageAnalysisDateError =>
      'يجب أن يكون تاريخ البدء قبل تاريخ الانتهاء.';

  @override
  String get usageAnalysisLoadFailed => 'تعذّر تحميل تحليل الاستخدام.';

  @override
  String get noUsageDataPeriod => 'لا توجد بيانات استخدام لهذه الفترة';

  @override
  String get manualEntryEditTitle => 'تعديل إدخال يدوي';

  @override
  String get manualEntryAddTitle => 'إضافة استخدام يدوي';

  @override
  String get manualEntrySubtitle =>
      'سجّل استخدامًا تاريخيًا من قبل بدء المراقبة.';

  @override
  String get fieldDate => 'التاريخ';

  @override
  String get fieldTimeRangeOptional => 'النطاق الزمني (اختياري)';

  @override
  String get timeStart => 'البداية';

  @override
  String get timeEnd => 'النهاية';

  @override
  String get manualEntryProvideBothTimesHelp =>
      'أدخل الوقتين معًا أو اتركهما فارغين.';

  @override
  String get fieldDownload => 'التنزيل';

  @override
  String get fieldUpload => 'الرفع';

  @override
  String get fieldNetwork => 'الشبكة';

  @override
  String get fieldNotesOptional => 'ملاحظات (اختيارية)';

  @override
  String get manualEntryNotesHint => 'مثال: \"استخدام الصباح قبل التثبيت\"';

  @override
  String get manualEntrySaveChanges => 'حفظ التغييرات';

  @override
  String get manualEntrySaveEntry => 'حفظ الإدخال';

  @override
  String get manualEntryErrorBothTimes =>
      'أدخل وقتي البدء والانتهاء معًا أو اتركهما فارغين.';

  @override
  String get manualEntryErrorEndAfterStart =>
      'يجب أن يكون وقت الانتهاء بعد وقت البدء.';

  @override
  String get manualEntryErrorAtLeastOne =>
      'يجب أن يكون التنزيل أو الرفع أكبر من صفر.';

  @override
  String get manualEntryErrorInvalidNumber => 'أدخل رقمًا صالحًا غير سالب';

  @override
  String get manualEntryErrorSaveFailed => 'تعذّر حفظ الإدخال. حاول مرة أخرى.';

  @override
  String get datePickerUsageDateHelp => 'اختر تاريخ الاستخدام';

  @override
  String get timePickerStartHelp => 'وقت البدء';

  @override
  String get timePickerEndHelp => 'وقت الانتهاء';

  @override
  String get manualEntrySaved => 'تم حفظ الإدخال اليدوي.';

  @override
  String sessionNumber(String id) {
    return 'الجلسة #$id';
  }

  @override
  String get recoveredNotice =>
      'مستعادة عبر انقطاع غير متوقع في المراقبة. بقيت غير مُصنَّفة لأن الشبكة الدقيقة أثناء الانقطاع لا يمكن التحقق منها.';

  @override
  String bytesValue(String bytes) {
    return '$bytes بايت';
  }

  @override
  String get started => 'البداية';

  @override
  String get ended => 'النهاية';

  @override
  String get timeRange => 'النطاق الزمني';

  @override
  String get deleteEntryTitle => 'حذف الإدخال';

  @override
  String get deleteEntryBody =>
      'سيؤدي هذا إلى حذف إدخال الاستخدام اليدوي نهائيًا. لا يمكن التراجع عن ذلك.';

  @override
  String get entryDeleted => 'تم حذف الإدخال.';

  @override
  String get deleteEntryFailed => 'تعذّر حذف الإدخال. حاول مرة أخرى.';

  @override
  String downPrefix(String value) {
    return 'تنزيل: $value';
  }

  @override
  String upPrefix(String value) {
    return 'رفع: $value';
  }

  @override
  String reassignTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إعادة تصنيف $count جلسات',
      one: 'إعادة تصنيف جلسة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get reassignSubtitle =>
      'تتغير تسمية الشبكة فقط. يبقى التنزيل والرفع والإجمالي والأوقات كما قيست تمامًا.';

  @override
  String get reassignCreateNetwork => 'إنشاء شبكة';

  @override
  String get reassignNewNetwork => 'شبكة جديدة…';

  @override
  String get reassignNetworkNameLabel => 'اسم الشبكة';

  @override
  String get reassignNetworkNameHint => 'مثال: Wi-Fi السكن';

  @override
  String get reassignApplying => 'جارٍ التطبيق…';

  @override
  String get reassignConfirm => 'تأكيد إعادة التصنيف';

  @override
  String get reassignErrorNameRequired => 'أدخل اسمًا للشبكة الجديدة.';

  @override
  String get reassignErrorSelectSaved => 'اختر شبكة محفوظة.';

  @override
  String get reassignErrorDuplicate => 'توجد شبكة بهذا الاسم بالفعل.';

  @override
  String get classificationChangesTitle => 'تغييرات التصنيف';

  @override
  String get classificationChangesSubtitle =>
      'سجل محلي لإعادات التصنيف. لا يغادر هذا الجهاز أبدًا.';

  @override
  String get classificationChangesLoadError => 'تعذّر تحميل سجل التغييرات.';

  @override
  String get classificationChangesEmpty => 'لا توجد تغييرات تصنيف بعد.';

  @override
  String classificationChangesEntry(int count, String network) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسات',
      one: 'جلسة واحدة',
    );
    return '$_temp0 ← $network';
  }

  @override
  String get undone => 'تم التراجع';

  @override
  String get confirmNetworkTitle => 'تغيير شبكة الجلسة؟';

  @override
  String confirmNetworkCurrent(String currentLabel) {
    return 'تبقى حركة المرور المقيسة حتى الآن مسجّلة باسم “$currentLabel”.';
  }

  @override
  String confirmNetworkNext(String nextLabel) {
    return 'تُسجَّل حركة المرور الجديدة باسم “$nextLabel”. تستمر المراقبة في العمل.';
  }

  @override
  String get confirmNetworkNote =>
      'يمكن أن تكون شبكة واحدة نشطة فقط في كل مرة، لذا يحصل السجل على إدخال منفصل لكل جزء.';

  @override
  String get change => 'تغيير';

  @override
  String get addNetworkTitle => 'إضافة شبكة Wi-Fi';

  @override
  String get addNetworkDescription =>
      'أدخل اسمًا لتعريف ملف هذه الشبكة (مثال: Wi-Fi السكن، المكتبة).';

  @override
  String get addNetworkNameLabel => 'اسم الشبكة';

  @override
  String get addNetworkNameHint => 'مثال: Wi-Fi السكن';

  @override
  String get addNetworkSaveFailed => 'تعذّر حفظ الشبكة. حاول مرة أخرى.';

  @override
  String get chooseNetworkTitle => 'اختر الشبكة';

  @override
  String get chooseNetworkSubtitle => 'عيّن اتصال Wi-Fi الحالي إلى ملف تعريف.';

  @override
  String get chooseNetworkEmptyTitle => 'لا توجد شبكات محفوظة بعد.';

  @override
  String get chooseNetworkEmptySubtitle =>
      'أضف ملف شبكة في الرئيسية لتصنيف الجلسات.';

  @override
  String get keepUnassigned => 'إبقاء غير مُصنَّف';

  @override
  String get nextSessionNetworkTitle => 'شبكة الجلسة التالية';

  @override
  String get addNetwork => 'إضافة شبكة';

  @override
  String get noSavedNetworksUnassigned =>
      'لا توجد شبكات محفوظة. ستبدأ الجلسات كغير مُصنَّفة.';

  @override
  String get labelsNote =>
      'تُستخدم التسميات لتصنيف الجلسات في التقارير. لا توصّل الجهاز بالـ Wi-Fi.';

  @override
  String get sessionNetworkTitle => 'شبكة الجلسة';

  @override
  String get noSavedNetworksYet => 'لا توجد شبكات محفوظة بعد';

  @override
  String get saveNetworkToClassify =>
      'احفظ اسم شبكة (مثل Wi-Fi السكن) لتصنيف الجلسات.';

  @override
  String get savedNetworkDetected => 'تم اكتشاف شبكة محفوظة';

  @override
  String get newNetworkDetected => 'تم اكتشاف شبكة جديدة';

  @override
  String savedNetworkDetectedBody(String ssid, String name) {
    return '“$ssid” يطابق ملفك المحفوظ “$name”. هل تريد استخدامه لهذه الجلسة؟ تبقى حركة المرور المقيسة حتى الآن غير مُصنَّفة.';
  }

  @override
  String newNetworkDetectedBody(String ssid) {
    return '“$ssid” غير محفوظ بعد. هل تريد إضافته واستخدامه لهذه الجلسة؟ تبقى حركة المرور المقيسة حتى الآن غير مُصنَّفة.';
  }

  @override
  String useNamedNetwork(String name) {
    return 'استخدام “$name”';
  }

  @override
  String get addAndUse => 'إضافة واستخدام';

  @override
  String get historyTitle => 'سجل الجلسات';

  @override
  String get tabSessions => 'الجلسات';

  @override
  String get tabUsageAnalysis => 'تحليل الاستخدام';

  @override
  String reassignedSnackbar(int count, String network) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إعادة تصنيف $count جلسات إلى $network.',
      one: 'تمت إعادة تصنيف جلسة واحدة إلى $network.',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'تراجع';

  @override
  String get reassignmentUndone => 'تم التراجع عن إعادة التصنيف.';

  @override
  String get undoFailed => 'تعذّر التراجع عن التغيير. حاول مرة أخرى.';

  @override
  String selectedUnassignedCount(int count) {
    return 'تم تحديد $count غير مُصنَّفة';
  }

  @override
  String get reassign => 'إعادة تصنيف';

  @override
  String get noSessionsMatch => 'لا توجد جلسات تطابق المرشحات';

  @override
  String get noSessionsMatchHint => 'جرّب اختيار شبكة أو نطاق تاريخ مختلف.';

  @override
  String get noSessionsRecorded => 'لم تُسجَّل جلسات بعد';

  @override
  String get noSessionsRecordedHint =>
      'ابدأ جلسة وأوقفها في الرئيسية لترى سجل حركة المرور هنا.';

  @override
  String get addUsage => 'إضافة استخدام';

  @override
  String get addManualUsageTooltip => 'إضافة إدخال استخدام تاريخي يدوي';

  @override
  String alertTitleUsage(int threshold) {
    return 'تنبيه استخدام البيانات اليومي ($threshold%)';
  }

  @override
  String alertTitleLimitReached(int threshold) {
    return 'تم بلوغ حد البيانات اليومي ($threshold%)';
  }

  @override
  String alertBodyUsage(String used, String limit) {
    return 'استُخدم $used من $limit اليوم (Africa/Cairo). تُستبعد الإدخالات اليدوية.';
  }

  @override
  String get errorNetworkNameEmpty => 'لا يمكن أن يكون اسم الشبكة فارغًا.';

  @override
  String errorNetworkDuplicate(String name) {
    return 'توجد شبكة باسم \"$name\" بالفعل.';
  }

  @override
  String get errorSessionEndBeforeStart =>
      'لا يمكن أن يكون وقت انتهاء الجلسة قبل وقت البدء.';

  @override
  String get errorSessionNegativeDuration =>
      'لا يمكن أن تكون مدة الجلسة سالبة.';

  @override
  String get errorSessionNegativeDownload =>
      'لا يمكن أن يكون حجم تنزيل الجلسة سالبًا.';

  @override
  String get errorSessionNegativeUpload =>
      'لا يمكن أن يكون حجم رفع الجلسة سالبًا.';

  @override
  String get errorSessionNegativeTotal =>
      'لا يمكن أن يكون إجمالي حجم الجلسة سالبًا.';

  @override
  String get errorSessionRetrieveFailed => 'تعذّر استرجاع الجلسة المحفوظة.';

  @override
  String get errorManualNegativeBytes =>
      'لا يمكن أن يكون حجم التنزيل أو الرفع سالبًا.';

  @override
  String get errorManualBothZero => 'يجب أن يكون التنزيل أو الرفع أكبر من صفر.';

  @override
  String get errorManualTimesBothOrNeither =>
      'يجب إدخال وقتي البدء والانتهاء معًا أو تركهما فارغين.';

  @override
  String get errorManualEndAfterStart =>
      'يجب أن يكون وقت الانتهاء بعد وقت البدء.';

  @override
  String get errorManualNotFound => 'الجلسة غير موجودة.';

  @override
  String get errorManualOnlyEdit => 'يمكن تعديل السجلات اليدوية فقط.';

  @override
  String get errorManualOnlyDelete => 'يمكن حذف السجلات اليدوية فقط.';

  @override
  String get errorManualCreateRetrieveFailed =>
      'تعذّر استرجاع الجلسة اليدوية التي أُنشئت حديثًا.';

  @override
  String get errorManualUpdateFailed => 'تعذّر تحديث الجلسة اليدوية.';

  @override
  String get errorAlertsLimitFinite => 'يجب أن يكون الحد اليومي رقمًا منتهيًا.';

  @override
  String get errorAlertsLimitPositive => 'يجب أن يكون الحد اليومي أكبر من صفر.';

  @override
  String get errorAlertsLimitMax =>
      'يتجاوز الحد اليومي القيمة القصوى المدعومة.';

  @override
  String get errorAlertsLimitAtLeastOneByte =>
      'يجب أن يكون الحد اليومي بايت واحدًا على الأقل.';

  @override
  String get errorAlertsThresholdRange =>
      'يجب أن تكون عتبة التنبيه بين 1% و100%.';

  @override
  String errorAlertsThresholdDuplicate(String percent) {
    return 'عتبة تنبيه مكررة: $percent%.';
  }

  @override
  String get errorAlertsEnableWithoutLimit =>
      'لا يمكن تفعيل تنبيهات الاستخدام اليومي دون حد يومي موجب.';

  @override
  String get errorReassignSelectAtLeastOne => 'حدد جلسة واحدة على الأقل.';

  @override
  String get errorReassignNetworkMissing => 'الشبكة المحددة لم تعد موجودة.';

  @override
  String get errorReassignSessionsMissing =>
      'بعض الجلسات المحددة لم تعد موجودة. أعد التحميل وحاول مرة أخرى.';

  @override
  String get errorReassignOnlyUnassigned =>
      'يمكن إعادة تصنيف الجلسات غير المُصنَّفة فقط.';

  @override
  String get errorReassignOpMissing => 'هذا التغيير لم يعد موجودًا.';

  @override
  String get errorReassignAlreadyUndone => 'تم التراجع عن هذا التغيير بالفعل.';

  @override
  String get errorSessionsLoadFailed =>
      'تعذّر تحميل الجلسات. اسحب للأسفل لإعادة المحاولة.';

  @override
  String get errorMonitoringStartFailed => 'لم تبدأ خدمة المراقبة.';

  @override
  String get errorMonitoringNoActiveSession =>
      'لم تُبلّغ خدمة المراقبة عن جلسة نشطة.';

  @override
  String get errorMonitoringStopFailed => 'لم تتوقف خدمة المراقبة.';

  @override
  String get errorMonitoringUnexpected =>
      'حدث خطأ أثناء تحديث المراقبة. حاول مرة أخرى.';

  @override
  String get errorMonitoringPlatform =>
      'أبلغت خدمة المراقبة عن خطأ. حاول مرة أخرى.';

  @override
  String get reassignFailed => 'تعذّرت إعادة تصنيف الجلسات. حاول مرة أخرى.';

  @override
  String get unitMb => 'MB';

  @override
  String get unitGb => 'GB';

  @override
  String get dateOnly => 'التاريخ فقط';

  @override
  String get commonBack => 'رجوع';

  @override
  String get themeAppearance => 'مظهر الواجهة';

  @override
  String get themeSystemDefault => 'افتراضي النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String historyTodayHeader(String date) {
    return 'اليوم — $date';
  }

  @override
  String historyYesterdayHeader(String date) {
    return 'أمس — $date';
  }

  @override
  String get overviewRecordedNote =>
      'الاستخدام المسجّل (يتضمن الإدخالات اليدوية) • يستبعد الجلسة المباشرة';

  @override
  String get periodShortToday => '1ي';

  @override
  String get periodShortYesterday => 'أمس';

  @override
  String get periodShortThisMonth => 'شهر';

  @override
  String get periodMoreOptions => 'فترات أخرى';

  @override
  String get analysisPeriodDaily => 'يومي';

  @override
  String get analysisPeriodWeekly => 'أسبوعي';

  @override
  String get analysisPeriodMonthly => 'شهري';

  @override
  String get analysisCustomDateRange => 'نطاق تاريخ مخصص';

  @override
  String analysisTotalUsageForPeriod(String period) {
    return 'إجمالي الاستخدام • $period';
  }

  @override
  String get analysisCompletedLabel => 'مكتملة';

  @override
  String analysisCompletedSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسة',
      many: '$count جلسة',
      few: '$count جلسات',
      two: 'جلستان',
      one: 'جلسة واحدة',
      zero: 'لا جلسات',
    );
    return '$_temp0';
  }

  @override
  String analysisMeasuredBadge(String value) {
    return 'مقيس: $value';
  }

  @override
  String analysisRecoveredBadge(String value) {
    return 'مستعاد: $value';
  }

  @override
  String analysisManualBadge(String value) {
    return 'يدوي: $value';
  }

  @override
  String get analysisDailyUsage => 'الاستخدام اليومي';

  @override
  String get analysisLegendDown => 'تنزيل';

  @override
  String get analysisLegendUp => 'رفع';

  @override
  String get analysisLocalMidnightFootnote =>
      'يتضمن الجلسات المكتملة فقط. تُدوَّر الجلسات تلقائيًا عند منتصف الليل المحلي للحفاظ على دقة الإجماليات اليومية.';

  @override
  String get analysisNoDailyBreakdown => 'لا يوجد تفصيل يومي متاح لهذه الفترة';

  @override
  String get unitB => 'B';

  @override
  String get unitKb => 'KB';

  @override
  String get chartUnitG => 'غ';

  @override
  String get chartUnitM => 'م';

  @override
  String get chartUnitK => 'ك';

  @override
  String get chartUnitB => 'ب';

  @override
  String get currentReadyToMonitor => 'جاهز للمراقبة';

  @override
  String get currentOffline => 'غير متصل';

  @override
  String get currentBackgroundActive => 'نشط في الخلفية';

  @override
  String get currentWaitingForWifi => 'بانتظار Wi-Fi';

  @override
  String get currentActionRequired => 'يلزم اتخاذ إجراء';

  @override
  String get sessionNetworkLabelTitle => 'تسمية شبكة الجلسة';

  @override
  String get currentMeasureFootnote =>
      'تُقاس حركة المرور لواجهة Wi-Fi بالكامل — الشبكات المحفوظة تنظّم الجلسات فقط.';

  @override
  String alertFooterRemaining(String percent, String remaining) {
    return '$percent% من الحد اليومي • $remaining متبقي';
  }

  @override
  String alertFooterLimitReached(String percent) {
    return '$percent% من الحد اليومي • تم بلوغ الحد';
  }

  @override
  String get configure => 'تهيئة';

  @override
  String get alertsThresholdSubtitleNone => 'اختر عتبة واحدة على الأقل أدناه';

  @override
  String alertsThresholdSubtitleSingle(String threshold) {
    return 'إشعار محلي عند $threshold';
  }

  @override
  String alertsThresholdSubtitleDouble(String first, String second) {
    return 'إشعارات محلية عند $first و$second';
  }

  @override
  String alertsThresholdSubtitleMany(String head, String last) {
    return 'إشعارات محلية عند $head، و$last';
  }

  @override
  String get alertsTodaysCountedUsage => 'استخدام اليوم المحتسب';

  @override
  String get alertsRemaining => 'المتبقي';

  @override
  String get alertsThresholdOff => 'معطّل';

  @override
  String get alertsThresholdHit => 'تم';

  @override
  String get alertsThresholdNext => 'التالي';

  @override
  String get alertsThresholdLimitHit => 'تم بلوغ الحد';

  @override
  String get alertsThresholdSelected => 'محدد';

  @override
  String alertsThresholdWithAmount(String amount, String status) {
    return '$amount • $status';
  }

  @override
  String alertsThresholdSemantics(String threshold) {
    return 'عتبة تنبيه $threshold%';
  }

  @override
  String get alertsGlobalDailyLimit => 'الحد اليومي الشامل (جيجابايت)';

  @override
  String get alertsLimitHintExample => 'مثال: 5.0';

  @override
  String get alertPermissionAllowed => 'مسموح';

  @override
  String get alertPermissionNotSet => 'غير محدد';

  @override
  String get alertPermissionDenied => 'مرفوض';

  @override
  String get alertPermissionBlocked => 'محظور';

  @override
  String get alertPermissionTurnedOff => 'متوقف';

  @override
  String get alertPermissionChannelMuted => 'القناة مكتومة';

  @override
  String get alertsNotTurnedOnTitle => 'الإشعارات لم تُفعَّل بعد';

  @override
  String get alertsNotTurnedOnBody =>
      'اسمح بالإشعارات ليتمكن NetScope من تنبيهك عند تجاوز الاستخدام اليومي للعتبات.';

  @override
  String get alertsBlockedInSettingsTitle => 'الإشعارات محظورة في الإعدادات';

  @override
  String get alertsPermissionBlockedBody =>
      'إذن الإشعارات محظور في إعدادات Android. افتح الإعدادات للسماح بالتنبيهات.';

  @override
  String get alertsNotificationPermission => 'إذن الإشعارات';

  @override
  String alertsRulesSentence(
    String measuredTerm,
    String recoveredTerm,
    String manualTerm,
  ) {
    return 'يتضمن تقدم الحد اليومي حركة مرور Wi-Fi $measuredTerm و$recoveredTerm لليوم. تُستبعد $manualTerm.';
  }

  @override
  String get alertsRulesMeasuredTerm => 'المقيس';

  @override
  String get alertsRulesRecoveredTerm => 'المستعاد';

  @override
  String get alertsRulesManualTerm => 'السجلات اليدوية';

  @override
  String alertsPresetSemantics(String gb) {
    return 'قيمة مسبقة $gb جيجابايت';
  }

  @override
  String get manualEntrySubtitleExtended =>
      'سجّل استخدامًا تاريخيًا من قبل بدء المراقبة. تُستبعد الإدخالات اليدوية من تنبيهات الحد اليومي.';

  @override
  String get manualEntryStartPlaceholder => 'البداية (مثال: 08:30 ص)';

  @override
  String get manualEntryEndPlaceholder => 'النهاية (مثال: 10:15 ص)';

  @override
  String get manualEntryTimesHelperExtended =>
      'أدخل الوقتين معًا أو اتركهما فارغين (يُسجَّل بمدة غير معروفة).';

  @override
  String get sessionDetailsTitle => 'تفاصيل الجلسة';

  @override
  String get recordTypeManualEntry => 'إدخال يدوي';

  @override
  String get recordTypeRecoveredSession => 'جلسة مستعادة';

  @override
  String get recordTypeMeasuredSession => 'جلسة مقيسة';

  @override
  String get sessionTimeRangeLabel => 'النطاق الزمني';

  @override
  String get sessionNetworkClassificationLabel => 'تصنيف الشبكة';

  @override
  String get sessionRecordTypeLabel => 'نوع السجل';

  @override
  String get sessionNotesLabel => 'ملاحظات';

  @override
  String get sessionPolicyFootnote =>
      'يمكن تعديل السجلات اليدوية أو حذفها. الجلسات المقيسة والمستعادة للقراءة فقط ومستثناة من الحذف اليدوي.';

  @override
  String get filterNetworkField => 'الشبكة';

  @override
  String get filterPeriodField => 'الفترة';

  @override
  String get dateCustomRangeEllipsis => 'نطاق مخصص...';

  @override
  String get downLabelPrefix => 'تنزيل: ';

  @override
  String get upLabelPrefix => 'رفع: ';

  @override
  String get periodShort7Days => '٧ي';

  @override
  String get periodShort30Days => '٣٠ي';
}
