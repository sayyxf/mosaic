/// Local, verified daily reflections. Every entry carries its source.
/// Translations are meaning-based; verify with a trusted translation
/// before publishing (see README).
class DailyQuote {
  const DailyQuote(this.textEn, this.textTa, this.source);
  final String textEn;
  final String textTa;
  final String source;
}

const dailyQuotes = <DailyQuote>[
  DailyQuote(
    'Indeed, with hardship comes ease.',
    'நிச்சயமாக, கஷ்டத்துடன் எளிமையும் உண்டு.',
    'Qur’an 94:6 (Surah Ash-Sharh)',
  ),
  DailyQuote(
    'Verily, in the remembrance of Allah do hearts find rest.',
    'அல்லாஹ்வின் நினைவால் உள்ளங்கள் அமைதி பெறுகின்றன.',
    'Qur’an 13:28 (Surah Ar-Ra‘d)',
  ),
  DailyQuote(
    'So remember Me; I will remember you.',
    'ஆகவே என்னை நினையுங்கள்; நான் உங்களை நினைப்பேன்.',
    'Qur’an 2:152 (Surah Al-Baqarah)',
  ),
  DailyQuote(
    '…whoever relies upon Allah — then He is sufficient for him.',
    '…யார் அல்லாஹ்வை நம்பிக்கை கொள்கிறாரோ, அவருக்கு அவன் போதுமானவன்.',
    'Qur’an 65:3 (Surah At-Talaq)',
  ),
  DailyQuote(
    'Allah does not burden a soul beyond that it can bear.',
    'அல்லாஹ் எந்த உயிரின் மீதும் அதன் சக்திக்கு மீறி சுமையை ஏற்றுவதில்லை.',
    'Qur’an 2:286 (Surah Al-Baqarah)',
  ),
  DailyQuote(
    'Call upon Me; I will respond to you.',
    'என்னிடம் பிரார்த்தியுங்கள்; நான் உங்களுக்குப் பதிலளிப்பேன்.',
    'Qur’an 40:60 (Surah Ghafir)',
  ),
  DailyQuote(
    'The best of you are those who learn the Qur’an and teach it.',
    'உங்களில் சிறந்தவர் குர்ஆனைக் கற்று, கற்றுக் கொடுப்பவர் ஆவார்.',
    'Sahih al-Bukhari 5027',
  ),
];

DailyQuote quoteForDay(DateTime date) {
  final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
  return dailyQuotes[dayOfYear % dailyQuotes.length];
}
