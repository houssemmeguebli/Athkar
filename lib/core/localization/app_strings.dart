class AppStrings {
  AppStrings._();

  // App
  static const appName = 'أذكاري';

  // Bottom nav / main sections
  static const navLibrary = 'المكتبة';
  static const navQuran = 'القرآن';
  static const navTasbih = 'التسبيح';
  static const navSettings = 'الإعدادات';
  static const navCustom = 'أذكاري';

  // Quran
  static const quranTitle = 'القرآن الكريم';
  static const quranSubtitle = 'تلاوة، تفسير، استماع، وبحث في كتاب الله';
  static const quranContinueReading = 'متابعة القراءة';
  static const quranOpenMushaf = 'المصحف';
  static const quranAudioShort = 'الاستماع';
  static const quranFontsShort = 'الخطوط';
  static const quranAudioTitle = 'الاستماع للسور';
  static const quranSearchTooltip = 'البحث في الآيات';
  static const quranSearchSurahHint = 'ابحث باسم السورة أو رقمها...';
  static const quranBookmarksTitle = 'العلامات المرجعية';

  // Tasbih
  static const tasbihTitle = 'المسبحة الإلكترونية';
  static const tasbihTodayTotal = 'مجموع تسبيحات اليوم';
  static const tasbihWidgetsTitle = 'التسبيح';
  static const tasbihReset = 'تصفير';
  static const tasbihAddShort = 'إضافة';
  static const tasbihAddTitle = 'إضافة تسبيح جديد';
  static const tasbihPhraseLabel = 'نص التسبيح';
  static const tasbihTargetLabel = 'العدد المستهدف (0 = مفتوح)';

  // Categories
  static const categoryMorning = 'أذكار الصباح';
  static const categoryEvening = 'أذكار المساء';
  static const categorySleepWake = 'النوم والاستيقاظ';
  static const categoryPrayer = 'الصلاة والوضوء';
  static const categoryTasbih = 'الاستغفار والتسبيح';
  static const categoryProtection = 'تفريج الهم والحماية';
  static const categoryHomeDaily = 'البيت والطعام واللباس';
  static const categoryTravelNature = 'السفر والطبيعة';
  static const categoryHajj = 'الحج والعمرة';
  static const categoryGeneral = 'أدعية ومناسبات';
  static const categoryCustom = 'أذكار مخصصة';

  // Library screen
  static const libraryTitle = 'مكتبة الأذكار';
  static const librarySubtitle = 'حصنك اليومي من الأذكار والأدعية المأثورة';
  static const librarySearchHint = 'ابحث في الأذكار والأدعية...';
  static const libraryFeaturedTitle = 'أذكار اليوم والليلة';
  static const librarySectionsTitle = 'أقسام المكتبة';
  static const librarySearchResultsTitle = 'نتائج البحث';
  static const libraryNoSearchResults = 'لم يتم العثور على أذكار مطابقة';
  static const libraryEmpty = 'لا توجد أذكار بعد';

  // Dhikr detail
  static const repeatLabel = 'مرة';
  static const sourceLabel = 'المصدر';
  static const transliterationLabel = 'النطق';
  static const translationLabel = 'المعنى';

  // Custom dhikr
  static const customTitle = 'أذكاري المخصصة';
  static const customAddButton = 'إضافة ذكر جديد';
  static const customEditTitle = 'تعديل الذكر';
  static const customDeleteConfirm = 'هل تريد حذف هذا الذكر؟';
  static const customDeleteButton = 'حذف';
  static const customSaveButton = 'حفظ';
  static const customCancelButton = 'إلغاء';
  static const customEmpty = 'لم تضف أي أذكار مخصصة بعد';
  static const customFieldArabic = 'النص العربي';
  static const customFieldTranslation = 'الترجمة';
  static const customFieldTransliteration = 'النطق بالحروف اللاتينية';
  static const customFieldRepeat = 'عدد مرات التكرار';
  static const customFieldCategory = 'التصنيف';
  static const customValidationArabicRequired = 'النص العربي مطلوب';
  static const customValidationRepeatRange = 'يجب أن يكون التكرار بين 1 و 100';

  // Fullscreen display
  static const fullscreenDismiss = 'اضغط للإغلاق';
  static const fullscreenCounter = 'مرة';

  // Settings
  static const settingsTitle = 'الإعدادات';
  static const settingsTheme = 'مظهر الشاشة الكاملة';
  static const settingsThemeClassic = 'مضيء';
  static const settingsThemeModern = 'داكن';
  static const settingsFrequency = 'تكرار التذكير';
  static const settingsFrequencyUnit = 'دقيقة';
  static const settingsQuietHours = 'ساعات الهدوء';
  static const settingsQuietHoursFrom = 'من';
  static const settingsQuietHoursTo = 'إلى';
  static const settingsCategories = 'التصنيفات المفعّلة';
  static const settingsNotificationsEnabled = 'تفعيل التذكيرات';
  static const settingsOverlayTitle = 'الظهور على الشاشة (فوق التطبيقات)';
  static const settingsOverlayGranted =
      'مفعّل — سيظهر الذكر كرسالة عائمة على الشاشة';
  static const settingsOverlayMissing =
      'غير مفعّل — فعّل الإذن ليظهر الذكر كرسالة على الشاشة بدلاً من الإشعار فقط';
  static const settingsOverlayGrantBtn = 'تفعيل الإذن';
  static const settingsOverlayTestBtn = 'تجربة ظهور الذكر على الشاشة';
  static const settingsExactAlarmTitle = 'المنبهات الدقيقة (عند إغلاق التطبيق)';
  static const settingsExactAlarmDesc =
      'مطلوب لإظهار الذكر في الوقت المحدد حتى عند إغلاق التطبيق';
  static const settingsBatteryTitle = 'العمل في الخلفية بدون قيود البطارية';
  static const settingsBatteryDesc =
      'يمنع النظام من إيقاف التذكيرات عند إغلاق التطبيق';
  static const settingsManageCustom = 'إدارة الأذكار المخصصة';
  static const settingsSaved = 'تم حفظ الإعدادات';

  // Audio playback
  static const audioListen = 'استماع';
  static const audioStop = 'إيقاف';
  static const audioLoading = 'جاري التحميل...';
  static const audioNoInternet =
      'يجب توفر اتصال بالإنترنت للاستماع للذكر';
  static const audioError =
      'تعذر تشغيل الصوت، يرجى التحقق من اتصال الإنترنت';

  // Errors / generic
  static const errorGeneric = 'حدث خطأ، يرجى المحاولة مجدداً';
  static const errorNotificationPermission = 'يرجى السماح بالإشعارات لتفعيل التذكيرات';
  static const yes = 'نعم';
  static const no = 'لا';
}
