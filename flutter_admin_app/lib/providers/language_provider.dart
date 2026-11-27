import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  String _currentLanguage = 'en'; // 'en', 'kn', 'hi'
  String? _adminUid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _firestoreSub;

  String get currentLanguage => _currentLanguage;

  static const Map<String, String> languageNames = {
    'en': 'English (Official / Recommended)',
    'kn': 'ಕನ್ನಡ (Kannada)',
    'hi': 'हिन्दी (Hindi)',
  };

  LanguageProvider() {
    _loadLanguagePreference();
  }

  @override
  void dispose() {
    _firestoreSub?.cancel();
    super.dispose();
  }

  void setAdminUid(String? uid) {
    if (_adminUid == uid) return;
    _adminUid = uid;
    _firestoreSub?.cancel();

    if (uid != null && uid.isNotEmpty) {
      _listenToFirestore(uid);
    }
  }

  Future<void> _loadLanguagePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('lms_lang_pref') ?? 'en';
      if (_currentLanguage != saved) {
        _currentLanguage = saved;
        notifyListeners();
      }
    } catch (_) {}
  }

  void _listenToFirestore(String uid) {
    try {
      _firestoreSub = FirebaseFirestore.instance
          .collection('Admin')
          .doc(uid)
          .snapshots()
          .listen((snap) async {
        if (snap.exists && snap.data() != null) {
          final pref = snap.data()?['languagePreference'] as String?;
          if (pref != null && (pref == 'en' || pref == 'kn' || pref == 'hi')) {
            if (_currentLanguage != pref) {
              _currentLanguage = pref;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('lms_lang_pref', pref);
              notifyListeners();
            }
          }
        }
      });
    } catch (e) {
      debugPrint('[LanguageProvider] Firestore listen error: $e');
    }
  }

  Future<void> setLanguage(String langCode) async {
    if (langCode != 'en' && langCode != 'kn' && langCode != 'hi') return;
    if (_currentLanguage == langCode) return;

    _currentLanguage = langCode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lms_lang_pref', langCode);

      if (_adminUid != null && _adminUid!.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('Admin')
            .doc(_adminUid)
            .update({'languagePreference': langCode});
      }
    } catch (e) {
      debugPrint('[LanguageProvider] Error saving language: $e');
    }
  }

  /// Translation Lookup (Exact match with Web Admin(UI).html)
  String t(String key, [String? fallback]) {
    final langMap = translations[_currentLanguage];
    if (langMap != null && langMap.containsKey(key)) {
      return langMap[key]!;
    }
    final enMap = translations['en'];
    if (enMap != null && enMap.containsKey(key)) {
      return enMap[key]!;
    }
    return fallback ?? key;
  }

  static const Map<String, Map<String, String>> translations = {
    'en': {
      'sidebar_dash': 'Dashboard',
      'sidebar_books': 'Books',
      'sidebar_users': 'Users',
      'sidebar_admin': 'Admin',
      'sidebar_subadmin': 'Sub Admin',
      'sidebar_user': 'User',
      'sidebar_master': 'Master File',
      'sidebar_settings': 'Settings',
      'header_noti': 'Notifications',
      'header_profile': 'My Profile',
      'header_signout': 'Sign Out',
      'dash_total_books': 'Total Books',
      'dash_total_users': 'Total Users',
      'dash_branch_members': 'Total Users',
      'dash_admin': 'Admin',
      'dash_subadmin': 'Sub Admin',
      'dash_user': 'Users',
      'dash_issued_books': 'Issued Books',
      'dash_story_books': 'Story & Comic Books',
      'panel_lib_uses': 'Library Uses',
      'panel_revenue': 'Revenue',
      'panel_issued': 'Issued Books',
      'panel_ledger': 'Recent Ledger Transactions',
      'btn_add_sub': 'Add Sub Admin',
      'btn_edit_profile': 'Edit Profile',
      'btn_change_photo': 'Change Photo',
      'btn_change_banner': 'Change Banner',
      'btn_cancel': 'Cancel',
      'btn_save_changes': 'Save Changes',
      'modal_edit_profile': 'Edit Profile',
      'modal_pic_title': 'Profile Picture',
      'modal_banner_title': 'Banner Image',
      'modal_add_sub': 'Add Sub Admin',
      'manage_db_books': 'Books',
      'add_new_book': 'Add New Book',
      'book_title_lbl': 'Book Title',
      'book_qty_lbl': 'Quantity / Copies',
      'author_name_lbl': 'Author Name',
      'book_desc_lbl': 'Describe the Book',
      'cover_img_lbl': 'Cover Image',
      'btn_add_db': 'Add',
      'book_db': 'Book Collection',
      'search_books': 'Filter by title, author, or status...',
      'th_book_details': 'Book Details',
      'th_author': 'Author Name',
      'th_status': 'Status',
      'th_actions': 'Actions',
      'fetching_books': 'Fetching Books...',
      'no_books_found': 'No Books Found',
      'course_materials': 'Course Materials',
      'year_1': 'Year 1',
      'year_2': 'Year 2',
      'year_3': 'Year 3',
      'sem_1': 'Semester 1',
      'sem_2': 'Semester 2',
      'sem_3': 'Semester 3',
      'sem_4': 'Semester 4',
      'sem_5': 'Semester 5',
      'sem_6': 'Semester 6',
      'attach_file': 'Attach File',
      'reg_members_dir': 'Registered Members Directory',
      'admin_dir': 'Admin Directory',
      'subadmin_dir': 'Sub Admin Directory',
      'user_dir': 'User Directory',
      'th_name': 'Name',
      'th_username': 'Username / Email & Course',
      'th_role': 'Role',
      'th_view_users': 'View Users',
      'no_users_found': 'No Users Found in Your Branch',
      'my_profile_title': 'My Profile',
      'sys_settings': 'System Settings',
      'stat_master_files': 'Master Files',
      'stat_admin': 'Admin',
      'due_books': 'Due Soon Books',
      'book_requests': 'Book Requests',
      'all_due_books': 'All Due Books',
      'check_updates': 'Check for Updates',
      'language_selection': 'Language Selection',
      'dark_mode': 'Dark Mode',
      'appearance': 'Appearance',
      'app_security': 'App Security',
    },
    'hi': {
      'sidebar_dash': 'डैशबोर्ड',
      'sidebar_books': 'किताबें',
      'sidebar_users': 'उपयोगकर्ता',
      'sidebar_admin': 'एडमिन',
      'sidebar_subadmin': 'सब एडमिन',
      'sidebar_user': 'उपयोगकर्ता',
      'sidebar_master': 'मास्टर फ़ाइल',
      'sidebar_settings': 'सेटिंग्स',
      'header_noti': 'सूचनाएं',
      'header_profile': 'मेरी प्रोफ़ाइल',
      'header_signout': 'साइन आउट',
      'dash_total_books': 'कुल किताबें',
      'dash_total_users': 'कुल उपयोगकर्ता',
      'dash_branch_members': 'कुल उपयोगकर्ता',
      'dash_admin': 'एडमिन',
      'dash_subadmin': 'सब एडमिन',
      'dash_user': 'उपयोगकर्ता',
      'dash_issued_books': 'जारी किताबें',
      'dash_story_books': 'कहानी और कॉमिक किताबें',
      'panel_lib_uses': 'पुस्तकालय उपयोग',
      'panel_revenue': 'राजस्व',
      'panel_issued': 'जारी किताबें',
      'panel_ledger': 'हाल के लेनदेन',
      'btn_add_sub': 'सब एडमिन जोड़ें',
      'btn_edit_profile': 'प्रोफ़ाइल संपादित करें',
      'btn_change_photo': 'फोटो बदलें',
      'btn_change_banner': 'बैनर बदलें',
      'btn_cancel': 'रद्द करें',
      'btn_save_changes': 'परिवर्तन सहेजें',
      'modal_edit_profile': 'प्रोफ़ाइल संपादित करें',
      'modal_pic_title': 'प्रोफ़ाइल चित्र',
      'modal_banner_title': 'बैनर चित्र',
      'modal_add_sub': 'सब एडमिन जोड़ें',
      'manage_db_books': 'किताबें',
      'add_new_book': 'नई किताब जोड़ें',
      'book_title_lbl': 'किताब का शीर्षक',
      'book_qty_lbl': 'प्रतियां / मात्रा',
      'author_name_lbl': 'लेखक का नाम',
      'book_desc_lbl': 'किताब का वर्णन करें',
      'cover_img_lbl': 'कवर छवि',
      'btn_add_db': 'जोड़ें',
      'book_db': 'किताबें',
      'search_books': 'शीर्षक, लेखक, या स्थिति से फ़िल्टर करें...',
      'th_book_details': 'किताब का विवरण',
      'th_author': 'लेखक का नाम',
      'th_status': 'स्थिति',
      'th_actions': 'कार्रवाई',
      'fetching_books': 'किताबें प्राप्त की जा रही हैं...',
      'no_books_found': 'कोई किताब नहीं मिली',
      'course_materials': 'पाठ्यक्रम सामग्री',
      'year_1': 'वर्ष 1',
      'year_2': 'वर्ष 2',
      'year_3': 'वर्ष 3',
      'sem_1': 'सेमेस्टर 1',
      'sem_2': 'सेमेस्टर 2',
      'sem_3': 'सेमेस्टर 3',
      'sem_4': 'सेमेस्टर 4',
      'sem_5': 'सेमेस्टर 5',
      'sem_6': 'सेमेस्टर 6',
      'attach_file': 'फ़ाइल संलग्न करें',
      'reg_members_dir': 'पंजीकृत सदस्य निर्देशिका',
      'admin_dir': 'एडमिन निर्देशिका',
      'subadmin_dir': 'सब एडमिन निर्देशिका',
      'user_dir': 'उपयोगकर्ता निर्देशिका',
      'th_name': 'नाम',
      'th_username': 'उपयोगकर्ता नाम / ईमेल और कोर्स',
      'th_role': 'भूमिका',
      'th_view_users': 'उपयोगकर्ता देखें',
      'no_users_found': 'आपकी शाखा में कोई उपयोगकर्ता नहीं मिला',
      'my_profile_title': 'मेरी प्रोफ़ाइल',
      'sys_settings': 'सिस्टम सेटिंग्स',
      'stat_master_files': 'मास्टर फाइलें',
      'stat_admin': 'एडमिन',
      'due_books': 'जल्द देय किताबें',
      'book_requests': 'पुस्तक अनुरोध',
      'all_due_books': 'सभी देय किताबें',
      'check_updates': 'अपडेट की जांच करें',
      'language_selection': 'भाषा चयन',
      'dark_mode': 'डार्क मोड',
      'appearance': 'दिखावट',
      'app_security': 'ऐप सुरक्षा',
    },
    'kn': {
      'sidebar_dash': 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್',
      'sidebar_books': 'ಪುಸ್ತಕಗಳು',
      'sidebar_users': 'ಬಳಕೆದಾರರು',
      'sidebar_admin': 'ಅಡ್ಮಿನ್',
      'sidebar_subadmin': 'ಸಬ್ ಅಡ್ಮಿನ್',
      'sidebar_user': 'ಯೂಸರ್',
      'sidebar_master': 'ಮಾಸ್ಟರ್ ಫೈಲ್',
      'sidebar_settings': 'ಸೆಟ್ಟಿಂಗ್ಸ್',
      'header_noti': 'ನೋಟಿಫಿಕೇಶನ್‌ಗಳು',
      'header_profile': 'ನನ್ನ ಪ್ರೊಫೈಲ್',
      'header_signout': 'ಸೈನ್ ಔಟ್',
      'dash_total_books': 'ಒಟ್ಟು ಪುಸ್ತಕಗಳು',
      'dash_total_users': 'ಒಟ್ಟು ಬಳಕೆದಾರರು',
      'dash_branch_members': 'ಒಟ್ಟು ಬಳಕೆದಾರರು',
      'dash_admin': 'ಅಡ್ಮಿನ್',
      'dash_subadmin': 'ಸಬ್ ಅಡ್ಮಿನ್',
      'dash_user': 'ಬಳಕೆದಾರರು',
      'dash_issued_books': 'ವಿತರಿಸಿದ ಪುಸ್ತಕಗಳು',
      'dash_story_books': 'ಕಥೆ ಮತ್ತು ಕಾಮಿಕ್ಸ್ ಪುಸ್ತಕಗಳು',
      'panel_lib_uses': 'ಲೈಬ್ರರಿ ಬಳಕೆ',
      'panel_revenue': 'ಆದಾಯ',
      'panel_issued': 'ವಿತರಿಸಿದ ಪುಸ್ತಕಗಳು',
      'panel_ledger': 'ಇತ್ತೀಚಿನ ಲೆಡ್ಜರ್ ವಹಿವಾಟುಗಳು',
      'btn_add_sub': 'ಸಬ್ ಅಡ್ಮಿನ್ ಸೇರಿಸಿ',
      'btn_edit_profile': 'ಪ್ರೊಫೈಲ್ ಎಡಿಟ್ ಮಾಡಿ',
      'btn_change_photo': 'ಫೋಟೋ ಬದಲಾಯಿಸಿ',
      'btn_change_banner': 'ಬ್ಯಾನರ್ ಬದಲಾಯಿಸಿ',
      'btn_cancel': 'ರದ್ದುಮಾಡಿ',
      'btn_save_changes': 'ಉಳಿಸಿ',
      'modal_edit_profile': 'ಪ್ರೊಫೈಲ್ ಎಡಿಟ್ ಮಾಡಿ',
      'modal_pic_title': 'ಪ್ರೊಫೈಲ್ ಫೋಟೋ',
      'modal_banner_title': 'ಬ್ಯಾನರ್ ಫೋಟೋ',
      'modal_add_sub': 'ಸಬ್ ಅಡ್ಮಿನ್ ಸೇರಿಸಿ',
      'manage_db_books': 'ಪುಸ್ತಕಗಳು',
      'add_new_book': 'ಹೊಸ ಪುಸ್ತಕ ಸೇರಿಸಿ',
      'book_title_lbl': 'ಪುಸ್ತಕದ ಶೀರ್ಷಿಕೆ / ಹೆಸರು',
      'book_qty_lbl': 'ಪ್ರತಿಗಳು / ಪ್ರಮಾಣ',
      'author_name_lbl': 'ಲೇಖಕರ ಹೆಸರು',
      'book_desc_lbl': 'ಪುಸ್ತಕದ ವಿವರಣೆ ನೀಡಿ',
      'cover_img_lbl': 'ಕವರ್ ಫೋಟೋ',
      'btn_add_db': 'ಸೇರಿಸಿ',
      'book_db': 'ಪುಸ್ತಕಗಳ ಸಂಗ್ರಹ',
      'search_books': 'ಪುಸ್ತಕ, ಲೇಖಕ ಅಥವಾ ಸ್ಥಿತಿ ಮೂಲಕ ಹುಡುಕಿ...',
      'th_book_details': 'ಪುಸ್ತಕದ ವಿವರಗಳು',
      'th_author': 'ಲೇಖಕರ ಹೆಸರು',
      'th_status': 'ಸ್ಥಿತಿ',
      'th_actions': 'ಕ್ರಿಯೆಗಳು',
      'fetching_books': 'ಪುಸ್ತಕಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'no_books_found': 'ಯಾವುದೇ ಪುಸ್ತಕಗಳು ಸಿಗಲಿಲ್ಲ',
      'course_materials': 'ಕೋರ್ಸ್ ಮೆಟೀರಿಯಲ್ಸ್',
      'year_1': 'ವರ್ಷ 1',
      'year_2': 'ವರ್ಷ 2',
      'year_3': 'ವರ್ಷ 3',
      'sem_1': 'ಸೆಮಿಸ್ಟರ್ 1',
      'sem_2': 'ಸೆಮಿಸ್ಟರ್ 2',
      'sem_3': 'ಸೆಮಿಸ್ಟರ್ 3',
      'sem_4': 'ಸೆಮಿಸ್ಟರ್ 4',
      'sem_5': 'ಸೆಮಿಸ್ಟರ್ 5',
      'sem_6': 'ಸೆಮಿಸ್ಟರ್ 6',
      'attach_file': 'ಫೈಲ್ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'reg_members_dir': 'ನೋಂದಾಯಿತ ಸದಸ್ಯರ ಪಟ್ಟಿ',
      'admin_dir': 'ಅಡ್ಮಿನ್ ಪಟ್ಟಿ',
      'subadmin_dir': 'ಸಬ್ ಅಡ್ಮಿನ್ ಪಟ್ಟಿ',
      'user_dir': 'ಯೂಸರ್ ಪಟ್ಟಿ',
      'th_name': 'ಹೆಸರು',
      'th_username': 'ಬಳಕೆದಾರ ಹೆಸರು / ಇಮೇಲ್ ಮತ್ತು ಕೋರ್ಸ್',
      'th_role': 'ರೋಲ್ (ಪಾತ್ರ)',
      'th_view_users': 'ಬಳಕೆದಾರರನ್ನು ನೋಡಿ',
      'no_users_found': 'ನಿಮ್ಮ ಬ್ರಾಂಚ್‌ನಲ್ಲಿ ಯಾವುದೇ ಬಳಕೆದಾರರು ಸಿಗಲಿಲ್ಲ',
      'my_profile_title': 'ನನ್ನ ಪ್ರೊಫೈಲ್',
      'sys_settings': 'ಸಿಸ್ಟಮ್ ಸೆಟ್ಟಿಂಗ್ಸ್',
      'stat_master_files': 'ಮಾಸ್ಟರ್ ಫೈಲ್‌ಗಳು',
      'stat_admin': 'ಅಡ್ಮಿನ್',
      'due_books': 'ಶೀಘ್ರದಲ್ಲೇ ನೀಡಬೇಕಾದ ಪುಸ್ತಕಗಳು',
      'book_requests': 'ಪುಸ್ತಕ ವಿನಂತಿಗಳು',
      'all_due_books': 'ಎಲ್ಲಾ ಬಾಕಿ ಪುಸ್ತಕಗಳು',
      'check_updates': 'ಅಪ್‌ಡೇಟ್‌ಗಳನ್ನು ಪರಿಶೀಲಿಸಿ',
      'language_selection': 'ಭಾಷೆ ಆಯ್ಕೆ',
      'dark_mode': 'ಡಾರ್ಕ್ ಮೋಡ್',
      'appearance': 'ಗೋಚರತೆ',
      'app_security': 'ಅಪ್ಲಿಕೇಶನ್ ಭದ್ರತೆ',
    },
  };
}

