/// One step of the "how to get your token" guide.
class GuideStep {
  final String title;
  final String body;

  /// Screenshot shown above the text. Missing files show a placeholder, so
  /// the guide still works before the pictures exist.
  final String? image;

  /// Optional highlighted warning under the text.
  final String? warning;

  const GuideStep(this.title, this.body, {this.image, this.warning});
}

/// Edit this list to change the guide. Put the screenshots in
/// `assets/guide/` using the file names below.
const kTokenGuideSteps = [
  GuideStep(
    'Buka Discord di browser',
    'Di laptop atau komputer, buka discord.com/app di browser, lalu login '
        'dengan akun yang ingin dipakai. Langkah ini tidak bisa dilakukan '
        'dari aplikasi HP.',
    image: 'assets/guide/step_1.png',
  ),
  GuideStep(
    'Buka Developer Tools',
    'Setelah masuk ke beranda Discord, tekan F12. Pilih tab Network, lalu '
        'klik filter Fetch/XHR.',
    image: 'assets/guide/step_2.png',
  ),
  GuideStep(
    'Munculkan request @me',
    'Klik foto profilmu di pojok kiri bawah, dan jangan ditutup dulu. Di '
        'daftar Network akan muncul request bernama @me.',
    image: 'assets/guide/step_3.png',
  ),
  GuideStep(
    'Salin token',
    'Klik request @me, lalu scroll di bagian Request Headers sampai '
        'menemukan authorization. Salin nilainya.',
    image: 'assets/guide/step_4.png',
    warning:
        'Token itu rahasia. Siapa pun yang memilikinya bisa masuk ke akunmu, '
        'jadi jangan dibagikan ke siapa pun.',
  ),
  GuideStep(
    'Tempel di Seele',
    'Kembali ke Seele, buka tab Account, tempel token di kolom Discord '
        'token, lalu tekan Connect. Selesai!',
    image: 'assets/guide/step_5.png',
  ),
];
