# Zombi Salgını — durum

Üstten görünüşlü gece şehri hayatta kalma koşusu. Her koşuda tohumla yeni şehir; amaç şehrin öbür ucundaki tahliye
pistine ulaşıp telsizle helikopter çağırmak, 75 sn dayanmak ve binmek. Tek kişi ya da aynı ekranda iki kişi.

## Çalıştırma
- Oyun: Godot 4.7 ile `project.godot` (Compatibility). Pencere: `araclar\calistir.ps1 -Arglar "--resolution 1280x720"`.
- Kurallar testi: `--headless --script res://tests/test_cekirdek.gd`
- Profil ölçümü (8 profil + 2b): `--headless --script res://tests/profil.gd [-- --profil=acemi --tohum=1,2]`
- Otomatik ekran turu: `-- --oto=ekran` (araclar/ekran), `-- --oto=boyut` (iki kişi, 960x540), `-- --oto=yayin` (yayin-gorsel).

## Yapı
- `scripts/sim/`: kurallar (sabit, harita üretici, komut, dunya). Görüntüden ve girdiden bağımsız, sabit adım.
- `scripts/oyun/`: palet (renkler tek yerde), sahne (çizim, ışık, kamera), ses (kodla üretilen), arayuz, girdi.
- `scripts/ana.gd`: menü, koşu, duraklat, tezgâh, sonuç. `scripts/bot.gd`: test botu. `scripts/oto.gd`: ekran turu.

## İçerik (ilk prototip)
- 100x70 karo şehir: sokak, park, otopark, 1-2 binalı bloklar (iç duvar, iki kapı, aranacak dolaplar), iki güvenli ev
  (tezgâh), tahliye pisti. 3 silah + levye, 3 zombi türü, kapıya tahta barikat, sürüler (uyarılı), final dalgaları.
- Geliştirmeler (tezgâh, 3 parça): büyük şarjör, hızlı doldurma, kalın mont, sessiz adım.
- İki kişi: P1 WASD + fare, P2 ok tuşları + sağ Ctrl/numpad ya da oyun kolu; düşen 25 sn içinde kaldırılır.

## Çevrimiçi için not
- `Dunya.adim(dt, komutlar)` yalnız `Komut` alır; ev sahibi dünyayı koşturur, istemciler `Komut.sozluk()` gönderir.
- Ev sahibi her kare `olaylar` + oyuncu/zombi konumlarını yayınlar; istemci yalnız sahne/ses/arayüzü çalıştırır.

## Ölçümler (18.12.2026)
- Kurallar testi 38/38. Pencereli tur 1280x720: ort. 17,5 ms (57 FPS), %95 18,1 ms, 44 MB (bu makine; Intel UHD'de ölçülmedi).
- Kontrast: KUM 14,1 · BUZ 11,7 · SOLUK 7,1 · FENER 13,8 · ALARM 4,8 (hepsi ≥4,5:1). 960x540 ekranı okunur.
- Profil (8 profil, bot): son dengede 3/8 kurtuluş, koşu 2:17-5:27, en uzun boş aralık 81 sn. Ayrıntı DEGERLENDIRME.md.

## Sürüm
- Öneri: 0.1.0. README notu: "İlk sürüm: gece şehri, 3 pil + tahliye, 3 silah + levye, 3 zombi, barikat, sürüler, 1-2 kişi aynı ekran."

## Denenmeyenler / bilinen eksikler
- İnsan eliyle uzun oynanış yapılmadı; süre ve zorluk yalnız botla ölçüldü (bot koşuları 10-15 dk hedefinin altında).
- Web dışa aktarımı ve tarayıcıda çalışma denenmedi (Çıkış web'de gizli, kod hazır). Oyun kolu gerçek cihazla denenmedi.
- Intel UHD'de FPS ölçülmedi. Ses yalnız kodla üretildi; kulakla dinlenmedi.

## Son yedek
zombi-salgini_20261218-232204_teslim-ad-duzeltme.zip (yayın ekranları ekran-1..4 adına çevrildi)
