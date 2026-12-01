// JewelDhan app language support: English / Gujarati / Hindi.
// Text is shadowed so every Text('...') in the app is translated automatically.
// Changing the language rebuilds the app (see RetailerApp in main.dart).
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/material.dart' as m;
import 'package:shared_preferences/shared_preferences.dart';

const _prefKey = 'jd_lang';

/// 'en', 'gu' or 'hi'
final ValueNotifier<String> appLang = ValueNotifier<String>('en');

/// Call once in main() before runApp.
Future<void> loadLang() async {
  String? saved;
  try {
    final p = await SharedPreferences.getInstance();
    saved = p.getString(_prefKey);
  } catch (_) {}
  if (saved == 'gu' || saved == 'hi' || saved == 'en') {
    appLang.value = saved!;
    return;
  }
  final code = m.WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  appLang.value = (code == 'gu' || code == 'hi') ? code : 'en';
}

Future<void> setLang(String lang) async {
  appLang.value = lang;
  try {
    final p = await SharedPreferences.getInstance();
    await p.setString(_prefKey, lang);
  } catch (_) {}
}

/// Translate an English string. Unknown text is returned unchanged.
String tr(String s) {
  final lang = appLang.value;
  if (lang == 'en') return s;
  final dict = lang == 'gu' ? _gu : _hi;
  final hit = dict[s];
  if (hit != null) return hit;
  for (final r in _rules) {
    final mt = RegExp(r[0]).firstMatch(s);
    if (mt == null) continue;
    var out = lang == 'gu' ? r[1] : r[2];
    for (var i = 1; i <= mt.groupCount; i++) {
      out = out.replaceAll('{$i}', tr(mt.group(i) ?? ''));
    }
    return out;
  }
  return s;
}

/// Drop-in replacement for Flutter's Text: translates [data] before showing it.
class Text extends m.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textScaler,
    this.semanticsLabel,
    this.strutStyle,
    this.textDirection,
    this.textWidthBasis,
  });

  final String data;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;
  final bool? softWrap;
  final m.TextScaler? textScaler;
  final String? semanticsLabel;
  final m.StrutStyle? strutStyle;
  final m.TextDirection? textDirection;
  final m.TextWidthBasis? textWidthBasis;

  @override
  m.Widget build(m.BuildContext context) {
    return m.Text(
      tr(data),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textScaler: textScaler,
      semanticsLabel: semanticsLabel,
      strutStyle: strutStyle,
      textDirection: textDirection,
      textWidthBasis: textWidthBasis,
    );
  }
}

/// Small language picker (translate icon + menu). Put it in an AppBar or a row.
class LangButton extends m.StatelessWidget {
  const LangButton({super.key});

  @override
  m.Widget build(m.BuildContext context) {
    return m.PopupMenuButton<String>(
      tooltip: 'Language',
      icon: const m.Icon(m.Icons.translate_rounded),
      onSelected: setLang,
      itemBuilder: (_) => [
        for (final e in const {
          'en': 'English',
          'gu': 'ગુજરાતી',
          'hi': 'हिन्दी',
        }.entries)
          m.PopupMenuItem<String>(
            value: e.key,
            child: m.Row(
              children: [
                m.SizedBox(
                  width: 24,
                  child: appLang.value == e.key
                      ? const m.Icon(m.Icons.check_rounded, size: 18)
                      : null,
                ),
                m.Text(e.value),
              ],
            ),
          ),
      ],
    );
  }
}

const List<List<String>> _rules = [
  [
    r'''^We emailed a 6-digit code to (.+)\. Type it here to verify your email\.$''',
    "અમે {1} પર 6 અંકનો કોડ ઇમેઇલ કર્યો. ઇમેઇલ ચકાસવા તે અહીં લખો.",
    "हमने {1} पर 6 अंकों का कोड ईमेल किया। ईमेल सत्यापित करने के लिए इसे यहां लिखें।",
  ],
  [
    r'''^You can ask for a new code in (\d+)s\.$''',
    "{1} સેકન્ડ પછી નવો કોડ માંગી શકશો.",
    "{1} सेकंड बाद नया कोड मांग सकेंगे।",
  ],
  [
    r'''^(\d+) items? added to basket\.$''',
    "{1} આઇટમ બાસ્કેટમાં ઉમેરાઈ.",
    "{1} आइटम बास्केट में जोड़े गए।",
  ],
  [
    r'''^(\d+) added to basket\. (\d+) no longer available\.$''',
    "{1} બાસ્કેટમાં ઉમેરાઈ. {2} હવે ઉપલબ્ધ નથી.",
    "{1} बास्केट में जोड़े गए। {2} अब उपलब्ध नहीं।",
  ],
  [
    r'''^(.+) accepted your request$''',
    "{1} એ તમારી રિક્વેસ્ટ સ્વીકારી",
    "{1} ने आपकी रिक्वेस्ट स्वीकार की",
  ],
  [
    r'''^(.+) rejected your request$''',
    "{1} એ તમારી રિક્વેસ્ટ નકારી",
    "{1} ने आपकी रिक्वेस्ट अस्वीकार की",
  ],
  [
    r'''^Send request to (.+)\?$''',
    "રિક્વેસ્ટ {1} ને મોકલવી છે?",
    "{1} को रिक्वेस्ट भेजें?",
  ],
  [
    r'''^Send request \((\d+) pieces?\)$''',
    "રિક્વેસ્ટ મોકલો ({1} નંગ)",
    "रिक्वेस्ट भेजें ({1} नग)",
  ],
  [r'''^(\d+) min ago$''', "{1} મિનિટ પહેલા", "{1} मिनट पहले"],
  [r'''^(\d+) hr ago$''', "{1} કલાક પહેલા", "{1} घंटे पहले"],
  [r'''^(\d+) days? ago$''', "{1} દિવસ પહેલા", "{1} दिन पहले"],
  [r'''^Only (\d+) left$''', "માત્ર {1} બાકી", "सिर्फ {1} बाकी"],
  [r'''^Following \((\d+)\)$''', "ફોલો કરેલ ({1})", "फॉलो किए ({1})"],
  [r'''^Last (\d+) days$''', "છેલ્લા {1} દિવસ", "पिछले {1} दिन"],
  [r'''^(\d+) saved items?$''', "{1} સેવ આઇટમ", "{1} सेव आइटम"],
  [r'''^(\d+) saved$''', "{1} સેવ", "{1} सेव"],
  [r'''^Seller: (.+)$''', "વેચનાર: {1}", "विक्रेता: {1}"],
  [r'''^View all (\d+)$''', "બધી {1} જુઓ", "सभी {1} देखें"],
  [r'''^\+(\d+) more$''', "+{1} વધુ", "+{1} और"],
  [r'''^(\d+) new items?$''', "{1} નવી આઇટમ", "{1} नए आइटम"],
  [r'''^Search: (.+)$''', "શોધ: {1}", "खोज: {1}"],
  [r'''^Unfollowed (.+)\.$''', "{1} ને અનફોલો કર્યા.", "{1} को अनफॉलो किया।"],
  [
    r'''^(.+) is temporarily unavailable\.$''',
    "{1} અસ્થાયી રીતે ઉપલબ્ધ નથી.",
    "{1} अस्थायी रूप से उपलब्ध नहीं है।",
  ],
  [
    r'''^Following (.+)\. Their new items show in New arrivals\.$''',
    "{1} ને ફોલો કર્યા. તેમની નવી આઇટમ \"નવી આઇટમ\" માં દેખાશે.",
    "{1} को फॉलो किया। उनके नए आइटम \"नए आइटम\" में दिखेंगे।",
  ],
  [r'''^Search in (.+)$''', "{1} માં શોધો", "{1} में खोजें"],
  [
    r'''^You have items from (\d+) sellers\. Each seller gets a separate request\.$''',
    "તમારી પાસે {1} વેચનારની આઇટમ છે. દરેક વેચનારને અલગ રિક્વેસ્ટ જાય છે.",
    "आपके पास {1} विक्रेताओं के आइटम हैं। हर विक्रेता को अलग रिक्वेस्ट जाती है।",
  ],
  [
    r'''^Add more \((.+) in basket\)$''',
    "વધુ ઉમેરો (બાસ્કેટમાં {1})",
    "और जोड़ें (बास्केट में {1})",
  ],
  [
    r"""^Seller's rate, updated (.+)$""",
    "વેચનારનો ભાવ, {1} અપડેટ થયો",
    "विक्रेता का भाव, {1} अपडेट हुआ",
  ],
  [
    r"""^Seller's rate, last updated (.+)\. May have changed\.$""",
    "વેચનારનો ભાવ, છેલ્લે {1} અપડેટ થયો. બદલાયો હોઈ શકે.",
    "विक्रेता का भाव, आखिरी बार {1} अपडेट हुआ। बदल गया हो सकता है।",
  ],
  [
    r'''^Items added in the last (\d+) days will show up here\.$''',
    "છેલ્લા {1} દિવસમાં ઉમેરાયેલી આઇટમ અહીં દેખાશે.",
    "पिछले {1} दिनों में जुड़े आइटम यहां दिखेंगे।",
  ],
  [r'''^(\d+) pieces?$''', "{1} નંગ", "{1} नग"],
  [
    r"""^Approx\. metal value for (.+) at the seller's rate$""",
    "વેચનારના ભાવે {1} નું અંદાજિત ધાતુ મૂલ્ય",
    "विक्रेता के भाव पर {1} का अनुमानित धातु मूल्य",
  ],
  [
    r'''^Press search on the keyboard to look for \"(.+)\" in all items\.$''',
    "કીબોર્ડ પર સર્ચ દબાવો, બધી આઇટમમાં \"{1}\" શોધાશે.",
    "कीबोर्ड पर सर्च दबाएं, सभी आइटम में \"{1}\" खोजा जाएगा।",
  ],
];

const Map<String, String> _gu = {
  "Enter the code": "કોડ લખો",
  "Code from the email": "ઇમેઇલમાંનો કોડ",
  "Verify code": "કોડ ચકાસો",
  "Send a new code": "નવો કોડ મોકલો",
  "Use a different email": "બીજું ઇમેઇલ વાપરો",
  "We sent a new code.": "અમે નવો કોડ મોકલ્યો.",
  "Email verified. Sign in to continue.":
      "ઇમેઇલ ચકાસાયું. આગળ વધવા સાઇન ઇન કરો.",
  "That code is not correct or has expired. Check it, or ask for a new code.":
      "તે કોડ સાચો નથી કે સમાપ્ત થઈ ગયો છે. તપાસો, અથવા નવો કોડ માંગો.",
  "Enter the code from the email.": "ઇમેઇલમાંનો કોડ લખો.",
  "This email is already registered. Sign in instead.":
      "આ ઇમેઇલ પહેલેથી રજિસ્ટર્ડ છે. તેના બદલે સાઇન ઇન કરો.",
  "Checking...": "તપાસી રહ્યા છીએ...",
  "Nothing in your inbox after a few minutes? Check your spam folder.":
      "થોડી મિનિટ પછી પણ ઇનબોક્સમાં કંઈ નથી? સ્પામ ફોલ્ડર તપાસો.",
  "Order again": "ફરી ઓર્ડર કરો",
  "None of these items are available right now.":
      "આમાંની કોઈ આઇટમ અત્યારે ઉપલબ્ધ નથી.",
  "Account": "એકાઉન્ટ",
  "About this item": "આ આઇટમ વિશે",
  "Accepted": "સ્વીકારેલ",
  "Account not active": "એકાઉન્ટ ચાલુ નથી",
  "Account not found": "એકાઉન્ટ મળ્યું નથી",
  "Add to basket": "બાસ્કેટમાં ઉમેરો",
  "Added to basket": "બાસ્કેટમાં ઉમેર્યું",
  "All": "બધા",
  "All items": "બધી આઇટમ",
  "All sellers": "બધા વેચનાર",
  "Anklet": "પાયલ",
  "At least 6 characters": "ઓછામાં ઓછા 6 અક્ષર",
  "Availability": "ઉપલબ્ધતા",
  "Back": "પાછા",
  "Bangle": "બંગડી",
  "Basket": "બાસ્કેટ",
  "Bracelet": "બ્રેસલેટ",
  "Browse": "બ્રાઉઝ",
  "Call seller": "વેચનારને કૉલ કરો",
  "Cancel request": "રિક્વેસ્ટ રદ કરો",
  "Cancel this request?": "આ રિક્વેસ્ટ રદ કરવી છે?",
  "Cancelled": "રદ થયેલ",
  "Categories": "કેટેગરી",
  "Category": "કેટેગરી",
  "Chain": "ચેઇન",
  "Check your email": "તમારું ઇમેઇલ તપાસો",
  "Choose a seller": "વેચનાર પસંદ કરો",
  "City": "શહેર",
  "Closed": "બંધ",
  "Coin or bar": "સિક્કો કે બાર",
  "Completed": "પૂર્ણ",
  "Contact is not available yet.": "સંપર્ક હજી ઉપલબ્ધ નથી.",
  "Create a free account": "મફત એકાઉન્ટ બનાવો",
  "Create account": "એકાઉન્ટ બનાવો",
  "Create your account": "તમારું એકાઉન્ટ બનાવો",
  "Creating account...": "એકાઉન્ટ બની રહ્યું છે...",
  "Diamond": "ડાયમંડ",
  "Dismiss": "બંધ કરો",
  "Earrings": "બુટ્ટી",
  "Edit details": "વિગતો બદલો",
  "Email": "ઇમેઇલ",
  "Enter a valid email.": "સાચું ઇમેઇલ લખો.",
  "Enter a valid phone number.": "સાચો ફોન નંબર લખો.",
  "Enter your email and password.": "તમારું ઇમેઇલ અને પાસવર્ડ લખો.",
  "Expired": "સમાપ્ત",
  "Fill in your name, shop name and city.":
      "તમારું નામ, દુકાનનું નામ અને શહેર ભરો.",
  "Filter these items": "આ આઇટમ ફિલ્ટર કરો",
  "Find a seller, or search items": "વેચનાર શોધો, કે આઇટમ શોધો",
  "Fine weight": "ફાઇન વજન",
  "Fine weight per 100 g": "100 ગ્રામ દીઠ ફાઇન વજન",
  "Follow": "ફોલો કરો",
  "Follow sellers from their page to see their new items here.":
      "વેચનારના પેજ પરથી ફોલો કરો, તેમની નવી આઇટમ અહીં દેખાશે.",
  "Following": "ફોલો કરેલ",
  "Free for retailers. Sellers see these details only when you send them a request.":
      "રિટેલર માટે મફત. તમે રિક્વેસ્ટ મોકલો ત્યારે જ વેચનાર આ વિગતો જુએ છે.",
  "GST verified": "GST ચકાસાયેલ",
  "Go back to see your other saved items.":
      "પાછા જઈ તમારી બીજી સેવ કરેલી આઇટમ જુઓ.",
  "Gold": "સોનું",
  "Gold / 10 g": "સોનું / 10 ગ્રામ",
  "Gross weight": "ગ્રોસ વજન",
  "HUID": "HUID",
  "In stock only": "ફક્ત સ્ટોકમાં",
  "Item code": "આઇટમ કોડ",
  "Item no longer listed": "આઇટમ હવે લિસ્ટમાં નથી",
  "JEWELDHAN": "JEWELDHAN",
  "Keep it": "રાખો",
  "Last 3 days": "છેલ્લા 3 દિવસ",
  "Last 7 days": "છેલ્લા 7 દિવસ",
  "Last 30 days": "છેલ્લા 30 દિવસ",
  "Made to order": "ઓર્ડર પર બનાવેલ",
  "Mangalsutra": "મંગળસૂત્ર",
  "Message for the seller (optional)": "વેચનાર માટે સંદેશ (વૈકલ્પિક)",
  "Metal and purity": "ધાતુ અને શુદ્ધતા",
  "Name": "નામ",
  "Necklace": "હાર",
  "Net weight": "નેટ વજન",
  "New arrivals": "નવી આઇટમ",
  "New items from a seller you follow": "તમે ફોલો કરેલા વેચનારની નવી આઇટમ",
  "No items match. Try a different search.":
      "કોઈ આઇટમ મેળ ખાતી નથી. બીજી શોધ અજમાવો.",
  "No new items yet": "હજી કોઈ નવી આઇટમ નથી",
  "No phone number on file": "ફોન નંબર નોંધાયેલ નથી",
  "No profile": "પ્રોફાઇલ નથી",
  "No requests in this group.": "આ ગ્રુપમાં કોઈ રિક્વેસ્ટ નથી.",
  "No requests yet": "હજી કોઈ રિક્વેસ્ટ નથી",
  "No saved items from this seller": "આ વેચનારની કોઈ સેવ આઇટમ નથી",
  "No saved items here": "અહીં કોઈ સેવ આઇટમ નથી",
  "No seller found": "કોઈ વેચનાર મળ્યો નથી",
  "No sellers yet": "હજી કોઈ વેચનાર નથી",
  "No stock yet": "હજી કોઈ સ્ટોક નથી",
  "Nothing here": "અહીં કંઈ નથી",
  "Nothing new from sellers you follow":
      "તમે ફોલો કરેલા વેચનારની કોઈ નવી આઇટમ નથી",
  "Nothing saved yet": "હજી કંઈ સેવ નથી",
  "OK": "ઓકે",
  "On request": "રિક્વેસ્ટ પર",
  "One request goes to one seller.": "એક રિક્વેસ્ટ એક વેચનારને જાય છે.",
  "Open an item and tap Add to basket. Then send the seller a request.":
      "આઇટમ ખોલી \"બાસ્કેટમાં ઉમેરો\" દબાવો. પછી વેચનારને રિક્વેસ્ટ મોકલો.",
  "Other": "અન્ય",
  "Out of stock": "સ્ટોક પૂરો",
  "Out of stock right now": "અત્યારે સ્ટોક પૂરો",
  "Password": "પાસવર્ડ",
  "Password must be at least 6 characters.":
      "પાસવર્ડ ઓછામાં ઓછા 6 અક્ષરનો હોવો જોઈએ.",
  "Pendant": "પેન્ડન્ટ",
  "Phone": "ફોન",
  "Phone number": "ફોન નંબર",
  "Platinum": "પ્લેટિનમ",
  "Ready stock": "તૈયાર સ્ટોક",
  "Rejected": "નકારેલ",
  "Remove": "દૂર કરો",
  "Remove request": "રિક્વેસ્ટ દૂર કરો",
  "Request not found": "રિક્વેસ્ટ મળી નથી",
  "Request sent. You will see the answer here.":
      "રિક્વેસ્ટ મોકલાઈ. જવાબ અહીં દેખાશે.",
  "Requests": "રિક્વેસ્ટ",
  "Requests you send to sellers show up here with their answer.":
      "તમે વેચનારને મોકલેલી રિક્વેસ્ટ જવાબ સાથે અહીં દેખાય છે.",
  "Ring": "વીંટી",
  "Save": "સેવ",
  "Saved items": "સેવ કરેલી આઇટમ",
  "Saving...": "સેવ થઈ રહ્યું છે...",
  "Search items": "આઇટમ શોધો",
  "Seller": "વેચનાર",
  "Sellers manage their stock on the website. Please sign in with a retailer account here.":
      "વેચનાર વેબસાઇટ પર સ્ટોક સંભાળે છે. અહીં રિટેલર એકાઉન્ટથી સાઇન ઇન કરો.",
  "Sellers see your name, shop, phone and city when you send them a request.":
      "તમે રિક્વેસ્ટ મોકલો ત્યારે વેચનાર તમારું નામ, દુકાન, ફોન અને શહેર જુએ છે.",
  "Sellers will appear here as soon as they join. Pull down to refresh.":
      "વેચનાર જોડાય કે તરત અહીં દેખાશે. રિફ્રેશ કરવા નીચે ખેંચો.",
  "Send request": "રિક્વેસ્ટ મોકલો",
  "Sending...": "મોકલી રહ્યા છીએ...",
  "Shop": "દુકાન",
  "Shop name": "દુકાનનું નામ",
  "Show seller contact": "વેચનારનો સંપર્ક બતાવો",
  "Sign in": "સાઇન ઇન",
  "Sign in again.": "ફરી સાઇન ઇન કરો.",
  "Sign in to browse wholesale stock and send requests.":
      "હોલસેલ સ્ટોક જોવા અને રિક્વેસ્ટ મોકલવા સાઇન ઇન કરો.",
  "Sign out": "સાઇન આઉટ",
  "Signing in...": "સાઇન ઇન થઈ રહ્યું છે...",
  "Silver": "ચાંદી",
  "Silver / kg": "ચાંદી / કિલો",
  "Sold by": "વેચનાર",
  "Temporarily unavailable": "અસ્થાયી રીતે ઉપલબ્ધ નથી",
  "The deal is settled directly with the seller, offline.":
      "સોદો સીધો વેચનાર સાથે, ઓફલાઇન થાય છે.",
  "The request is removed for you and for the seller. Use this if you added an item by mistake.":
      "રિક્વેસ્ટ તમારા અને વેચનાર બંને માટે દૂર થાય છે. ભૂલથી આઇટમ ઉમેરી હોય તો વાપરો.",
  "The seller": "વેચનાર",
  "The seller will see your name, shop, phone and city, and will accept or reject. Nothing is paid in the app.":
      "વેચનાર તમારું નામ, દુકાન, ફોન અને શહેર જોશે, અને સ્વીકારશે કે નકારશે. એપમાં કોઈ ચુકવણી થતી નથી.",
  "This app is for retailers": "આ એપ રિટેલર માટે છે",
  "This seller has not listed anything that can be requested right now.":
      "આ વેચનારે અત્યારે માંગી શકાય તેવું કંઈ લિસ્ટ કર્યું નથી.",
  "Time range": "સમય શ્રેણી",
  "Try again": "ફરી પ્રયાસ કરો",
  "View": "જુઓ",
  "View basket": "બાસ્કેટ જુઓ",
  "Waiting": "રાહ જોતી",
  "Waiting for seller": "વેચનારની રાહ",
  "Wastage": "વેસ્ટેજ",
  "Wastage on request": "રિક્વેસ્ટ પર વેસ્ટેજ",
  "We could not find your account. Please sign in again.":
      "તમારું એકાઉન્ટ મળ્યું નથી. કૃપા કરી ફરી સાઇન ઇન કરો.",
  "We sent you a link. Confirm your email, then sign in.":
      "અમે તમને લિંક મોકલી છે. ઇમેઇલ કન્ફર્મ કરો, પછી સાઇન ઇન કરો.",
  "Weight (grams)": "વજન (ગ્રામ)",
  "Welcome back": "ફરી સ્વાગત છે",
  "Wholesale jewellery": "હોલસેલ જ્વેલરી",
  "Your account is not active right now. Please contact support.":
      "તમારું એકાઉન્ટ અત્યારે ચાલુ નથી. કૃપા કરી સપોર્ટનો સંપર્ક કરો.",
  "Your basket is empty": "તમારી બાસ્કેટ ખાલી છે",
  "Your name": "તમારું નામ",
  "just now": "હમણાં જ",
  "This seller is temporarily unavailable.":
      "આ વેચનાર અસ્થાયી રીતે ઉપલબ્ધ નથી.",
  "Search": "શોધો",
  "Home": "હોમ",
  "Language": "ભાષા",
};

const Map<String, String> _hi = {
  "Enter the code": "कोड लिखें",
  "Code from the email": "ईमेल का कोड",
  "Verify code": "कोड जांचें",
  "Send a new code": "नया कोड भेजें",
  "Use a different email": "दूसरा ईमेल इस्तेमाल करें",
  "We sent a new code.": "हमने नया कोड भेजा।",
  "Email verified. Sign in to continue.":
      "ईमेल सत्यापित हुआ। आगे बढ़ने के लिए साइन इन करें।",
  "That code is not correct or has expired. Check it, or ask for a new code.":
      "वह कोड सही नहीं है या समाप्त हो गया है। जांचें, या नया कोड मांगें।",
  "Enter the code from the email.": "ईमेल का कोड लिखें।",
  "This email is already registered. Sign in instead.":
      "यह ईमेल पहले से रजिस्टर्ड है। इसके बजाय साइन इन करें।",
  "Checking...": "जांच रहे हैं...",
  "Nothing in your inbox after a few minutes? Check your spam folder.":
      "कुछ मिनट बाद भी इनबॉक्स में कुछ नहीं? स्पैम फोल्डर जांचें।",
  "Order again": "दोबारा ऑर्डर करें",
  "None of these items are available right now.":
      "इनमें से कोई आइटम अभी उपलब्ध नहीं है।",
  "Account": "अकाउंट",
  "About this item": "इस आइटम के बारे में",
  "Accepted": "स्वीकृत",
  "Account not active": "अकाउंट चालू नहीं",
  "Account not found": "अकाउंट नहीं मिला",
  "Add to basket": "बास्केट में जोड़ें",
  "Added to basket": "बास्केट में जोड़ा गया",
  "All": "सभी",
  "All items": "सभी आइटम",
  "All sellers": "सभी विक्रेता",
  "Anklet": "पायल",
  "At least 6 characters": "कम से कम 6 अक्षर",
  "Availability": "उपलब्धता",
  "Back": "वापस",
  "Bangle": "चूड़ी",
  "Basket": "बास्केट",
  "Bracelet": "ब्रेसलेट",
  "Browse": "ब्राउज़",
  "Call seller": "विक्रेता को कॉल करें",
  "Cancel request": "रिक्वेस्ट रद्द करें",
  "Cancel this request?": "यह रिक्वेस्ट रद्द करें?",
  "Cancelled": "रद्द",
  "Categories": "कैटेगरी",
  "Category": "कैटेगरी",
  "Chain": "चेन",
  "Check your email": "अपना ईमेल जांचें",
  "Choose a seller": "विक्रेता चुनें",
  "City": "शहर",
  "Closed": "बंद",
  "Coin or bar": "सिक्का या बार",
  "Completed": "पूर्ण",
  "Contact is not available yet.": "संपर्क अभी उपलब्ध नहीं है।",
  "Create a free account": "मुफ्त अकाउंट बनाएं",
  "Create account": "अकाउंट बनाएं",
  "Create your account": "अपना अकाउंट बनाएं",
  "Creating account...": "अकाउंट बन रहा है...",
  "Diamond": "डायमंड",
  "Dismiss": "बंद करें",
  "Earrings": "झुमके",
  "Edit details": "विवरण बदलें",
  "Email": "ईमेल",
  "Enter a valid email.": "सही ईमेल लिखें।",
  "Enter a valid phone number.": "सही फोन नंबर लिखें।",
  "Enter your email and password.": "अपना ईमेल और पासवर्ड लिखें।",
  "Expired": "समाप्त",
  "Fill in your name, shop name and city.":
      "अपना नाम, दुकान का नाम और शहर भरें।",
  "Filter these items": "इन आइटम को फ़िल्टर करें",
  "Find a seller, or search items": "विक्रेता खोजें, या आइटम खोजें",
  "Fine weight": "फाइन वजन",
  "Fine weight per 100 g": "प्रति 100 ग्राम फाइन वजन",
  "Follow": "फॉलो करें",
  "Follow sellers from their page to see their new items here.":
      "विक्रेता के पेज से फॉलो करें, उनके नए आइटम यहां दिखेंगे।",
  "Following": "फॉलो किया",
  "Free for retailers. Sellers see these details only when you send them a request.":
      "रिटेलर के लिए मुफ्त। आप रिक्वेस्ट भेजें तभी विक्रेता ये विवरण देखते हैं।",
  "GST verified": "GST सत्यापित",
  "Go back to see your other saved items.":
      "वापस जाकर अपने दूसरे सेव किए आइटम देखें।",
  "Gold": "सोना",
  "Gold / 10 g": "सोना / 10 ग्राम",
  "Gross weight": "ग्रॉस वजन",
  "HUID": "HUID",
  "In stock only": "सिर्फ स्टॉक में",
  "Item code": "आइटम कोड",
  "Item no longer listed": "आइटम अब लिस्ट में नहीं",
  "JEWELDHAN": "JEWELDHAN",
  "Keep it": "रखें",
  "Last 3 days": "पिछले 3 दिन",
  "Last 7 days": "पिछले 7 दिन",
  "Last 30 days": "पिछले 30 दिन",
  "Made to order": "ऑर्डर पर बना",
  "Mangalsutra": "मंगलसूत्र",
  "Message for the seller (optional)": "विक्रेता के लिए संदेश (वैकल्पिक)",
  "Metal and purity": "धातु और शुद्धता",
  "Name": "नाम",
  "Necklace": "हार",
  "Net weight": "नेट वजन",
  "New arrivals": "नए आइटम",
  "New items from a seller you follow": "आपके फॉलो किए विक्रेता के नए आइटम",
  "No items match. Try a different search.":
      "कोई आइटम मेल नहीं खाता। दूसरी खोज आजमाएं।",
  "No new items yet": "अभी कोई नया आइटम नहीं",
  "No phone number on file": "फोन नंबर दर्ज नहीं",
  "No profile": "प्रोफाइल नहीं",
  "No requests in this group.": "इस ग्रुप में कोई रिक्वेस्ट नहीं।",
  "No requests yet": "अभी कोई रिक्वेस्ट नहीं",
  "No saved items from this seller": "इस विक्रेता का कोई सेव आइटम नहीं",
  "No saved items here": "यहां कोई सेव आइटम नहीं",
  "No seller found": "कोई विक्रेता नहीं मिला",
  "No sellers yet": "अभी कोई विक्रेता नहीं",
  "No stock yet": "अभी कोई स्टॉक नहीं",
  "Nothing here": "यहां कुछ नहीं",
  "Nothing new from sellers you follow":
      "आपके फॉलो किए विक्रेताओं का कुछ नया नहीं",
  "Nothing saved yet": "अभी कुछ सेव नहीं",
  "OK": "ठीक है",
  "On request": "रिक्वेस्ट पर",
  "One request goes to one seller.": "एक रिक्वेस्ट एक विक्रेता को जाती है।",
  "Open an item and tap Add to basket. Then send the seller a request.":
      "आइटम खोलकर \"बास्केट में जोड़ें\" दबाएं। फिर विक्रेता को रिक्वेस्ट भेजें।",
  "Other": "अन्य",
  "Out of stock": "स्टॉक खत्म",
  "Out of stock right now": "अभी स्टॉक खत्म",
  "Password": "पासवर्ड",
  "Password must be at least 6 characters.":
      "पासवर्ड कम से कम 6 अक्षरों का होना चाहिए।",
  "Pendant": "पेंडेंट",
  "Phone": "फोन",
  "Phone number": "फोन नंबर",
  "Platinum": "प्लैटिनम",
  "Ready stock": "तैयार स्टॉक",
  "Rejected": "अस्वीकृत",
  "Remove": "हटाएं",
  "Remove request": "रिक्वेस्ट हटाएं",
  "Request not found": "रिक्वेस्ट नहीं मिली",
  "Request sent. You will see the answer here.":
      "रिक्वेस्ट भेजी गई। जवाब यहां दिखेगा।",
  "Requests": "रिक्वेस्ट",
  "Requests you send to sellers show up here with their answer.":
      "आपकी विक्रेताओं को भेजी रिक्वेस्ट जवाब के साथ यहां दिखती हैं।",
  "Ring": "अंगूठी",
  "Save": "सेव",
  "Saved items": "सेव किए आइटम",
  "Saving...": "सेव हो रहा है...",
  "Search items": "आइटम खोजें",
  "Seller": "विक्रेता",
  "Sellers manage their stock on the website. Please sign in with a retailer account here.":
      "विक्रेता वेबसाइट पर स्टॉक संभालते हैं। यहां रिटेलर अकाउंट से साइन इन करें।",
  "Sellers see your name, shop, phone and city when you send them a request.":
      "आप रिक्वेस्ट भेजते हैं तो विक्रेता आपका नाम, दुकान, फोन और शहर देखते हैं।",
  "Sellers will appear here as soon as they join. Pull down to refresh.":
      "विक्रेता जुड़ते ही यहां दिखेंगे। रिफ्रेश के लिए नीचे खींचें।",
  "Send request": "रिक्वेस्ट भेजें",
  "Sending...": "भेज रहे हैं...",
  "Shop": "दुकान",
  "Shop name": "दुकान का नाम",
  "Show seller contact": "विक्रेता का संपर्क दिखाएं",
  "Sign in": "साइन इन",
  "Sign in again.": "फिर से साइन इन करें।",
  "Sign in to browse wholesale stock and send requests.":
      "थोक स्टॉक देखने और रिक्वेस्ट भेजने के लिए साइन इन करें।",
  "Sign out": "साइन आउट",
  "Signing in...": "साइन इन हो रहा है...",
  "Silver": "चांदी",
  "Silver / kg": "चांदी / किलो",
  "Sold by": "विक्रेता",
  "Temporarily unavailable": "अस्थायी रूप से उपलब्ध नहीं",
  "The deal is settled directly with the seller, offline.":
      "सौदा सीधे विक्रेता से, ऑफलाइन तय होता है।",
  "The request is removed for you and for the seller. Use this if you added an item by mistake.":
      "रिक्वेस्ट आपके और विक्रेता दोनों के लिए हट जाती है। गलती से आइटम जोड़ा हो तो इस्तेमाल करें।",
  "The seller": "विक्रेता",
  "The seller will see your name, shop, phone and city, and will accept or reject. Nothing is paid in the app.":
      "विक्रेता आपका नाम, दुकान, फोन और शहर देखेगा, और स्वीकार या अस्वीकार करेगा। ऐप में कोई भुगतान नहीं होता।",
  "This app is for retailers": "यह ऐप रिटेलर के लिए है",
  "This seller has not listed anything that can be requested right now.":
      "इस विक्रेता ने अभी मांगने लायक कुछ लिस्ट नहीं किया।",
  "Time range": "समय सीमा",
  "Try again": "फिर कोशिश करें",
  "View": "देखें",
  "View basket": "बास्केट देखें",
  "Waiting": "इंतजार में",
  "Waiting for seller": "विक्रेता का इंतजार",
  "Wastage": "वेस्टेज",
  "Wastage on request": "रिक्वेस्ट पर वेस्टेज",
  "We could not find your account. Please sign in again.":
      "आपका अकाउंट नहीं मिला। कृपया फिर से साइन इन करें।",
  "We sent you a link. Confirm your email, then sign in.":
      "हमने आपको लिंक भेजा है। ईमेल कन्फर्म करें, फिर साइन इन करें।",
  "Weight (grams)": "वजन (ग्राम)",
  "Welcome back": "वापसी पर स्वागत है",
  "Wholesale jewellery": "थोक ज्वेलरी",
  "Your account is not active right now. Please contact support.":
      "आपका अकाउंट अभी चालू नहीं है। कृपया सपोर्ट से संपर्क करें।",
  "Your basket is empty": "आपकी बास्केट खाली है",
  "Your name": "आपका नाम",
  "just now": "अभी-अभी",
  "This seller is temporarily unavailable.":
      "यह विक्रेता अस्थायी रूप से उपलब्ध नहीं है।",
  "Search": "खोजें",
  "Home": "होम",
  "Language": "भाषा",
};
