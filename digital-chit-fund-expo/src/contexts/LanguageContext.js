import React, { createContext, useState, useContext } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';

export const LANGUAGES = [
  { code: 'en', name: 'English',    native: 'English',    flag: '🇬🇧' },
  { code: 'hi', name: 'Hindi',      native: 'हिंदी',       flag: '🇮🇳' },
  { code: 'ta', name: 'Tamil',      native: 'தமிழ்',       flag: '🇮🇳' },
  { code: 'te', name: 'Telugu',     native: 'తెలుగు',      flag: '🇮🇳' },
  { code: 'kn', name: 'Kannada',    native: 'ಕನ್ನಡ',       flag: '🇮🇳' },
  { code: 'ml', name: 'Malayalam',  native: 'മലയാളം',      flag: '🇮🇳' },
  { code: 'mr', name: 'Marathi',    native: 'मराठी',       flag: '🇮🇳' },
  { code: 'bn', name: 'Bengali',    native: 'বাংলা',       flag: '🇧🇩' },
  { code: 'gu', name: 'Gujarati',   native: 'ગુજરાતી',     flag: '🇮🇳' },
  { code: 'pa', name: 'Punjabi',    native: 'ਪੰਜਾਬੀ',      flag: '🇮🇳' },
  { code: 'ur', name: 'Urdu',       native: 'اردو',        flag: '🇵🇰', rtl: true },
  { code: 'ar', name: 'Arabic',     native: 'العربية',     flag: '🇸🇦', rtl: true },
  { code: 'es', name: 'Spanish',    native: 'Español',     flag: '🇪🇸' },
  { code: 'fr', name: 'French',     native: 'Français',    flag: '🇫🇷' },
  { code: 'de', name: 'German',     native: 'Deutsch',     flag: '🇩🇪' },
  { code: 'zh', name: 'Chinese',    native: '中文',         flag: '🇨🇳' },
  { code: 'ja', name: 'Japanese',   native: '日本語',       flag: '🇯🇵' },
];

// Key translations for the app UI
const TRANSLATIONS = {
  en: {
    signIn: 'Sign In', email: 'Email', password: 'Password',
    forgotPassword: 'Forgot Password?', resetPassword: 'Reset Password',
    resetSent: 'Check your email for the reset link!',
    dashboard: 'Dashboard', myChits: 'My Chits', payments: 'Payments',
    members: 'Members', kyc: 'KYC Upload', profile: 'Profile',
    createGroup: 'Create Group', signOut: 'Sign Out',
    activeGroups: 'Active Groups', totalInvested: 'Total Invested',
    totalMembers: 'Total Members', yourGroups: 'Your Chit Groups',
    viewDetails: 'View Details', payNow: 'Pay Now',
    monthly: 'Monthly', totalPool: 'Total Pool', nextBid: 'Next Bid',
    search: 'Search members...', noGroups: 'No groups yet',
    welcome: 'Welcome back',
    language: 'Language',
  },
  hi: {
    signIn: 'साइन इन करें', email: 'ईमेल', password: 'पासवर्ड',
    forgotPassword: 'पासवर्ड भूल गए?', resetPassword: 'पासवर्ड रीसेट करें',
    resetSent: 'रीसेट लिंक के लिए अपना ईमेल जांचें!',
    dashboard: 'डैशबोर्ड', myChits: 'मेरी चिट्स', payments: 'भुगतान',
    members: 'सदस्य', kyc: 'KYC अपलोड', profile: 'प्रोफ़ाइल',
    createGroup: 'समूह बनाएं', signOut: 'साइन आउट',
    activeGroups: 'सक्रिय समूह', totalInvested: 'कुल निवेश',
    totalMembers: 'कुल सदस्य', yourGroups: 'आपके चिट समूह',
    viewDetails: 'विवरण देखें', payNow: 'अभी भुगतान करें',
    monthly: 'मासिक', totalPool: 'कुल पूल', nextBid: 'अगली बोली',
    search: 'सदस्य खोजें...', noGroups: 'अभी तक कोई समूह नहीं',
    welcome: 'वापस स्वागत है',
    language: 'भाषा',
  },
  ta: {
    signIn: 'உள்நுழை', email: 'மின்னஞ்சல்', password: 'கடவுச்சொல்',
    forgotPassword: 'கடவுச்சொல் மறந்துவிட்டீர்களா?', resetPassword: 'கடவுச்சொல் மீட்டமை',
    resetSent: 'மீட்டமை இணைப்புக்கு உங்கள் மின்னஞ்சலை சரிபார்க்கவும்!',
    dashboard: 'டாஷ்போர்டு', myChits: 'என் சீட்டுகள்', payments: 'கட்டணங்கள்',
    members: 'உறுப்பினர்கள்', kyc: 'KYC பதிவேற்றம்', profile: 'சுயவிவரம்',
    createGroup: 'குழு உருவாக்கு', signOut: 'வெளியேறு',
    activeGroups: 'செயலில் உள்ள குழுக்கள்', totalInvested: 'மொத்த முதலீடு',
    totalMembers: 'மொத்த உறுப்பினர்கள்', yourGroups: 'உங்கள் சீட்டு குழுக்கள்',
    viewDetails: 'விவரங்கள் பார்', payNow: 'இப்போது செலுத்து',
    monthly: 'மாதாந்திர', totalPool: 'மொத்த தொகுப்பு', nextBid: 'அடுத்த ஏலம்',
    search: 'உறுப்பினர்களை தேடு...', noGroups: 'இன்னும் குழுக்கள் இல்லை',
    welcome: 'மீண்டும் வருக',
    language: 'மொழி',
  },
  te: {
    signIn: 'సైన్ ఇన్', email: 'ఇమెయిల్', password: 'పాస్‌వర్డ్',
    forgotPassword: 'పాస్‌వర్డ్ మర్చిపోయారా?', resetPassword: 'పాస్‌వర్డ్ రీసెట్',
    resetSent: 'రీసెట్ లింక్ కోసం మీ ఇమెయిల్ తనిఖీ చేయండి!',
    dashboard: 'డాష్‌బోర్డ్', myChits: 'నా చిట్లు', payments: 'చెల్లింపులు',
    members: 'సభ్యులు', kyc: 'KYC అప్‌లోడ్', profile: 'ప్రొఫైల్',
    createGroup: 'గ్రూప్ సృష్టించు', signOut: 'సైన్ అవుట్',
    activeGroups: 'చురుకైన గ్రూప్‌లు', totalInvested: 'మొత్తం పెట్టుబడి',
    totalMembers: 'మొత్తం సభ్యులు', yourGroups: 'మీ చిట్ గ్రూప్‌లు',
    viewDetails: 'వివరాలు చూడండి', payNow: 'ఇప్పుడే చెల్లించండి',
    monthly: 'నెలవారీ', totalPool: 'మొత్తం పూల్', nextBid: 'తదుపరి బిడ్',
    search: 'సభ్యులను వెతకండి...', noGroups: 'ఇంకా గ్రూప్‌లు లేవు',
    welcome: 'తిరిగి స్వాగతం',
    language: 'భాష',
  },
  kn: {
    signIn: 'ಸೈನ್ ಇನ್', email: 'ಇಮೇಲ್', password: 'ಪಾಸ್‌ವರ್ಡ್',
    forgotPassword: 'ಪಾಸ್‌ವರ್ಡ್ ಮರೆತಿದ್ದೀರಾ?', resetPassword: 'ಪಾಸ್‌ವರ್ಡ್ ಮರುಹೊಂದಿಸಿ',
    resetSent: 'ಮರುಹೊಂದಿಸಿ ಲಿಂಕ್‌ಗಾಗಿ ನಿಮ್ಮ ಇಮೇಲ್ ಪರಿಶೀಲಿಸಿ!',
    dashboard: 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್', myChits: 'ನನ್ನ ಚಿಟ್‌ಗಳು', payments: 'ಪಾವತಿಗಳು',
    members: 'ಸದಸ್ಯರು', kyc: 'KYC ಅಪ್‌ಲೋಡ್', profile: 'ಪ್ರೊಫೈಲ್',
    createGroup: 'ಗ್ರೂಪ್ ರಚಿಸಿ', signOut: 'ಸೈನ್ ಔಟ್',
    activeGroups: 'ಸಕ್ರಿಯ ಗ್ರೂಪ್‌ಗಳು', totalInvested: 'ಒಟ್ಟು ಹೂಡಿಕೆ',
    totalMembers: 'ಒಟ್ಟು ಸದಸ್ಯರು', yourGroups: 'ನಿಮ್ಮ ಚಿಟ್ ಗ್ರೂಪ್‌ಗಳು',
    viewDetails: 'ವಿವರಗಳನ್ನು ವೀಕ್ಷಿಸಿ', payNow: 'ಈಗ ಪಾವತಿಸಿ',
    monthly: 'ಮಾಸಿಕ', totalPool: 'ಒಟ್ಟು ಪೂಲ್', nextBid: 'ಮುಂದಿನ ಬಿಡ್',
    search: 'ಸದಸ್ಯರನ್ನು ಹುಡುಕಿ...', noGroups: 'ಇನ್ನೂ ಗ್ರೂಪ್‌ಗಳಿಲ್ಲ',
    welcome: 'ಮತ್ತೆ ಸ್ವಾಗತ',
    language: 'ಭಾಷೆ',
  },
  ml: {
    signIn: 'സൈൻ ഇൻ', email: 'ഇമെയിൽ', password: 'പാസ്‌വേഡ്',
    forgotPassword: 'പാസ്‌വേഡ് മറന്നോ?', resetPassword: 'പാസ്‌വേഡ് റീസെറ്റ്',
    resetSent: 'റീസെറ്റ് ലിങ്കിനായി നിങ്ങളുടെ ഇമെയിൽ പരിശോധിക്കുക!',
    dashboard: 'ഡാഷ്‌ബോർഡ്', myChits: 'എന്റെ ചിട്ടകൾ', payments: 'പേമെന്റ്',
    members: 'അംഗങ്ങൾ', kyc: 'KYC അപ്‌ലോഡ്', profile: 'പ്രൊഫൈൽ',
    createGroup: 'ഗ്രൂപ്പ് ഉണ്ടാക്കുക', signOut: 'സൈൻ ഔട്ട്',
    activeGroups: 'സജീവ ഗ്രൂപ്പുകൾ', totalInvested: 'മൊത്തം നിക്ഷേപം',
    totalMembers: 'മൊത്തം അംഗങ്ങൾ', yourGroups: 'നിങ്ങളുടെ ചിട്ട ഗ്രൂപ്പുകൾ',
    viewDetails: 'വിശദാംശങ്ങൾ കാണുക', payNow: 'ഇപ്പോൾ പേ ചെയ്യുക',
    monthly: 'പ്രതിമാസ', totalPool: 'മൊത്തം പൂൾ', nextBid: 'അടുത്ത ബിഡ്',
    search: 'അംഗങ്ങളെ തിരയൂ...', noGroups: 'ഇതുവരെ ഗ്രൂപ്പുകൾ ഇല്ല',
    welcome: 'തിരിച്ചു സ്വാഗതം',
    language: 'ഭാഷ',
  },
  ur: {
    signIn: 'سائن ان', email: 'ای میل', password: 'پاس ورڈ',
    forgotPassword: 'پاس ورڈ بھول گئے؟', resetPassword: 'پاس ورڈ ری سیٹ',
    resetSent: 'ری سیٹ لنک کے لیے اپنی ای میل چیک کریں!',
    dashboard: 'ڈیش بورڈ', myChits: 'میری چٹیں', payments: 'ادائیگیاں',
    members: 'اراکین', kyc: 'KYC اپ لوڈ', profile: 'پروفائل',
    createGroup: 'گروپ بنائیں', signOut: 'سائن آؤٹ',
    activeGroups: 'فعال گروپس', totalInvested: 'کل سرمایہ کاری',
    totalMembers: 'کل اراکین', yourGroups: 'آپ کے چٹ گروپس',
    viewDetails: 'تفصیلات دیکھیں', payNow: 'ابھی ادا کریں',
    monthly: 'ماہانہ', totalPool: 'کل پول', nextBid: 'اگلی بولی',
    search: 'اراکین تلاش کریں...', noGroups: 'ابھی تک کوئی گروپ نہیں',
    welcome: 'واپس خوش آمدید',
    language: 'زبان',
  },
};

// Fallback for languages without full translation
const fallback = TRANSLATIONS.en;
const t_fn = (lang, key) => (TRANSLATIONS[lang]?.[key] ?? fallback[key] ?? key);

const LanguageContext = createContext({
  lang: 'en',
  setLang: () => {},
  t: (key) => key,
  currentLanguage: LANGUAGES[0],
  isRTL: false,
});

export function LanguageProvider({ children }) {
  const [lang, setLangState] = useState('en');

  const setLang = async (code) => {
    setLangState(code);
    try { await AsyncStorage.setItem('chitfund_lang', code); } catch {}
  };

  // Load saved language on mount
  React.useEffect(() => {
    AsyncStorage.getItem('chitfund_lang').then(saved => { if (saved) setLangState(saved); });
  }, []);

  const currentLanguage = LANGUAGES.find(l => l.code === lang) ?? LANGUAGES[0];
  const isRTL = currentLanguage.rtl ?? false;
  const t = (key) => t_fn(lang, key);

  return (
    <LanguageContext.Provider value={{ lang, setLang, t, currentLanguage, isRTL }}>
      {children}
    </LanguageContext.Provider>
  );
}

export function useLanguage() { return useContext(LanguageContext); }
