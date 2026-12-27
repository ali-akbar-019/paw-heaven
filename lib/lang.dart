import 'data.dart';

const _urdu = {
  'Find your companion.': 'اپنا ساتھی تلاش کریں۔',
  'Give them a second chance.': 'انہیں دوسرا موقع دیں۔',
  'Build a lifetime of memories.': 'زندگی بھر کی یادیں بنائیں۔',
  'Next': 'آگے',
  'Get started': 'شروع کریں',
  'Skip': 'چھوڑیں',
  'A home for every paw.': 'ہر ننھے دوست کے لیے ایک گھر۔',
  'Discover': 'تلاش',
  'Saved': 'محفوظ',
  'Applications': 'درخواستیں',
  'My applications': 'میری درخواستیں',
  'Messages': 'پیغامات',
  'Profile': 'پروفائل',
};

/// Text without an Urdu entry stays in English.
String tr(String s) => store.urdu ? _urdu[s] ?? s : s;
