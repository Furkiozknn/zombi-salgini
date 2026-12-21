# Zombi Salgını — değerlendirme (18.12.2026)

Yöntem: kurallar testi (38 madde), botla 8 profil (`tests/profil.gd`, gerçek kurallar, 1/30 sn adım), pencereli
otomatik tur (ekran + FPS). İnsan eliyle uzun oynanış yapılmadı; puanlar bot ölçümü ve ekran incelemesine dayanır.

## Rakiplerle karşılaştırma (10 ölçüt, 10 üzerinden)

| Ölçüt | Biz | Zombie Outbreak Arena | Mini Outbreak | Nation Red |
|---|---|---|---|---|
| İlk dakikada anlaşılırlık | 8 (tek tık, hedef üstte) | 8 | 5 (4 ekran) | 7 |
| Silah hissi (tepme, sarsıntı, ses, itme) | 7 | 7 | 6 | 8 |
| Sürü baskısı | 7 (uyarılı sürü + final) | 8 | 5 | 9 |
| Cephane kararı | 7 (levye sessiz, mermi sınırlı) | 3 | 6 | 4 |
| Keşif / değişen yerleşim | 8 (her koşu yeni şehir, 3 pil) | 2 (tek arena) | 7 | 3 |
| İçerik miktarı | 4 (3 silah, 3 zombi, 4 geliştirme) | 5 | 8 | 9 |
| Aynı ekranda iki kişi | 8 (klavye bölüşmesi veya kol, kaldırma) | 0 | 0 | 8 |
| Görünüş tutarlılığı | 7 | 6 | 8 | 6 |
| Performans (zayıf cihaz) | 8 (59 FPS, 44 MB) | 7 | 5 (yorumlarda) | — |
| Oturum uzunluğu ve tekrar | 7 (bot 2-6 dk, insan daha uzun bekleniyor) | 6 | 7 | 7 |

Üstün olunan: keşif + kaçış (arena değil), aynı ekranda iki kişi, menüden oyuna tek tık, tarayıcıda hafiflik.
Geride kalınan: içerik miktarı, silah çeşidi.

## Profil ölçümü (son denge, tohum 23; önceki turlar DURUM.md'de)

| Profil | Strateji | Sonuç | Süre | Öldürme | En uzun "yeni şey yok" | Puan |
|---|---|---|---|---|---|---|
| Sıradan | dengeli | kurtuldu | 5:06 | 92 | 81 sn | 7 |
| Acemi | kötü nişan, geç tepki, tezgâh yok | öldü (%70 yol, 2 pil) | 2:57 | 37 | 56 sn | 5 |
| Hırslı | hızlı koşar, az yağmalar | kurtuldu | 3:42 | 78 | 75 sn | 7 |
| Hikâye seven | yavaş, sessiz, barikat | öldü (final) | 5:27 | 117 | 75 sn | 7 |
| Keşifçi | bütün dolapları açar | öldü (%69, 1 pil) | 2:21 | 40 | 42 sn | 6 |
| Çok harcayan (2b) | baştan tüm geliştirme + tüfek "satın almış" | öldü (final) | 3:21 | 69 | 53 sn | 6 |
| Ücretsiz / az harcayan (2b) | +6 parça "almış" | öldü (%74) | 2:17 | 50 | 34 sn | 6 |
| Yayıncı (iki kişi) | ikisi birlikte | kurtuldu | 3:35 | 79 | 74 sn | 8 |

- Hiçbir profilde 2 dakikayı aşan boş aralık yok (en çok 81 sn; çoğu final 75 sn'sinde).
- 2b: "satın alma" kurtuluşu garanti etmiyor (çok harcayan finalde öldü); avantaj büyük ama oyun bozulmuyor.
  Oyunda mağaza yok; bu yalnız test tarafında yapıldı, gerçek ödeme test edilmedi.
- Botlar insandan hızlı ve kararsızlık yaşamıyor; koşu süreleri (2-6 dk) hedef 10-15 dk'nın altında. İnsan
  süresi ölçülmedi.

## Bulunan sorunlar ve yapılanlar (önem sırasıyla)

1. **Çok zordu** (tur 1: 0/24 kurtuluş, ort. 1 dk). Bot hataları düzeltildi; tabanca 2,6, levye 2,6 hasar; zombi
   hasarı 6/5/16; başlangıç zombisi 52, yeniden doğma azaltıldı; mermi bulma arttı. Tur 3: 5/16 kurtuluş.
2. **Şehir 1-3 dk'da geçiliyordu** (hedefe düz koşu). Telsiz için üç bölgeden 3 pil şartı eklendi; pil dolapları
   yanıp sönen sarı ışıkla işaretli, üst yazı ve kenar oku en yakın pili gösterir. Koşular 2-5,5 dk'ya çıktı.
3. **Yavaş kare** (26 FPS): zemin dokuya pişirildi → 59 FPS.
4. HUD envanter yazısı sağ panelde taşıyordu → panel genişletildi. Oyuncu renkleri ışıkta beyaza kaçıyordu →
   koyulaştırıldı. Yeni oyunda eski çizim düğümü hatası → giderildi.
5. Beşinci grup notu: dolapların ~%10'u "senden önce yağmalanmış" (açık, sönük).

## Kış güncellemesi (19.12.2026): koşuyu uzatan içerik

Eklenenler: vücut ısısı (dışarıda düşer, 0'da can gider, <30'da yavaşlar ve koşamaz), 1 tahtayla yakılan varil
ve sobalar (ısıtır, sesi zombi çeker), dönemsel tipi (40 sn; dışarısı çok soğur, zombi yavaşlar ve az görür),
4. pil yağmacı zombinin sırtında (dolabı boş çıkar, zombi kaçar, ölünce pil düşer), gece saati: pilot şafakta
(7. dk) kalkar, erken çağrıda dayanma süresi uzar (en çok 240 sn). Harita 100x70 → 124x80.

Profil (tohum 11/23/37, 24 koşu; önce → sonra):
- Ortalama koşu: 2:17-5:27 → 2:50-8:19 (sıradan 7:37, ücretsiz 7:58, yayıncı 8:19).
- Kurtuluş: 6/24. Yayıncı 3/3; sıradan, çok harcayan, ücretsiz 1/3; acemi, hırslı, hikâye, keşifçi 0/3.
- Bitiş: yolda 12 (2si tipide), finalde 6, kurtuldu 6.
- En uzun boş aralık 31-96 sn (şafağı beklerken). Donmadan ölen yok; botlar ateşe gidiyor.
- Acemi bot 1 dk'da ölüyor: şarjör boşken doldurmuyor, sargıyı kullanmıyor (bot zayıflığı, oyun kuralı değil).
- Kurallar testi 50/50. Pencereli tur Intel UHD 1280x720: ort. 17,6 ms (57 FPS), %95 22 ms, 47 MB.

## Kalan

- İnsan eliyle oynayıp süre ve zorluk ölçmek (bot ölçümünün yerini tutmaz).
- Acemi ve keşifçi erken ölüyor; acemi için kolay zorluk seçeneği düşünülebilir.
- İçerik: 4. silah türü, ses çıkaran/çağıran zombi sonraki sürümde.
- Kurtuluş oranı düştü (önceki 3/8 → 6/24); insan testiyle zorluk ayarı gerekebilir.
