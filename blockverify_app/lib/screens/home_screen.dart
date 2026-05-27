// lib/screens/home_screen.dart
// BlockVerify — Full feature match with web portal
// Features: Gov bar, EN/HI/MR lang switcher, Dark/Light theme,
//           Auto-scrolling ticker, Dynamic stats, Verify card,
//           How-it-works, Schemes+tabs, Footer — all dynamic + multilingual

import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import 'student_screen.dart';
import 'login_screen.dart';
import 'admin_screen.dart';
import 'degrees_screen.dart';
import 'blockchain_screen.dart';

// ─────────────────────────────────────────────────────────────
// TRANSLATIONS  (matches web translations object exactly)
// ─────────────────────────────────────────────────────────────
const Map<String, Map<String, String>> kT = {
  'en': {
    'govbar':       '🇮🇳 Government of India — Ministry of Education | National Academic Depository',
    'site_title':   'BlockVerify — National Certificate Verification Portal',
    'site_sub':     'Ministry of Education | Government of India | Blockchain Secured | Est. 2024',
    'admin_btn':    'University Admin Login',
    'nav_home':     'Home',
    'nav_verify':   'Verify Certificate',
    'nav_degrees':  'Issued Degrees',
    'nav_chain':    'Blockchain Records',
    'nav_inst':     'Institutions',
    'hero_title':   '🎓 Degree Certificate Verification Portal',
    'hero_sub':     'Blockchain technology se secured — Upload your certificate and verify instantly. Instant, tamper-proof, government verified.',
    'badge1':       'Blockchain Secured',
    'badge2':       'Instant Verification',
    'badge3':       'University Verified',
    'badge4':       'Pan India Valid',
    'stat1':        'Certificates Issued',
    'stat2':        'Registered Universities',
    'stat3':        'Verification Accuracy',
    'stat4':        'Fake Certificates Detected',
    'v_header':     'Certificate Verification',
    'v_desc':       'Upload your original degree certificate. System will automatically verify on blockchain and show instant result.',
    'upload_btn':   'Upload & Verify Certificate',
    'how1_t':       'Step 1 — Upload',
    'how1_d':       'Upload your original degree certificate PDF or image',
    'how2_t':       'Step 2 — Blockchain Check',
    'how2_d':       'System automatically verifies certificate hash on blockchain',
    'how3_t':       'Step 3 — Get Result',
    'how3_d':       'Valid or Invalid — instant result with student name, course and issue date',
    'schemes_t':    'Education Schemes & Programs',
    'tab_all':      'All',
    'tab_btech':    'B.Tech / Engineering',
    'tab_diploma':  'Diploma',
    'tab_medical':  'Medical / Pharma',
    'tab_arts':     'Arts & Commerce',
    'tab_skill':    'Skill Development',
    'tab_schol':    'Scholarships',
    'footer_abt':   "BlockVerify is India's National Blockchain-based Certificate Verification Portal. It ensures tamper-proof storage and instant verification of academic credentials across all registered universities.",
    'footer_links': 'Quick Links',
    'footer_cont':  'Contact',
    'footer_copy':  '© 2026 BlockVerify — National Certificate Verification Portal | Ministry of Education, Government of India',
    'footer_tech':  'Powered by Ethereum Blockchain Technology',
    'fl1':          'Verify Certificate',
    'fl2':          'Issued Degrees',
    'fl3':          'Registered Institutions',
    'fl4':          'Blockchain Records',
    'fl5':          'Privacy Policy',
    'fl6':          'Terms of Use',
  },
  'hi': {
    'govbar':       '🇮🇳 भारत सरकार — शिक्षा मंत्रालय | राष्ट्रीय शैक्षणिक भंडार',
    'site_title':   'ब्लॉकवेरिफाई — राष्ट्रीय प्रमाणपत्र सत्यापन पोर्टल',
    'site_sub':     'शिक्षा मंत्रालय | भारत सरकार | ब्लॉकचेन सुरक्षित | स्थापना 2024',
    'admin_btn':    'विश्वविद्यालय एडमिन लॉगिन',
    'nav_home':     'होम',
    'nav_verify':   'प्रमाणपत्र सत्यापन',
    'nav_degrees':  'जारी डिग्री',
    'nav_chain':    'ब्लॉकचेन रिकॉर्ड',
    'nav_inst':     'संस्थाएं',
    'hero_title':   '🎓 डिग्री प्रमाणपत्र सत्यापन पोर्टल',
    'hero_sub':     'ब्लॉकचेन तकनीक से सुरक्षित — अपना प्रमाणपत्र अपलोड करें और तुरंत सत्यापित करें।',
    'badge1':       'ब्लॉकचेन सुरक्षित',
    'badge2':       'तत्काल सत्यापन',
    'badge3':       'विश्वविद्यालय सत्यापित',
    'badge4':       'पूरे भारत में मान्य',
    'stat1':        'जारी प्रमाणपत्र',
    'stat2':        'पंजीकृत विश्वविद्यालय',
    'stat3':        'सत्यापन सटीकता',
    'stat4':        'नकली प्रमाणपत्र पकड़े',
    'v_header':     'प्रमाणपत्र सत्यापन',
    'v_desc':       'अपना मूल डिग्री प्रमाणपत्र अपलोड करें। सिस्टम स्वचालित रूप से ब्लॉकचेन पर सत्यापित करेगा।',
    'upload_btn':   'प्रमाणपत्र अपलोड और सत्यापित करें',
    'how1_t':       'चरण 1 — अपलोड करें',
    'how1_d':       'अपना मूल डिग्री प्रमाणपत्र PDF या इमेज अपलोड करें',
    'how2_t':       'चरण 2 — ब्लॉकचेन जांच',
    'how2_d':       'सिस्टम स्वचालित रूप से ब्लॉकचेन पर हैश सत्यापित करता है',
    'how3_t':       'चरण 3 — परिणाम',
    'how3_d':       'वैध या अमान्य — छात्र के नाम, कोर्स और तारीख के साथ तुरंत परिणाम',
    'schemes_t':    'शिक्षा योजनाएं और कार्यक्रम',
    'tab_all':      'सभी',
    'tab_btech':    'बी.टेक / इंजीनियरिंग',
    'tab_diploma':  'डिप्लोमा',
    'tab_medical':  'मेडिकल / फार्मा',
    'tab_arts':     'कला और वाणिज्य',
    'tab_skill':    'कौशल विकास',
    'tab_schol':    'छात्रवृत्ति',
    'footer_abt':   'ब्लॉकवेरिफाई भारत का राष्ट्रीय ब्लॉकचेन-आधारित प्रमाणपत्र सत्यापन पोर्टल है।',
    'footer_links': 'त्वरित लिंक',
    'footer_cont':  'संपर्क',
    'footer_copy':  '© 2026 ब्लॉकवेरिफाई — राष्ट्रीय प्रमाणपत्र सत्यापन पोर्टल | शिक्षा मंत्रालय, भारत सरकार',
    'footer_tech':  'एथेरियम ब्लॉकचेन तकनीक द्वारा संचालित',
    'fl1':          'प्रमाणपत्र सत्यापन',
    'fl2':          'जारी डिग्री',
    'fl3':          'पंजीकृत संस्थाएं',
    'fl4':          'ब्लॉकचेन रिकॉर्ड',
    'fl5':          'गोपनीयता नीति',
    'fl6':          'उपयोग की शर्तें',
  },
  'mr': {
    'govbar':       '🇮🇳 भारत सरकार — शिक्षण मंत्रालय | राष्ट्रीय शैक्षणिक भांडार',
    'site_title':   'ब्लॉकव्हेरिफाय — राष्ट्रीय प्रमाणपत्र पडताळणी पोर्टल',
    'site_sub':     'शिक्षण मंत्रालय | भारत सरकार | ब्लॉकचेन सुरक्षित | स्थापना 2024',
    'admin_btn':    'विद्यापीठ प्रशासक लॉगिन',
    'nav_home':     'मुखपृष्ठ',
    'nav_verify':   'प्रमाणपत्र पडताळणी',
    'nav_degrees':  'जारी पदव्या',
    'nav_chain':    'ब्लॉकचेन नोंदी',
    'nav_inst':     'संस्था',
    'hero_title':   '🎓 पदवी प्रमाणपत्र पडताळणी पोर्टल',
    'hero_sub':     'ब्लॉकचेन तंत्रज्ञानाने सुरक्षित — आपले प्रमाणपत्र अपलोड करा आणि तात्काळ पडताळणी करा.',
    'badge1':       'ब्लॉकचेन सुरक्षित',
    'badge2':       'तात्काळ पडताळणी',
    'badge3':       'विद्यापीठ पडताळलेले',
    'badge4':       'संपूर्ण भारतात वैध',
    'stat1':        'जारी प्रमाणपत्रे',
    'stat2':        'नोंदणीकृत विद्यापीठे',
    'stat3':        'पडताळणी अचूकता',
    'stat4':        'बनावट प्रमाणपत्रे आढळली',
    'v_header':     'प्रमाणपत्र पडताळणी',
    'v_desc':       'आपले मूळ पदवी प्रमाणपत्र अपलोड करा. सिस्टम आपोआप ब्लॉकचेनवर पडताळणी करेल.',
    'upload_btn':   'प्रमाणपत्र अपलोड आणि पडताळा',
    'how1_t':       'पायरी 1 — अपलोड करा',
    'how1_d':       'आपले मूळ पदवी प्रमाणपत्र PDF किंवा प्रतिमा अपलोड करा',
    'how2_t':       'पायरी 2 — ब्लॉकचेन तपासणी',
    'how2_d':       'सिस्टम आपोआप ब्लॉकचेनवर हॅश पडताळते',
    'how3_t':       'पायरी 3 — निकाल मिळतो',
    'how3_d':       'वैध किंवा अवैध — विद्यार्थ्याचे नाव, कोर्स आणि तारखेसह तात्काळ निकाल',
    'schemes_t':    'शिक्षण योजना आणि कार्यक्रम',
    'tab_all':      'सर्व',
    'tab_btech':    'बी.टेक / अभियांत्रिकी',
    'tab_diploma':  'डिप्लोमा',
    'tab_medical':  'वैद्यकीय / फार्मा',
    'tab_arts':     'कला आणि वाणिज्य',
    'tab_skill':    'कौशल्य विकास',
    'tab_schol':    'शिष्यवृत्ती',
    'footer_abt':   'ब्लॉकव्हेरिफाय हे भारताचे राष्ट्रीय ब्लॉकचेन-आधारित प्रमाणपत्र पडताळणी पोर्टल आहे.',
    'footer_links': 'त्वरित दुवे',
    'footer_cont':  'संपर्क',
    'footer_copy':  '© 2026 ब्लॉकव्हेरिफाय — राष्ट्रीय प्रमाणपत्र पडताळणी पोर्टल | शिक्षण मंत्रालय, भारत सरकार',
    'footer_tech':  'इथेरियम ब्लॉकचेन तंत्रज्ञानाद्वारे संचालित',
    'fl1':          'प्रमाणपत्र पडताळणी',
    'fl2':          'जारी पदव्या',
    'fl3':          'नोंदणीकृत संस्था',
    'fl4':          'ब्लॉकचेन नोंदी',
    'fl5':          'गोपनीयता धोरण',
    'fl6':          'वापराच्या अटी',
  },
};

// ─────────────────────────────────────────────────────────────
// SCHEMES DATA  (all 16 schemes, multilingual — matches web)
// ─────────────────────────────────────────────────────────────
final List<Map<String, dynamic>> kSchemes = [
  {
    'cat': 'btech', 'icon': Icons.memory, 'color': Colors.blue,
    'en': {'title': 'AICTE – B.Tech Approval Portal', 'desc': 'All India Council for Technical Education portal for B.Tech programs'},
    'hi': {'title': 'AICTE – बी.टेक अनुमोदन पोर्टल', 'desc': 'तकनीकी शिक्षा के लिए अखिल भारतीय परिषद का बी.टेक पोर्टल'},
    'mr': {'title': 'AICTE – बी.टेक मंजुरी पोर्टल', 'desc': 'तांत्रिक शिक्षणासाठी अखिल भारतीय परिषदेचे बी.टेक पोर्टल'},
    'tag': 'B.Tech',
  },
  {
    'cat': 'btech', 'icon': Icons.laptop, 'color': Colors.green,
    'en': {'title': 'NPTEL – Free Engineering Courses', 'desc': 'Free online courses from IITs and IISc for engineering students'},
    'hi': {'title': 'NPTEL – मुफ्त इंजीनियरिंग कोर्स', 'desc': 'इंजीनियरिंग छात्रों के लिए IIT और IISc से मुफ्त कोर्स'},
    'mr': {'title': 'NPTEL – मोफत अभियांत्रिकी अभ्यासक्रम', 'desc': 'अभियांत्रिकी विद्यार्थ्यांसाठी IIT आणि IISc चे मोफत अभ्यासक्रम'},
    'tag': 'B.Tech',
  },
  {
    'cat': 'btech', 'icon': Icons.rocket_launch, 'color': Colors.purple,
    'en': {'title': 'PMRF – Prime Minister Research Fellowship', 'desc': 'Fellowship for B.Tech graduates to pursue PhD at IITs/IISc'},
    'hi': {'title': 'PMRF – प्रधानमंत्री शोध फेलोशिप', 'desc': 'IIT/IISc में PhD के लिए B.Tech स्नातकों को फेलोशिप'},
    'mr': {'title': 'PMRF – पंतप्रधान संशोधन फेलोशिप', 'desc': 'IIT/IISc मध्ये PhD साठी B.Tech पदवीधरांना फेलोशिप'},
    'tag': 'B.Tech',
  },
  {
    'cat': 'diploma', 'icon': Icons.build, 'color': Colors.orange,
    'en': {'title': 'NCVT – National Council for Vocational Training', 'desc': 'Official diploma & ITI certificate verification portal'},
    'hi': {'title': 'NCVT – राष्ट्रीय व्यावसायिक प्रशिक्षण परिषद', 'desc': 'आधिकारिक डिप्लोमा और ITI प्रमाणपत्र सत्यापन पोर्टल'},
    'mr': {'title': 'NCVT – राष्ट्रीय व्यावसायिक प्रशिक्षण परिषद', 'desc': 'अधिकृत डिप्लोमा आणि ITI प्रमाणपत्र पडताळणी पोर्टल'},
    'tag': 'Diploma',
  },
  {
    'cat': 'diploma', 'icon': Icons.factory, 'color': Colors.teal,
    'en': {'title': 'DGET – Directorate General of Training', 'desc': 'Government portal for industrial training and diploma courses'},
    'hi': {'title': 'DGET – प्रशिक्षण महानिदेशालय', 'desc': 'औद्योगिक प्रशिक्षण और डिप्लोमा कोर्स के लिए सरकारी पोर्टल'},
    'mr': {'title': 'DGET – प्रशिक्षण महासंचालनालय', 'desc': 'औद्योगिक प्रशिक्षण आणि डिप्लोमा अभ्यासक्रमांसाठी सरकारी पोर्टल'},
    'tag': 'Diploma',
  },
  {
    'cat': 'diploma', 'icon': Icons.verified, 'color': Colors.blue,
    'en': {'title': 'SBTE – State Board of Technical Education', 'desc': 'State board for polytechnic diploma certificates'},
    'hi': {'title': 'SBTE – राज्य तकनीकी शिक्षा बोर्ड', 'desc': 'पॉलिटेक्निक डिप्लोमा प्रमाणपत्रों के लिए राज्य बोर्ड'},
    'mr': {'title': 'SBTE – राज्य तांत्रिक शिक्षण मंडळ', 'desc': 'पॉलिटेक्निक डिप्लोमा प्रमाणपत्रांसाठी राज्य मंडळ'},
    'tag': 'Diploma',
  },
  {
    'cat': 'medical', 'icon': Icons.favorite, 'color': Colors.red,
    'en': {'title': 'NMC – National Medical Commission', 'desc': 'MBBS, MD degree verification and doctor registration portal'},
    'hi': {'title': 'NMC – राष्ट्रीय चिकित्सा आयोग', 'desc': 'MBBS, MD डिग्री सत्यापन और डॉक्टर पंजीकरण पोर्टल'},
    'mr': {'title': 'NMC – राष्ट्रीय वैद्यकीय आयोग', 'desc': 'MBBS, MD पदवी पडताळणी आणि डॉक्टर नोंदणी पोर्टल'},
    'tag': 'Medical',
  },
  {
    'cat': 'medical', 'icon': Icons.medication, 'color': Colors.green,
    'en': {'title': 'PCI – Pharmacy Council of India', 'desc': 'Pharmacy degree & D.Pharm certificate verification'},
    'hi': {'title': 'PCI – भारतीय फार्मेसी परिषद', 'desc': 'फार्मेसी डिग्री और D.Pharm प्रमाणपत्र सत्यापन'},
    'mr': {'title': 'PCI – भारतीय फार्मसी परिषद', 'desc': 'फार्मसी पदवी आणि D.Pharm प्रमाणपत्र पडताळणी'},
    'tag': 'Medical',
  },
  {
    'cat': 'arts', 'icon': Icons.menu_book, 'color': Colors.purple,
    'en': {'title': 'UGC – University Grants Commission', 'desc': 'BA, BCom, BSc degree recognition and university approval'},
    'hi': {'title': 'UGC – विश्वविद्यालय अनुदान आयोग', 'desc': 'BA, BCom, BSc डिग्री मान्यता और विश्वविद्यालय अनुमोदन'},
    'mr': {'title': 'UGC – विद्यापीठ अनुदान आयोग', 'desc': 'BA, BCom, BSc पदवी मान्यता आणि विद्यापीठ मंजुरी'},
    'tag': 'Arts & Commerce',
  },
  {
    'cat': 'arts', 'icon': Icons.bar_chart, 'color': Colors.orange,
    'en': {'title': 'ICAI – Chartered Accountancy Portal', 'desc': 'CA Foundation, Intermediate and Final certificate verification'},
    'hi': {'title': 'ICAI – चार्टर्ड अकाउंटेंसी पोर्टल', 'desc': 'CA Foundation, Intermediate और Final प्रमाणपत्र सत्यापन'},
    'mr': {'title': 'ICAI – चार्टर्ड अकाउंटन्सी पोर्टल', 'desc': 'CA Foundation, Intermediate आणि Final प्रमाणपत्र पडताळणी'},
    'tag': 'Commerce',
  },
  {
    'cat': 'skill', 'icon': Icons.handshake, 'color': Colors.teal,
    'en': {'title': 'PMKVY – Pradhan Mantri Kaushal Vikas Yojana', 'desc': 'Free skill development training with government certificate'},
    'hi': {'title': 'PMKVY – प्रधानमंत्री कौशल विकास योजना', 'desc': 'सरकारी प्रमाणपत्र के साथ मुफ्त कौशल विकास प्रशिक्षण'},
    'mr': {'title': 'PMKVY – पंतप्रधान कौशल विकास योजना', 'desc': 'सरकारी प्रमाणपत्रासह मोफत कौशल विकास प्रशिक्षण'},
    'tag': 'Skill',
  },
  {
    'cat': 'skill', 'icon': Icons.code, 'color': Colors.blue,
    'en': {'title': 'NASSCOM – IT Skill Certification', 'desc': 'IT industry skill certification for fresh graduates'},
    'hi': {'title': 'NASSCOM – IT कौशल प्रमाणन', 'desc': 'नए स्नातकों के लिए IT उद्योग कौशल प्रमाणन'},
    'mr': {'title': 'NASSCOM – IT कौशल प्रमाणन', 'desc': 'नवीन पदवीधरांसाठी IT उद्योग कौशल प्रमाणन'},
    'tag': 'Skill',
  },
  {
    'cat': 'skill', 'icon': Icons.eco, 'color': Colors.green,
    'en': {'title': 'NIOS – National Institute of Open Schooling', 'desc': 'Open learning certificates and vocational courses'},
    'hi': {'title': 'NIOS – राष्ट्रीय मुक्त विद्यालय संस्थान', 'desc': 'मुक्त शिक्षा प्रमाणपत्र और व्यावसायिक कोर्स'},
    'mr': {'title': 'NIOS – राष्ट्रीय मुक्त शालेय संस्था', 'desc': 'मुक्त शिक्षण प्रमाणपत्रे आणि व्यावसायिक अभ्यासक्रम'},
    'tag': 'Skill',
  },
  {
    'cat': 'scholarship', 'icon': Icons.emoji_events, 'color': Colors.orange,
    'en': {'title': 'NSP – National Scholarship Portal', 'desc': 'All government scholarships at one place for all students'},
    'hi': {'title': 'NSP – राष्ट्रीय छात्रवृत्ति पोर्टल', 'desc': 'सभी छात्रों के लिए एक जगह पर सभी सरकारी छात्रवृत्तियां'},
    'mr': {'title': 'NSP – राष्ट्रीय शिष्यवृत्ती पोर्टल', 'desc': 'सर्व विद्यार्थ्यांसाठी एकाच ठिकाणी सर्व सरकारी शिष्यवृत्ती'},
    'tag': 'Scholarship',
  },
  {
    'cat': 'scholarship', 'icon': Icons.volunteer_activism, 'color': Colors.purple,
    'en': {'title': 'Vidyalakshmi – Education Loan Portal', 'desc': 'Single window for education loans from all banks'},
    'hi': {'title': 'विद्यालक्ष्मी – शिक्षा ऋण पोर्टल', 'desc': 'सभी बैंकों से शिक्षा ऋण के लिए एकल खिड़की'},
    'mr': {'title': 'विद्यालक्ष्मी – शिक्षण कर्ज पोर्टल', 'desc': 'सर्व बँकांकडून शिक्षण कर्जासाठी एकल खिडकी'},
    'tag': 'Scholarship',
  },
  {
    'cat': 'scholarship', 'icon': Icons.star, 'color': Colors.red,
    'en': {'title': 'Mahadbt – Maharashtra Scholarship Portal', 'desc': 'All Maharashtra government scholarships for students'},
    'hi': {'title': 'Mahadbt – महाराष्ट्र छात्रवृत्ति पोर्टल', 'desc': 'छात्रों के लिए सभी महाराष्ट्र सरकार की छात्रवृत्तियां'},
    'mr': {'title': 'Mahadbt – महाराष्ट्र शिष्यवृत्ती पोर्टल', 'desc': 'विद्यार्थ्यांसाठी सर्व महाराष्ट्र सरकारी शिष्यवृत्ती'},
    'tag': 'Scholarship',
  },
];

// ─────────────────────────────────────────────────────────────
// HOME SCREEN
// ─────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  /// Optional callbacks so main.dart can toggle theme app-wide
  final ThemeMode? themeMode;
  final VoidCallback? onThemeToggle;

  const HomeScreen({super.key, this.themeMode, this.onThemeToggle});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ── State
  String _lang        = 'en';
  bool   _isDark      = false;
  Map<String, dynamic> _stats = {};
  List<dynamic> _announcements = [];
  bool  _loadingStats = true;
  String _selectedCat = 'all';

  // ── Refresh timers
  Timer? _statsTimer;
  Timer? _annTimer;

  String t(String key) => kT[_lang]?[key] ?? kT['en']![key] ?? key;

  @override
  void initState() {
    super.initState();
    if (widget.themeMode != null) {
      _isDark = widget.themeMode == ThemeMode.dark;
    }
    _loadStats();
    _loadAnnouncements();
    // Auto-refresh: stats every 60s, announcements every 5min — same as web
    _statsTimer = Timer.periodic(const Duration(seconds: 60), (_) => _loadStats());
    _annTimer   = Timer.periodic(const Duration(minutes: 5),  (_) => _loadAnnouncements());
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    _annTimer?.cancel();
    super.dispose();
  }

  // ── API calls (exact same endpoints as web)
  Future<void> _loadStats() async {
    try {
      final data = await ApiService.getPublicStats();
      if (mounted) setState(() { _stats = data; _loadingStats = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<void> _loadAnnouncements() async {
    try {
      final data = await ApiService.getAnnouncements();
      if (mounted) setState(() {
        _announcements = data.isNotEmpty ? data : _defaultAnnouncements;
      });
    } catch (_) {
      if (mounted) setState(() => _announcements = _defaultAnnouncements);
    }
  }

  List get _defaultAnnouncements => [
    {'message': '📢 All universities: upload degree certificates before 31st May 2026. Helpdesk: helpdesk@blockverify.gov.in', 'message_hi': '📢 सभी विश्वविद्यालयों से अनुरोध: 31 मई 2026 से पहले प्रमाणपत्र अपलोड करें।', 'message_mr': '📢 सर्व विद्यापीठांना विनंती: 31 मे 2026 पूर्वी प्रमाणपत्रे अपलोड करावीत.', 'priority': 'important'},
    {'message': '🔒 BlockVerify Portal is now secured with Ethereum Blockchain — All records are tamper-proof', 'message_hi': '🔒 ब्लॉकवेरिफाई पोर्टल अब एथेरियम ब्लॉकचेन से सुरक्षित है', 'message_mr': '🔒 ब्लॉकव्हेरिफाय पोर्टल आता इथेरियम ब्लॉकचेनने सुरक्षित आहे', 'priority': 'normal'},
    {'message': '🏫 500+ new colleges registered this month — Certificate verification is now faster than ever', 'message_hi': '🏫 इस महीने 500+ नए कॉलेज पंजीकृत — सत्यापन अब पहले से तेज़', 'message_mr': '🏫 या महिन्यात 500+ नवीन महाविद्यालये नोंदणीकृत', 'priority': 'normal'},
    {'message': '⚡ New Feature: QR Code scanning for instant certificate verification is now live!', 'message_hi': '⚡ नई सुविधा: QR कोड स्कैनिंग से तत्काल सत्यापन अब उपलब्ध!', 'message_mr': '⚡ नवीन वैशिष्ट्य: QR कोड स्कॅनिंगद्वारे तात्काळ पडताळणी आता उपलब्ध!', 'priority': 'normal'},
  ];

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
    widget.onThemeToggle?.call();
  }

  void _setLang(String lang) => setState(() => _lang = lang);

  void _goTo(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  List<Map<String, dynamic>> get _filteredSchemes =>
      _selectedCat == 'all' ? kSchemes : kSchemes.where((s) => s['cat'] == _selectedCat).toList();

  // ─────────────────────────────── BUILD ──────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = _isDark;
    final bg     = isDark ? const Color(0xFF0F172A) : const Color(0xFFF0F4F8);
    final bg2    = isDark ? const Color(0xFF1E293B) : Colors.white;

    return Theme(
      data: isDark ? ThemeData.dark().copyWith(
        scaffoldBackgroundColor: bg,
        cardColor: bg2,
        colorScheme: const ColorScheme.dark().copyWith(primary: const Color(0xFF3B82F6)),
      ) : ThemeData.light().copyWith(
        scaffoldBackgroundColor: bg,
        cardColor: bg2,
        colorScheme: const ColorScheme.light().copyWith(primary: const Color(0xFF1A3A6B)),
      ),
      child: Scaffold(
        drawer: _buildDrawer(isDark, bg2),
        body: CustomScrollView(
          slivers: [
            _buildAppBar(isDark),
            SliverToBoxAdapter(child: _buildGovBar(isDark)),
            SliverToBoxAdapter(child: _buildHeader(isDark, bg2)),
            SliverToBoxAdapter(child: _buildNavBar(isDark)),
            SliverToBoxAdapter(child: _buildHero()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Notice Ticker
                    _TickerBar(announcements: _announcements, lang: _lang),
                    const SizedBox(height: 20),
                    // Stats
                    _buildStats(isDark, bg2),
                    const SizedBox(height: 24),
                    // Verify Card
                    _buildVerifyCard(isDark, bg2),
                    const SizedBox(height: 24),
                    // How it Works
                    _buildHowItWorks(isDark, bg2),
                    const SizedBox(height: 24),
                    // Schemes
                    _buildSectionTitle(t('schemes_t'), Icons.school, isDark),
                    const SizedBox(height: 14),
                    _buildCategoryTabs(isDark, bg2),
                    const SizedBox(height: 12),
                    _buildSchemesList(isDark, bg2),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            // Footer
            SliverToBoxAdapter(child: _buildFooter()),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────── APPBAR ─────────────────────────────
  Widget _buildAppBar(bool isDark) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: const Color(0xFF0F2550),
      expandedHeight: 0,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: const Text('BlockVerify',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(3),
        child: Container(height: 3, color: const Color(0xFFF97316)),
      ),
      actions: [
        TextButton.icon(
          onPressed: () => _goTo(const LoginScreen()),
          icon: const Icon(Icons.login, color: Colors.white70, size: 16),
          label: const Text('Login', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ),
      ],
    );
  }

  // ─────────────────────────────── GOV BAR ────────────────────────────
  Widget _buildGovBar(bool isDark) {
    final barBg  = isDark ? const Color(0xFF0F172A) : const Color(0xFF0F2550);
    final txtClr = Colors.white.withOpacity(0.8);

    return Container(
      color: barBg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(t('govbar'),
                style: TextStyle(color: txtClr, fontSize: 10.5),
                overflow: TextOverflow.ellipsis),
          ),
          // Language switcher
          Row(
            mainAxisSize: MainAxisSize.min,
            children: ['en', 'hi', 'mr'].map((l) {
              final labels = {'en': 'EN', 'hi': 'हिं', 'mr': 'मरा'};
              final active = _lang == l;
              return GestureDetector(
                onTap: () => _setLang(l),
                child: Container(
                  margin: const EdgeInsets.only(left: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFFF97316) : Colors.white.withOpacity(0.1),
                    border: Border.all(
                      color: active ? const Color(0xFFF97316) : Colors.white.withOpacity(0.2),
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(labels[l]!,
                      style: TextStyle(
                        color: active ? Colors.white : Colors.white.withOpacity(0.8),
                        fontSize: 10, fontWeight: FontWeight.w600,
                      )),
                ),
              );
            }).toList(),
          ),
          const SizedBox(width: 8),
          // Theme toggle
          GestureDetector(
            onTap: _toggleTheme,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_isDark ? Icons.wb_sunny : Icons.nightlight_round,
                      color: Colors.white70, size: 12),
                  const SizedBox(width: 4),
                  Text(_isDark ? 'Light' : 'Dark',
                      style: const TextStyle(color: Colors.white70, fontSize: 10)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────── HEADER ─────────────────────────────
  Widget _buildHeader(bool isDark, Color bg2) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg2,
        border: const Border(bottom: BorderSide(color: Color(0xFFF97316), width: 4)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12)],
      ),
      child: Row(
        children: [
          // Emblem
          Container(
            width: 52, height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFF1A3A6B), shape: BoxShape.circle,
            ),
            child: const Icon(Icons.account_balance, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('site_title'),
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1A3A6B),
                    )),
                const SizedBox(height: 2),
                Text(t('site_sub'),
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
          // Admin button
          GestureDetector(
            onTap: () => _goTo(const LoginScreen()),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1A3A6B),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.admin_panel_settings, color: Colors.white, size: 14),
                  const SizedBox(width: 5),
                  Text(t('admin_btn'),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────── NAV BAR ────────────────────────────
  Widget _buildNavBar(bool isDark) {
    final navBg = isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3A6B);
    final navItems = [
      {'key': 'nav_home',    'page': null},
      {'key': 'nav_verify',  'page': const StudentScreen()},
      {'key': 'nav_degrees', 'page': const DegreesScreen()},
      {'key': 'nav_chain',   'page': const BlockchainScreen()},
    ];
    return Container(
      color: navBg,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: navItems.map((item) {
            final isHome = item['page'] == null;
            return GestureDetector(
              onTap: () {
                if (item['page'] != null) _goTo(item['page'] as Widget);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isHome ? const Color(0xFFF97316) : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  t(item['key'] as String),
                  style: TextStyle(
                    color: isHome ? Colors.white : Colors.white.withOpacity(0.75),
                    fontSize: 13, fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ─────────────────────────────── HERO ────────────────────────────────
  Widget _buildHero() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A3A6B), Color(0xFF0F2550), Color(0xFF1A3A6B)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        children: [
          Text(t('hero_title'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(t('hero_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.85), fontSize: 13, height: 1.6)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
            children: [
              _heroBadge(Icons.shield, t('badge1')),
              _heroBadge(Icons.bolt, t('badge2')),
              _heroBadge(Icons.account_balance, t('badge3')),
              _heroBadge(Icons.public, t('badge4')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroBadge(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.12),
      border: Border.all(color: Colors.white.withOpacity(0.2)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: Colors.white, size: 13),
      const SizedBox(width: 5),
      Text(label,
          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
    ]),
  );

  // ─────────────────────────────── STATS ───────────────────────────────
  Widget _buildStats(bool isDark, Color bg2) {
    final stats = [
      {'num': _stats['totalCertificates'],   'key': 'stat1', 'clr': const Color(0xFF1A3A6B), 'suffix': '+'},
      {'num': _stats['totalInstitutions'],   'key': 'stat2', 'clr': const Color(0xFFF97316), 'suffix': ''},
      {'num': _stats['verificationAccuracy'],'key': 'stat3', 'clr': const Color(0xFF047857), 'suffix': '%'},
      {'num': _stats['fakeCertificates'],    'key': 'stat4', 'clr': const Color(0xFFB91C1C), 'suffix': ''},
    ];
    return GridView.count(
      crossAxisCount: 2, shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.7,
      children: stats.map((s) {
        final color = s['clr'] as Color;
        final num   = s['num'];
        final label = t(s['key'] as String);
        final sfx   = s['suffix'] as String;
        return Container(
          decoration: BoxDecoration(
            color: bg2,
            borderRadius: BorderRadius.circular(8),
            border: Border(top: BorderSide(color: color, width: 3)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            _loadingStats
                ? Container(
              width: 60, height: 22,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE8EDF3),
                borderRadius: BorderRadius.circular(4),
              ),
            )
                : Text(
                num != null ? '$num$sfx' : '--',
                style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFF93C5FD) : color,
                )),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
          ]),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────── VERIFY CARD ─────────────────────────
  Widget _buildVerifyCard(bool isDark, Color bg2) {
    return Container(
      decoration: BoxDecoration(
        color: bg2,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16)],
      ),
      child: Column(
        children: [
          // Header strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFF97316),
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(8), topRight: Radius.circular(8)),
            ),
            child: Row(children: [
              const Icon(Icons.manage_search, color: Colors.white),
              const SizedBox(width: 10),
              Text(t('v_header'),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ]),
          ),
          // Body
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('v_desc'),
                    style: TextStyle(
                      fontSize: 13, height: 1.6,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    )),
                const SizedBox(height: 18),
                // Upload area (tappable dashed box)
                GestureDetector(
                  onTap: () => _goTo(const StudentScreen()),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                    ),
                    child: Column(children: [
                      Icon(Icons.cloud_upload_outlined,
                          size: 40,
                          color: isDark ? const Color(0xFF3B82F6) : const Color(0xFF1A3A6B)),
                      const SizedBox(height: 10),
                      Text(t('upload_btn'),
                          style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1A3A6B),
                          )),
                      const SizedBox(height: 4),
                      Text('PDF, JPG, PNG — Max 10MB',
                          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                // Verify button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A3A6B),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    icon: const Icon(Icons.shield, color: Colors.white),
                    label: Text(t('upload_btn'),
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                    onPressed: () => _goTo(const StudentScreen()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────── HOW IT WORKS ────────────────────────
  Widget _buildHowItWorks(bool isDark, Color bg2) {
    final steps = [
      {'icon': Icons.upload_file, 'title': t('how1_t'), 'desc': t('how1_d')},
      {'icon': Icons.link,        'title': t('how2_t'), 'desc': t('how2_d')},
      {'icon': Icons.check_circle,'title': t('how3_t'), 'desc': t('how3_d')},
    ];
    return Column(
      children: steps.map((step) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg2,
          borderRadius: BorderRadius.circular(8),
          border: const Border(left: BorderSide(color: Color(0xFFF97316), width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
        ),
        child: Row(children: [
          Icon(step['icon'] as IconData, color: const Color(0xFFF97316), size: 28),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(step['title'] as String,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 3),
            Text(step['desc'] as String,
                style: TextStyle(
                  fontSize: 12, height: 1.5,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                )),
          ])),
        ]),
      )).toList(),
    );
  }

  // ─────────────────────────────── SECTION TITLE ───────────────────────
  Widget _buildSectionTitle(String title, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF97316), width: 2))),
      child: Row(children: [
        Icon(icon,
            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1A3A6B), size: 20),
        const SizedBox(width: 10),
        Text(title,
            style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1A3A6B),
            )),
      ]),
    );
  }

  // ─────────────────────────────── CATEGORY TABS ───────────────────────
  Widget _buildCategoryTabs(bool isDark, Color bg2) {
    final tabs = [
      {'id': 'all',        'key': 'tab_all'},
      {'id': 'btech',      'key': 'tab_btech'},
      {'id': 'diploma',    'key': 'tab_diploma'},
      {'id': 'medical',    'key': 'tab_medical'},
      {'id': 'arts',       'key': 'tab_arts'},
      {'id': 'skill',      'key': 'tab_skill'},
      {'id': 'scholarship','key': 'tab_schol'},
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final tab    = tabs[i];
          final active = _selectedCat == tab['id'];
          return GestureDetector(
            onTap: () => setState(() => _selectedCat = tab['id']!),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active
                    ? const Color(0xFF1A3A6B)
                    : bg2,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active
                      ? const Color(0xFF1A3A6B)
                      : isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Text(t(tab['key']!),
                  style: TextStyle(
                    color: active
                        ? Colors.white
                        : isDark ? Colors.grey[300] : Colors.grey[700],
                    fontSize: 12, fontWeight: FontWeight.w600,
                  )),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────────────── SCHEMES LIST ────────────────────────
  Widget _buildSchemesList(bool isDark, Color bg2) {
    return Column(
      children: _filteredSchemes.map((scheme) {
        final color = scheme['color'] as Color;
        final info  = (scheme[_lang] ?? scheme['en']) as Map<String, String>;
        return GestureDetector(
          onTap: () {/* URL launcher can be added here */},
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bg2,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
            ),
            child: Row(children: [
              // Icon box
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(scheme['icon'] as IconData, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              // Content
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(info['title'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 3),
                Text(info['desc'] ?? '',
                    style: TextStyle(
                      fontSize: 11.5, height: 1.4,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    )),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE8EDF3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(scheme['tag'] as String,
                      style: TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1A3A6B),
                      )),
                ),
              ])),
              Icon(Icons.arrow_forward_ios,
                  size: 14,
                  color: isDark ? Colors.grey[600] : Colors.grey[400]),
            ]),
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────── FOOTER ──────────────────────────────
  Widget _buildFooter() {
    const footBg = Color(0xFF1A3A6B);
    const txtClr = Colors.white70;
    const hdrClr = Colors.white;

    final links = [
      {'label': t('fl1'), 'page': const StudentScreen()},
      {'label': t('fl2'), 'page': const DegreesScreen()},
      {'label': t('fl4'), 'page': const BlockchainScreen()},
    ];

    return Container(
      color: footBg,
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
      child: Column(children: [
        // About
        Text('BlockVerify', style: const TextStyle(color: hdrClr, fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 8),
        Text(t('footer_abt'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: txtClr, fontSize: 12, height: 1.6)),
        const SizedBox(height: 20),
        // Quick Links row
        Text(t('footer_links'),
            style: const TextStyle(color: hdrClr, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16, runSpacing: 4, alignment: WrapAlignment.center,
          children: links.map((l) => GestureDetector(
            onTap: () => _goTo(l['page'] as Widget),
            child: Text(l['label'] as String,
                style: const TextStyle(color: txtClr, fontSize: 12,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white38)),
          )).toList(),
        ),
        const SizedBox(height: 20),
        // Contact
        Text(t('footer_cont'),
            style: const TextStyle(color: hdrClr, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 6),
        const Text('helpdesk@blockverify.gov.in',
            style: TextStyle(color: txtClr, fontSize: 12)),
        const Text('1800-XXX-XXXX (Toll Free)',
            style: TextStyle(color: txtClr, fontSize: 12)),
        const SizedBox(height: 20),
        // Divider + Copyright
        const Divider(color: Colors.white24),
        const SizedBox(height: 10),
        Text(t('footer_copy'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: txtClr, fontSize: 11)),
        const SizedBox(height: 4),
        Text(t('footer_tech'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 10.5)),
        const SizedBox(height: 4),
      ]),
    );
  }

  // ─────────────────────────────── DRAWER ──────────────────────────────
  Widget _buildDrawer(bool isDark, Color bg2) {
    return Drawer(
      backgroundColor: bg2,
      child: Column(children: [
        DrawerHeader(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1A3A6B), Color(0xFF0F2550)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.account_balance, color: Colors.white, size: 26),
              ),
              const SizedBox(height: 10),
              const Text('BlockVerify',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('National Certificate Portal',
                  style: TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        ),
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            _drawerTile(Icons.home,                t('nav_home'),    null,                  isActive: true),
            _drawerTile(Icons.verified_user,       t('nav_verify'),  const StudentScreen()),
            _drawerTile(Icons.school,              t('nav_degrees'), const DegreesScreen()),
            _drawerTile(Icons.link,                t('nav_chain'),   const BlockchainScreen()),
            _drawerTile(Icons.admin_panel_settings,'Admin Panel',    const AdminScreen()),
          ]),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.login, color: Color(0xFF1A3A6B)),
          title: Text(t('admin_btn'),
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: Color(0xFF1A3A6B), fontSize: 13)),
          onTap: () { Navigator.pop(context); _goTo(const LoginScreen()); },
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _drawerTile(IconData icon, String label, Widget? page, {bool isActive = false}) {
    return ListTile(
      leading: Icon(icon,
          color: isActive ? const Color(0xFFF97316) : Colors.grey[600]),
      title: Text(label,
          style: TextStyle(
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive ? const Color(0xFF1A3A6B) : null,
            fontSize: 13,
          )),
      selected: isActive,
      onTap: () {
        Navigator.pop(context);
        if (page != null) _goTo(page);
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────
// AUTO-SCROLLING TICKER BAR  (matches CSS marquee animation)
// ─────────────────────────────────────────────────────────────
class _TickerBar extends StatefulWidget {
  final List<dynamic> announcements;
  final String lang;

  const _TickerBar({required this.announcements, required this.lang});

  @override
  State<_TickerBar> createState() => _TickerBarState();
}

class _TickerBarState extends State<_TickerBar> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double>    _anim;
  final _scrollKey = GlobalKey();

  // We'll auto-cycle items with a timer (clean mobile UX)
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.announcements.isEmpty) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        setState(() => _idx = (_idx + 1) % widget.announcements.length);
      }
    });
  }

  @override
  void didUpdateWidget(_TickerBar old) {
    super.didUpdateWidget(old);
    if (old.announcements.length != widget.announcements.length) {
      _idx = 0;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _getMessage(Map ann) {
    if (widget.lang == 'hi' && ann['message_hi'] != null) return ann['message_hi'];
    if (widget.lang == 'mr' && ann['message_mr'] != null) return ann['message_mr'];
    return ann['message'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.announcements.isEmpty) return const SizedBox.shrink();

    final ann      = widget.announcements[_idx % widget.announcements.length];
    final msg      = _getMessage(ann as Map);
    final priority = ann['priority'] ?? 'normal';
    final dotColor = priority == 'important'
        ? Colors.red
        : priority == 'urgent'
        ? Colors.red
        : Colors.blue;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: Container(
        key: ValueKey(_idx),
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3CD),
          border: Border.all(color: const Color(0xFFFFC107)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(children: [
          // LIVE label
          Container(
            height: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(5), bottomLeft: Radius.circular(5)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.campaign, color: Colors.white, size: 13),
              const SizedBox(width: 4),
              const Text('LIVE',
                  style: TextStyle(
                      color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
            ]),
          ),
          // Dot
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Container(
              width: 6, height: 6,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
          ),
          // Message (scrolling if overflow)
          Expanded(
            child: Text(msg,
                style: const TextStyle(fontSize: 12, color: Color(0xFF4A5568)),
                overflow: TextOverflow.ellipsis),
          ),
          // Next button
          GestureDetector(
            onTap: () => setState(() {
              _idx = (_idx + 1) % widget.announcements.length;
              _startTimer();
            }),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.navigate_next, size: 20, color: Color(0xFF4A5568)),
            ),
          ),
        ]),
      ),
    );
  }
}