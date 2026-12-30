/// Centralized Somali strings catalog for Xakame.
///
/// Organizes existing user-facing strings into a single architectural source
/// of truth so future localizations and text adjustments can be made cleanly
/// without touching UI components.
class AppStrings {
  AppStrings._();

  // ── General & Navigation ──
  static const appName = 'Xakame';
  static const appTagline = 'Ilaalinta waqtigaaga iyo foojignaantaada.';
  static const back = 'Dib';
  static const next = 'Horay';
  static const save = 'Keydi';
  static const done = 'Dhameystir';
  static const understood = 'Waan Fahmay 👍';
  static const yes = 'Haa';
  static const no = 'Maya';
  static const cancel = 'Jooji';

  // ── Onboarding ──
  static const welcomeTitle = 'Kusoo dhawoow Xakame';
  static const welcomeSubtitle = 'Ka xoree naftaada qabatinka baraha bulshada';
  static const enterName = 'Magacaaga qor';
  static const dailyHoursQuestion =
      'Immisa saacadood ayaad maalintii telefoonka ku qaadataa?';
  static const projectionYears = '10 sano gudahood:';
  static const chooseGoal = 'Maxaad doonaysaa inaad diiradda saarto?';
  static const goalStudy = 'Waxbarasho';
  static const goalBusiness = 'Ganacsi / Shaqo';
  static const goalQuran = 'Qur\'aan & Diin';
  static const goalFitness = 'Caafimaad & Jimicsi';

  // ── App Selection & Limits ──
  static const blockedAppsTitle = 'Apps-ka Xanniban';
  static const selectDistractingApps =
      'Dooro barnaamijyada aad jeceshahay in lagaa xannibo xilliga foojignaanta.';
  static const searchAppHint = 'Raadi application...';
  static const appNotFound = 'App lama helin';
  static const selectedCount = 'la doortay';
  static const selectAtLeastOneApp = 'Fadlan dooro ugu yaraan hal barnaamij!';
  static const limitPrefix = 'Xadka:';
  static const limitMinutes = 'daq';
  static const limitExplanation = 'Dooro waqtiga loo oggol yahay maalintii:';
  static const permissionRequired =
      'Fadlan bixi oggolaanshaha si uu Xakame u shaqeeyo.';

  // ── Dashboard & Screen Time ──
  static const todayTotal = 'Wadarta Maanta (Laga bilaabo 12:00 AM)';
  static const weeklyTotal = 'Wadarta 7-da Maalmood';
  static const dailyAverage = 'Celceliska Maalintii';
  static const activeApps = 'Barnaamijyada la furay:';
  static const liveTime = 'Waqti toos ah (Live)';
  static const topAppsToday = 'App-yada Maanta Ugu Isticmaalka Badan';
  static const noAppsUsedToday = 'Weli maanta wax app ah ma aadan furin 👏';
  static const timeSavedToday = 'Waqtiga La Badbaadiyay Maanta';
  static const dailyGoalMax = 'Hadafkaaga: ugu badnaan';
  static const limitExceeded = 'Xadkii wuu dhaafay 🔒';
  static const limitFinished = 'Xadkaagii Maanta Wuu Dhammaaday 🔒';
  static const allowed = 'Loo Oggolyahay ✅';

  // ── Intercept & Pledge Barrier ──
  static const pledgeSentence =
      'Waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.';
  static const timeIsUp = 'Waqtigii Waa Dhammaaday!';
  static const pledgeInstruction =
      'Si aad u hesho 10 daqiiqo oo degdeg ah, qor weedhan hoose:';
  static const quickAccessPassesExhausted =
      'Dhammaan labadii fursadood ee degdegga ahaa ee maanta waad isticmaashay. Barnaamijkan waa xanniban yahay ilaa berrito.';
  static const passesRemaining = 'Fursadaha maanta haray:';
  static const passesExhaustedBadge = '0/2 Haray (Dhammaaday)';
  static const unlockButton = 'Fur (10 Daqiiqo)';

  // ── Friction Breath ──
  static const frictionTitle = 'Neef Qaado...';
  static const frictionSubtitle =
      'Ma hubtaa inaad doonaysid inaad sii wadato isticmaalka barnaamijkan?';
  static const continueButton = 'Sii wad';
  static const exitButton = 'Ka bax';

  // ── Settings ──
  static const settingsTitle = 'Dejinta';
  static const blockedAppsSection = '🚫 App-yada Xanniban';
  static const dailyBudgetSection = '⏱️ Xadka Guud ee Isticmaalka';
  static const frictionSection = '🌬️ Neefsashada Foojignaanta (Friction)';
  static const dangerZone = '⚠️ Qeybta Khatarta';
  static const resetAll = 'Dib U Deji App-ka Oo Dhan';
  static const resetConfirmTitle = 'Dib U Dejinta';
  static const resetConfirmBody =
      'Ma hubtaa? Xog walba waa la tirtiri doonaa oo waxaad dib ugu laabanaysaa bilowga.';
  static const versionText = 'Xakame v1.0.1';
  static const madeWithLove = 'Lagu sameeyay ❤️ Soomaaliya';

  // ── Debug Screen ──
  static const debugTitle = 'Baadhitaanka Xogta (Debug)';
  static const comparisonTitle = 'Isbarbardhigga Waqtiga Maanta';
  static const xakameLive = 'Xakame Live';
  static const digitalWellbeing = 'Digital Wellbeing';
  static const systemBounds = 'Xogta Nidaamka & Xuduudaha';
  static const localDateKey = 'Taariikhda Maanta (Local Key)';
  static const midnightStart = 'Saqda Dhexe (Start)';
  static const currentTime = 'Waqtiga Hadda (End)';
}
