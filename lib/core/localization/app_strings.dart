import 'app_language.dart';

class AppStrings {
  static const Map<String, Map<AppLanguage, String>> _localized = {
    // App Brand
    'appName': {
      AppLanguage.english: 'MandalMate',
      AppLanguage.gujarati: 'મંડળમાટે',
      AppLanguage.hindi: 'मंडलमाते',
    },
    'appTitle': {
      AppLanguage.english: 'MandalMate',
      AppLanguage.gujarati: 'મંડળમાટે',
      AppLanguage.hindi: 'मंडलमाते',
    },
    'signInWithApple': {
      AppLanguage.english: 'Sign in with Apple',
      AppLanguage.gujarati: 'Apple સાથે સાઇન ઇન કરો',
      AppLanguage.hindi: 'Apple के साथ साइन इन करें',
    },
    'signInWithGoogle': {
      AppLanguage.english: 'Sign in with Google',
      AppLanguage.gujarati: 'Google સાથે સાઇન ઇન કરો',
      AppLanguage.hindi: 'Google के साथ साइन इन करें',
    },
    'completeProfileTitle': {
      AppLanguage.english: 'Complete Your Profile',
      AppLanguage.gujarati: 'પ્રોફાઇલ પૂર્ણ કરો',
      AppLanguage.hindi: 'प्रोफ़ाइल पूरी करें',
    },
    'completeProfileSubtitle': {
      AppLanguage.english:
          'Please enter a valid phone number so your Mandal Admin can contact you regarding contributions, loans, and updates.',
      AppLanguage.gujarati:
          'કૃપા કરીને માન્ય ફોન નંબર દાખલ કરો જેથી મંડળ એડમિન તમારી બચત, લોન અને વિગતો માટે તમારો સંપર્ક કરી શકે.',
      AppLanguage.hindi:
          'कृपया एक मान्य फ़ोन नंबर दर्ज करें ताकि मंडल एडमिन आपकी बचत, ऋण और विवरण के लिए आपसे संपर्क कर सके।',
    },
    'emailNotVerified': {
      AppLanguage.english: 'Email Not Verified',
      AppLanguage.gujarati: 'ઇમેઇલ વેરિફાઇ થયેલ નથી',
      AppLanguage.hindi: 'ईमेल सत्यापित नहीं है',
    },
    'emailNotVerifiedMsg': {
      AppLanguage.english:
          'Please verify your email address to continue. We have sent a verification email to your address.',
      AppLanguage.gujarati:
          'આગળ વધવા માટે કૃપા કરીને તમારું ઇમેઇલ વેરિફાઇ કરો. અમે તમારા સરનામે વેરિફિકેશન ઇમેઇલ મોકલ્યો છે.',
      AppLanguage.hindi:
          'आगे बढ़ने के लिए कृपया अपना ईमेल सत्यापित करें। हमने आपके पते पर एक सत्यापन ईमेल भेजा है।',
    },
    'resendVerification': {
      AppLanguage.english: 'Resend Verification Email',
      AppLanguage.gujarati: 'ફરીથી વેરિફિકેશન ઇમેઇલ મોકલો',
      AppLanguage.hindi: 'सत्यापन ईमेल फिर से भेजें',
    },
    'verificationEmailSent': {
      AppLanguage.english: 'Verification email sent! Please check your inbox.',
      AppLanguage.gujarati: 'વેરિફિકેશન ઇમેઇલ મોકલાયો! કૃપા કરીને તમારું ઇનબોક્સ તપાસો.',
      AppLanguage.hindi: 'सत्यापन ईमेल भेजा गया! कृपया अपना इनबॉक्स जांचें।',
    },
    'validPhoneRequired': {
      AppLanguage.english: 'Please enter a valid 10-digit mobile number',
      AppLanguage.gujarati: 'કૃપા કરીને ૧૦ અંકનો માન્ય મોબાઈલ નંબર દાખલ કરો',
      AppLanguage.hindi: 'कृपया 10 अंकों का मान्य मोबाइल नंबर दर्ज करें',
    },
    'saveAndContinue': {
      AppLanguage.english: 'Save & Continue',
      AppLanguage.gujarati: 'સાચવો અને આગળ વધો',
      AppLanguage.hindi: 'सहेजें और आगे बढ़ें',
    },
    'deleteAccount': {
      AppLanguage.english: 'Delete Account',
      AppLanguage.gujarati: 'ખાતું કાઢી નાખો',
      AppLanguage.hindi: 'खाता हटाएं',
    },
    'deleteAccountTitle': {
      AppLanguage.english: 'Delete Account Permanently?',
      AppLanguage.gujarati: 'ખાતું કાયમ માટે કાઢી નાખવું છે?',
      AppLanguage.hindi: 'खाता स्थायी रूप से हटाएं?',
    },
    'deleteAccountWarning': {
      AppLanguage.english:
          'Are you sure you want to delete your account? All your personal information, records, and membership data will be permanently deleted. This action cannot be undone.',
      AppLanguage.gujarati:
          'શું તમે ખરેખર તમારું ખાતું કાઢી નાખવા માંગો છો? તમારી બધી અંગત માહિતી, હિસાબો અને સભ્યપદ વિગતો કાયમ માટે દૂર થઈ જશે. આ ક્રિયા પાછી ખેંચી શકાશે નહીં.',
      AppLanguage.hindi:
          'क्या आप वाकई अपना खाता हटाना चाहते हैं? आपकी सभी व्यक्तिगत जानकारी, रिकॉर्ड और सदस्यता डेटा स्थायी रूप से हटा दिया जाएगा। इसे पूर्ववत नहीं किया जा सकता।',
    },
    'deleteAccountSuccess': {
      AppLanguage.english: 'Your account has been deleted successfully.',
      AppLanguage.gujarati: 'તમારું ખાતું સફળતાપૂર્વક કાઢી નાખવામાં આવ્યું છે.',
      AppLanguage.hindi: 'आपका खाता सफलतापूर्वक हटा दिया गया है।',
    },
    'cancel': {
      AppLanguage.english: 'Cancel',
      AppLanguage.gujarati: 'રદ કરો',
      AppLanguage.hindi: 'रद्द करें',
    },
    'confirmDelete': {
      AppLanguage.english: 'Delete Permanently',
      AppLanguage.gujarati: 'કાયમ માટે કાઢી નાખો',
      AppLanguage.hindi: 'स्थायी रूप से हटाएं',
    },
    'appTagline': {
      AppLanguage.english: 'Group Savings & Community Credit',
      AppLanguage.gujarati: 'સૌનો સાથ, સૌની બચત (બચત મંડળ)',
      AppLanguage.hindi: 'सबका साथ, सबकी बचत (बचत मंडल)',
    },

    // Onboarding 1
    'onboarding1Title': {
      AppLanguage.english: 'Group Savings Made Simple',
      AppLanguage.gujarati: 'બચત મંડળ બન્યું સરળ',
      AppLanguage.hindi: 'बचत मंडल हुआ आसान',
    },
    'onboarding1Desc': {
      AppLanguage.english:
          'Contribute a fixed monthly amount (e.g. ₹1,000) with trusted friends without pen, paper, or confusion.',
      AppLanguage.gujarati:
          'મિત્રો સાથે દર મહિને નિયત રકમ (દા.ત. ₹૧,૦૦૦) જમા કરો, ચોપડા અને હિસાબની કોઈ ચિંતા વગર.',
      AppLanguage.hindi:
          'दोस्तों के साथ हर महीने तय राशि (उदा. ₹1,000) जमा करें, बिना किसी कागज़ या हिसाब की उलझन के।',
    },

    // Onboarding 2
    'onboarding2Title': {
      AppLanguage.english: 'Multi-Name & Share Units',
      AppLanguage.gujarati: 'નામ અને ભાગની સુવિધા',
      AppLanguage.hindi: 'नाम और शेयर की सुविधा',
    },
    'onboarding2Desc': {
      AppLanguage.english:
          'One member can take multiple names (e.g. Denis takes 5 names = ₹5,000/month). Payouts are unit-based.',
      AppLanguage.gujarati:
          'એક સભ્ય એકથી વધુ નામ લખાવી શકે છે (દા.ત. ડેનિસ ૫ નામ = ₹૫,૦૦૦/મહિને). દરેક નામ પર નફો મળે છે.',
      AppLanguage.hindi:
          'एक सदस्य कई नाम ले सकता है (जैसे डेनिस 5 नाम = ₹5,000/माह)। हर शेयर पर समान लाभ मिलता है।',
    },

    // Onboarding 3
    'onboarding3Title': {
      AppLanguage.english: 'Need-Based Loans at 1.5%',
      AppLanguage.gujarati: '૧.૫% માસિક વ્યાજે ધિરાણ',
      AppLanguage.hindi: '1.5% मासिक ब्याज पर ऋण',
    },
    'onboarding3Desc': {
      AppLanguage.english:
          'Need money? Borrow from the pool at 1.5% monthly interest. Repay flexibly; interest drops as principal reduces.',
      AppLanguage.gujarati:
          'નાણાંની જરૂર છે? પૂલમાંથી ૧.૫% વ્યાજે લોન લો. મુદ્દલ જમા કરતાં વ્યાજ માત્ર બાકી રકમ પર જ ગણાય છે.',
      AppLanguage.hindi:
          'पैसों की ज़रूरत है? 1.5% ब्याज पर लोन लें। मूलधन लौटाने पर ब्याज केवल बची राशि पर ही लगेगा।',
    },

    // Onboarding 4
    'onboarding4Title': {
      AppLanguage.english: 'Flexible Dates & Double Months',
      AppLanguage.gujarati: 'તારીખ બદલો અને ડબલ મહિનો',
      AppLanguage.hindi: 'तारीख बदलाव और डबल महीना',
    },
    'onboarding4Desc': {
      AppLanguage.english:
          'Admins can postpone collection meetings and schedule 2x double advance collections for festivals easily.',
      AppLanguage.gujarati:
          'સંચાલક સરળતાથી મિટિંગ તારીખ બદલી શકે છે અને તહેવાર વખતે ૨ મહિનાનો એડવાન્સ હપ્તો રાખી શકે છે.',
      AppLanguage.hindi:
          'व्यवस्थापक आसानी से बैठक की तारीख बदल सकते हैं और त्योहारों पर 2 गुना एडवांस जमा रख सकते हैं।',
    },

    // Onboarding 5
    'onboarding5Title': {
      AppLanguage.english: 'Fair Final Settlement',
      AppLanguage.gujarati: 'સમાપ્તિ અને સમાન વહેંચણી',
      AppLanguage.hindi: 'पारदर्शी अंतिम निपटान',
    },
    'onboarding5Desc': {
      AppLanguage.english:
          'At the end of 3 or 5 years, total pool capital and accumulated interest are distributed strictly per unit share.',
      AppLanguage.gujarati:
          '૩ કે ૫ વર્ષ પછી, જમા થયેલી રકમ અને ઉપજેલું કુલ વ્યાજ દરેક સભ્યના ભાગ (નામ) મુજબ સમાન વહેંચાય છે.',
      AppLanguage.hindi:
          '3 या 5 साल पूरे होने पर कुल जमा और कमाया हुआ ब्याज सभी सदस्यों में उनके शेयर अनुसार बंटता है।',
    },

    // Common Buttons
    'next': {
      AppLanguage.english: 'Next',
      AppLanguage.gujarati: 'આગળ વધો',
      AppLanguage.hindi: 'आगे बढ़ें',
    },
    'skip': {
      AppLanguage.english: 'Skip',
      AppLanguage.gujarati: 'છોડી દો',
      AppLanguage.hindi: 'छोड़ें',
    },
    'getStarted': {
      AppLanguage.english: 'Get Started',
      AppLanguage.gujarati: 'શરૂ કરો',
      AppLanguage.hindi: 'शुरू करें',
    },

    // Auth & Phone
    'enterMobile': {
      AppLanguage.english: 'Enter Mobile Number',
      AppLanguage.gujarati: 'મોબાઇલ નંબર દાખલ કરો',
      AppLanguage.hindi: 'मोबाइल नंबर दर्ज करें',
    },
    'sendOtp': {
      AppLanguage.english: 'Get OTP',
      AppLanguage.gujarati: 'ઓટીપી મેળવો',
      AppLanguage.hindi: 'ओटीपी प्राप्त करें',
    },
    'verifyOtp': {
      AppLanguage.english: 'Verify & Continue',
      AppLanguage.gujarati: 'ચકાસો અને આગળ વધો',
      AppLanguage.hindi: 'सत्यापित करें और आगे बढ़ें',
    },
    'simSuggested': {
      AppLanguage.english: 'Continue with SIM number',
      AppLanguage.gujarati: 'સિમ નંબર સાથે આગળ વધો',
      AppLanguage.hindi: 'सिम नंबर के साथ जारी रखें',
    },
    'autoDetectingOtp': {
      AppLanguage.english: 'Auto-detecting SMS OTP...',
      AppLanguage.gujarati: 'ઓટીપી આપમેળે ચકાસાય છે...',
      AppLanguage.hindi: 'ओटीपी स्वतः पहचाना जा रहा है...',
    },

    // Dashboard
    'myMandals': {
      AppLanguage.english: 'My Mandals',
      AppLanguage.gujarati: 'મારા મંડળો',
      AppLanguage.hindi: 'मेरे मंडल',
    },
    'adminTab': {
      AppLanguage.english: 'Admin',
      AppLanguage.gujarati: 'એડમિન',
      AppLanguage.hindi: 'व्यवस्थापक',
    },
    'memberTab': {
      AppLanguage.english: 'Member',
      AppLanguage.gujarati: 'સભ્ય',
      AppLanguage.hindi: 'सदस्य',
    },
    'adminRole': {
      AppLanguage.english: 'Admin (સંચાલક)',
      AppLanguage.gujarati: 'સંચાલક (Admin)',
      AppLanguage.hindi: 'व्यवस्थापक (Admin)',
    },
    'memberRole': {
      AppLanguage.english: 'Member (સભ્ય)',
      AppLanguage.gujarati: 'સભ્ય (Member)',
      AppLanguage.hindi: 'सदस्य (Member)',
    },
    'adminMandals': {
      AppLanguage.english: 'Mandals Managed by You',
      AppLanguage.gujarati: 'તમે સંચાલિત મંડળો (Admin)',
      AppLanguage.hindi: 'आपके प्रबंधित मंडल (Admin)',
    },
    'memberMandals': {
      AppLanguage.english: 'Mandals You Have Joined',
      AppLanguage.gujarati: 'જોડાયેલા મંડળો (Member)',
      AppLanguage.hindi: 'जुड़े हुए मंडल (Member)',
    },
    'noAdminMandals': {
      AppLanguage.english: "You haven't created any mandal yet. Tap below to start one!",
      AppLanguage.gujarati: 'તમે હજુ કોઈ મંડળ બનાવ્યું નથી. નવું મંડળ બનાવવા નીચે ટેપ કરો!',
      AppLanguage.hindi: 'आपने अभी तक कोई मंडल नहीं बनाया है। नया शुरू करने के लिए नीचे टैप करें!',
    },
    'noMemberMandals': {
      AppLanguage.english: "You haven't joined any mandal yet. Tap below to join with an invite code!",
      AppLanguage.gujarati: 'તમે હજુ કોઈ મંડળમાં જોડાયા નથી. કોડ વડે જોડાવા માટે નીચે ટેપ કરો!',
      AppLanguage.hindi: 'आप अभी तक किसी मंडल में शामिल नहीं हुए हैं। कोड से जुड़ने के लिए नीचे टैप करें!',
    },
    'createMandal': {
      AppLanguage.english: 'Create Mandal',
      AppLanguage.gujarati: 'નવું મંડળ બનાવો',
      AppLanguage.hindi: 'नया मंडल बनाएं',
    },
    'joinMandal': {
      AppLanguage.english: 'Join by Code',
      AppLanguage.gujarati: 'કોડથી જોડાઓ',
      AppLanguage.hindi: 'कोड से जुड़ें',
    },
    'adminOverview': {
      AppLanguage.english: 'Admin Overview',
      AppLanguage.gujarati: 'વહીવટ (Admin)',
      AppLanguage.hindi: 'प्रशासन (Admin)',
    },
    'myPassbook': {
      AppLanguage.english: 'My Passbook',
      AppLanguage.gujarati: 'મારી પાસબુક',
      AppLanguage.hindi: 'मेरी पासबुक',
    },
    'totalDue': {
      AppLanguage.english: 'TOTAL DUE THIS MONTH',
      AppLanguage.gujarati: 'આ મહિને ભરવાની કુલ રકમ',
      AppLanguage.hindi: 'इस महीने देय कुल राशि',
    },
    'poolCapital': {
      AppLanguage.english: 'Total Capital Pool',
      AppLanguage.gujarati: 'કુલ જમા ભંડોળ',
      AppLanguage.hindi: 'कुल जमा फंड',
    },
    'activeLoans': {
      AppLanguage.english: 'Active Loans Out',
      AppLanguage.gujarati: 'બહાર ગયેલ ધિરાણ',
      AppLanguage.hindi: 'कुल दिया गया ऋण',
    },
    'cashInHand': {
      AppLanguage.english: 'Cash In Hand',
      AppLanguage.gujarati: 'હાલ સિલક (રોકડ)',
      AppLanguage.hindi: 'हाथ में नकद',
    },
    'interestEarned': {
      AppLanguage.english: 'Interest Earned',
      AppLanguage.gujarati: 'ઉપજેલું વ્યાજ',
      AppLanguage.hindi: 'कमाया गया ब्याज',
    },
    'recordPayment': {
      AppLanguage.english: 'Record Payment',
      AppLanguage.gujarati: 'જમા નોંધણી',
      AppLanguage.hindi: 'जमा प्रविष्टि',
    },
    'disburseLoan': {
      AppLanguage.english: 'Disburse Loan',
      AppLanguage.gujarati: 'ધિરાણ આપો',
      AppLanguage.hindi: 'ऋण दें',
    },
    'repayLoan': {
      AppLanguage.english: 'Repay Loan',
      AppLanguage.gujarati: 'વ્યાજ/મુદ્દલ જમા',
      AppLanguage.hindi: 'ब्याज/मूलधन जमा',
    },
    'finalSettlement': {
      AppLanguage.english: 'Final Settlement',
      AppLanguage.gujarati: 'સમાપ્તિ વહેંચણી',
      AppLanguage.hindi: 'अंतिम बंटवारा',
    },
    'settings': {
      AppLanguage.english: 'Settings',
      AppLanguage.gujarati: 'સેટિંગ્સ',
      AppLanguage.hindi: 'सेटिंग्स',
    },
    'changeLanguage': {
      AppLanguage.english: 'Language',
      AppLanguage.gujarati: 'ભાષા પસંદ કરો',
      AppLanguage.hindi: 'भाषा चुनें',
    },
    'themeMode': {
      AppLanguage.english: 'Dark Mode',
      AppLanguage.gujarati: 'ડાર્ક મોડ',
      AppLanguage.hindi: 'डार्क मोड',
    },
  };

  static String get(String key, AppLanguage language) {
    final entry = _localized[key];
    if (entry == null) return key;
    return entry[language] ?? entry[AppLanguage.english] ?? key;
  }
}

extension AppStringsExt on AppLanguage {
  String tr(String key) => AppStrings.get(key, this);
}
