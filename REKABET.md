# Zombi Salgını — rekabet araştırması (18.12.2026)

Yapımdan önce yapıldı (`DORDUNCU-GRUP.md`, `_ortak\REKABET-INCELEMESI.md` adım 2-3). Sayfa okuma bir alt ajanla
(WebSearch + sayfa okuma); "oynadım" yazan satırlar Chrome'da gerçek girdiyle oynandı.

## Rakipler

| Ad | Platform | Döngü | Oturum | İlerleme / içerik | Kontrol, çok oyunculu | Fiyat | Yorum | Durum |
|---|---|---|---|---|---|---|---|---|
| Mini Outbreak | Tarayıcı + Android | Harabe kasabada topla, üs kur, adalar arası git | ~30 dk | Yetenek ağacı, takipçi; 7 ada | WASD + fare; tek kişi | Ücretsiz | itch 4,6/5 (5 oy), 46 yorum | sayfa okundu; karakter seçimine kadar oynadım |
| Very Normal Zombie Day | Tarayıcı | 06:00-24:00 tek gün, dinamik salgın | ~30 dk | 6 rol, 2 ücretsiz harita | Klavye/fare/dokunmatik | Ücretsiz | itch 4,9/5 (15 oy), 45 yorum | sayfa okundu; menüye kadar oynadım, harita 2,5 dk'da yüklenmedi |
| Zombie Outbreak Arena | Tarayıcı (CrazyGames) | Sonsuz arena, puanla yükselt | — | Yükseltmeler, tek mod | WASD, Q/E, Shift atılma; tek kişi | Ücretsiz | 9,4/10 (2.434 oy) | oynadım (~1 dk, gece) |
| Boxhead 2Play | Tarayıcı (eski Flash) | Dalga arenası | — | — | Aynı klavyede 2 kişi | Ücretsiz | puan yok | sayfası açılamadı |
| SAS: Zombie Assault 4 | Steam | Harita savaşı, RPG ilerleme | — | 3 sınıf, 160+ eşya, 7 harita | Çevrimiçi 4 kişi co-op | Ücretsiz | Very Positive %85 (5.145) | sayfa okundu |
| Nation Red | Steam | Arena; barikat, hayatta kalma | — | ~100 perk, 18 görev | Yerel bölünmüş ekran + çevrimiçi 4 kişi | 1,99 $ | Very Positive %90 (1.207) | sayfa okundu |
| Dead Estate | Steam | İzometrik roguelike koşular | — | ~150 silah, 10 karakter | Tek kişi | 7,99 $ | Very Positive %94 (4.092) | sayfa okundu |
| Alien Shooter | Steam | Üstten, ekranda 100'e kadar yaratık | — | RPG öğeleri | Tek kişi | 3,29 $ | Overwhelmingly Positive %95 (886) | sayfa okundu |
| Zombieland: Double Tap Road Trip | Steam | Twin-stick kampanya | — | 18+ seviye | Yerel 4 kişi, kol zorunlu | satıştan kalkmış | Mixed %55 (59) | sayfa okundu |
| Project Zomboid (türün devi) | Steam | Açık dünya hayatta kalma | — | Çok büyük | Çevrimiçi + bölünmüş ekran | 12,49 $ | Very Positive %93 (165.601) | sayfa okundu |

Kaynaklar: ryze556.itch.io/mini-outbreak · kotobog.itch.io/very-normal-zombie-day ·
crazygames.com/game/zombie-outbreak-arena · store.steampowered.com/app/678800 · /app/39800 · /app/1484720 · /app/33100 ·
/app/995430 · /app/108600 · videogamegeek.com/videogame/159972/boxhead-2play-rooms. Bakılan tarih: 18.12.2026.

## Oyuncu yorumları (ölçüm; örneklem küçük)

Okunan: Steam'de 50 yorum (5 oyun × ilk 10), itch.io'da ~86 yorum. Olumsuz filtre çoğunlukla olumlu döndürdü;
olumsuz taraf zayıf. Steam JSON ucu, Reddit ve itch etiket sayfası açılamadı.

- **Övülen:** basit, akıcı üstten nişan + silah/perk çeşidi (Nation Red ~7/10, SAS4 ~4/10); yerel co-op keyfi
  (Nation Red ~4/10); kısa, net hedefli oturum (VNZD 1, Mini Outbreak ~3/46).
- **Şikâyet:** az harita ve tekrar (SAS4 3/10, Nation Red 2/10); kontrol/arayüz/performans: envanter oyunu
  durdurmuyor, mobilde ~10 FPS, yığılan eşya takılması (Mini Outbreak ~8/46, VNZD ~6/40, Alien Shooter ~2/10
  "clunky movement"); ani ölüm ve ilerleme kaybı (Zomboid ~5/10), uyarısız güçlü canavar (VNZD 1).
- **İstenen:** daha çok mod/harita, envanter düzeni, kaydedilen ilerleme.
- **Bırakma:** içerik bitmesi, ani ölümle ilerleme kaybı, mobil performans.
- Silah hissi ve cephane kıtlığı okunan yorumlarda hiç konuşulmadı: kanıt yok, kendi testimizle ölçülecek.

## Tasarıma alınan dersler

1. Her koşuda tohumla yeniden üretilen şehir (tekrar şikâyeti).
2. 10-15 dakikalık, tek ve net hedefli koşu: tahliye pistine ulaş, telsizle helikopter çağır, finali atlat.
3. Ani ölüm yok: güçlü zombi (İri) uzaktan görünür ve yavaştır; sürü 6 saniye önce yönüyle uyarılır; ölünce tek
   tuşla yeni şehir.
4. Envanter yok denecek kadar sade (dört silah yuvası + sargı/tahta/parça sayacı); menüler oyunu durdurur;
   ekrandaki zombi ve yerdeki eşya sayısı sınırlı (Intel UHD).
5. Aynı ekranda iki kişi çekirdekte: klavye bölüşmesi (P1 WASD + fare, P2 ok tuşları + numpad) ya da oyun kolu; kol
   zorunlu değil. Düşeni kaldırma kuralı.
6. Az ama belirgin rollü içerik: levye (sessiz, sonsuz), tabanca, pompalı (yakın, gürültülü), tüfek (seri, nadir
   cephane); yürüyen / koşucu / iri. Gerçek para, grind yok.
7. Kendi çekincemiz: silah hissi ve cephane kararı için yorum kanıtı yok; profil botlarıyla ve gerçek girdiyle
   ölçülecek.

## Kendi oynamam (Chrome, 18.12.2026)

- **Zombie Outbreak Arena** (~1 dk, gece modu, Cross Road): tek kavşak arenası, üstten fener konisi + karanlık, kan
  lekeleri, ekranda sayaç ve rütbe çubuğu. 1 dakikada can 390'dan 122'ye indi; zombiler her yönden sürekli geliyor,
  keşif ve hedef yok. Görünüş bizimkine yakın (gece + fener) → ayrışma: biz keşif/kaçış, bina içi, uyarılı sürü,
  helikopter hedefi; renkte lacivert-petrol + tek kırmızı, onlarda gri-mavi gürültülü zemin.
- **Very Normal Zombie Day**: menü Türkçe, 3B şehir; "Uyan" sonrası harita yüklemesi 2,5 dakikada %60'ı geçmedi
  (bu makinede, arka planda kendi testim çalışırken). Yorumlardaki performans şikâyetini doğruluyor; oynanışa geçemedim.
- **Mini Outbreak**: dil seçimi, güncelleme notu, zorluk, karakter seçimi ekranlarından geçtim; oyuna girmeden önce
  dört ekran var. Bizde menüden oyuna tek tık.
- Beşinci grup notundan alınan: "aradığın şeyi senden önce başkası bulmuş" → dolapların ~%10'u baştan boşaltılmış
  (açık ve sönük görünür, vakit kaybettirmez).

## Görsel yön (4b / 6b)

**Sanat yönü:** Gece yarısı şehri: soğuk lacivert-petrol sınırlı palet, el fenerinin sıcak ışık konisi, zombiler koyu
siluet, tek vurgu rengi alarm kırmızısı. Renkler tek yerde: `scripts/oyun/palet.gd`.

| Rol | Kod |
|---|---|
| Gece 0-4 (zemin → duvar kenarı) | #070a0e · #0e141b · #18222e · #222e3b · #3a4a5b |
| Yazı (P1) / P2 | KUM #ebdfc4 · BUZ #a9d3e6 |
| İkincil yazı | SOLUK #8fa3a8 |
| Fener / güvenli ev ışığı | FENER #ffd89a · #ffcf8a |
| Tek vurgu | ALARM #e5484d (kan lekesi koyusu #7d1f24) |

- Kontrast (panel zemini #0e1319): KUM 14,1 · BUZ 11,7 · SOLUK 7,1 · FENER 13,8 · ALARM 4,8 — hepsi ≥4,5:1.
- Diğer oyunlardan ayrışma: Minik Kıyamet (3B gündüz şehir), Işık Kafesi (neon arena), Pırpır (pastel low-poly).
- Akış (bot koşularından, `tests/profil.gd`): 0-1 dk ilk binalar ve ilk silah sesi; 1:45-2:20 ilk uyarılı sürü;
  güvenli ev/tezgâh ~%38 yolda; pompalı %22'den, tüfek %52'den sonra; final 75 sn dalgalar + helikopter.
  Yeni bir şey olmadan geçen en uzun aralık profil ölçümünde (DEGERLENDIRME.md).
- FPS: zemin her kare çizilirken 26 FPS → zemin bir kez dokuya pişirilince 57-59 FPS (1280x720, bu makine).
  Ekranlar: `araclar/ekran/` (yalnız son hal; ilk halin ekranı üzerine yazıldı, saklanmadı).
- Akış eki (pil kuralı sonrası): 3 pil yolun %18-42, %42-68, %68-95 bantlarında; koşu ortası hedefleri bunlar.
