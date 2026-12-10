Gambar panduan "Cara ambil token".

Taruh screenshot di folder ini dengan nama:
  step_1.png  -> buka Discord web dan login
  step_2.png  -> F12, tab Network, filter Fetch/XHR
  step_3.png  -> klik profil, request @me muncul
  step_4.png  -> header authorization (SENSOR tokennya sebelum disimpan!)
  step_5.png  -> tempel di halaman Account Seele

Nama file dan teks tiap langkah diatur di:
  lib/features/onboarding/token_guide.dart

Kalau gambar belum ada, halaman panduan menampilkan kotak kosong dengan
petunjuk nama file, jadi aplikasi tetap jalan.
