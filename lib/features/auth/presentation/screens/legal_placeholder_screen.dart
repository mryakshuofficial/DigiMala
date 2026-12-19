import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';

class LegalPlaceholderScreen extends StatelessWidget {
  const LegalPlaceholderScreen({required this.kind, super.key});

  final LegalPlaceholderKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = kind == LegalPlaceholderKind.terms
        ? l10n.terms
        : l10n.privacy;
    final body = kind == LegalPlaceholderKind.terms
        ? _termsText(context)
        : _privacyText(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/auth/register');
            }
          },
        ),
        title: Text(title),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Icon(
              kind == LegalPlaceholderKind.terms
                  ? Icons.description_outlined
                  : Icons.privacy_tip_outlined,
              size: 44,
            ),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(body, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  String _termsText(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return switch (lang) {
      'gu' =>
        'DigiMala આધ્યાત્મિક જપ, મંડળ/મંદિર વર્કસ્પેસ અને ગ્રંથાલય વ્યવસ્થાપન માટેની એપ છે.\n\n'
            '૧. તમારો વ્યક્તિગત જપ ડેટા પહેલા તમારા ડિવાઇસ પર સુરક્ષિત રીતે સચવાય છે.\n'
            '૨. વર્કસ્પેસ કોમ્યુનિટીમાં સન્માનજનક અને આધ્યાત્મિક પોસ્ટ્સ જ શેર કરવી.\n'
            '૩. એડમિન અને મોડરેટર સમુદાયના નિયમો મુજબ પોસ્ટ્સ મોડરેટ કરી શકે છે.\n'
            '૪. તમે કોઈપણ સમયે તમારા વર્કસ્પેસ કે એકાઉન્ટમાંથી બહાર નીકળી શકો છો.',
      'hi' =>
        'DigiMala आध्यात्मिक जप, मंदिर/संस्था कार्यक्षेत्र और ग्रंथालय प्रबंधन के लिए है।\n\n'
            '1. आपका जप डेटा पहले आपके डिवाइस पर सुरक्षित रूप से सहेजा जाता है।\n'
            '2. समुदाय में केवल सम्मानजनक और आध्यात्मिक सामग्री साझा करें।\n'
            '3. व्यवस्थापक और मॉडरेटर समुदाय के नियमों के अनुसार सामग्री प्रबंधित कर सकते हैं।',
      _ =>
        'DigiMala is a spiritual Jap, Mandir/Sanstha workspace, and library companion.\n\n'
            '1. Your personal Jap counts are stored locally on your device first.\n'
            '2. Keep workspace community posts respectful and aligned with your group.\n'
            '3. Workspace admins and moderators may review or hide reported content.\n'
            '4. Platform Super Admin access is strictly server-assigned.',
    };
  }

  String _privacyText(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return switch (lang) {
      'gu' =>
        'તમારી ગોપનીયતા અમારા માટે સર્વોપરી છે.\n\n'
            '• સ્થાનિક સંગ્રહ: જપ સત્રો, પસંદગીઓ અને ઑફલાઇન ગ્રંથાલય ફાઇલો તમારા ફોનમાં સચવાય છે.\n'
            '• ક્લાઉડ સિંક (HYBRID): લોગિન કરેલા વપરાશકર્તાઓનો જપ અને વર્કસ્પેસ ડેટા સુરક્ષિત Supabase PostgreSQL + RLS વડે સિંક થાય છે.\n'
            '• ફિંગરપ્રિન્ટ માળા: Accessibility સેવા માત્ર ફિંગરપ્રિન્ટ સ્વાઇપ જેસ્ચર જ વાંચે છે — તે ક્યારેય તમારી સ્ક્રીન કે અન્ય એપનું લખાણ વાંચતી નથી.',
      'hi' =>
        'आपकी गोपनीयता हमारे लिए प्राथमिकता है।\n\n'
            '• स्थानीय संग्रह: जप सत्र और प्राथमिकताएँ आपके फ़ोन में सहेजी जाती हैं।\n'
            '• क्लाउड सिंक (HYBRID): लॉगिन के बाद डेटा सुरक्षित Supabase PostgreSQL + RLS से सिंक होता है।\n'
            '• फ़िंगरप्रिंट माला: Accessibility सेवा केवल फ़िंगरप्रिंट स्वाइप जेस्चर पहचानती है, स्क्रीन की कोई सामग्री नहीं पढ़ती।',
      _ =>
        'Your privacy comes first in DigiMala.\n\n'
            '• Offline-First: Jap sessions, preferences, and local audio files are saved on your device.\n'
            '• Cloud Sync (HYBRID): Signed-in data syncs securely with Supabase PostgreSQL protected by Row Level Security (RLS).\n'
            '• Fingerprint Mala: The optional Accessibility service listens only to fingerprint swipe gestures and never reads screen text or other apps.',
    };
  }
}

enum LegalPlaceholderKind { terms, privacy }
