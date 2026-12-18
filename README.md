# Zombi Salgını

Üstten görünümlü gece şehri hayatta kalma koşusu. Her koşuda yeni bir şehir: üç telsiz pilini bul, şehrin öbür
ucundaki tahliye pistine ulaş, helikopteri çağır, gelene kadar dayan ve bin. Tek kişi ya da iki kişi aynı ekranda.

A top-down night-city zombie survival run for the browser. Every run builds a new city: find three radio
batteries, cross to the evacuation pad, call the helicopter and hold out until it lands. Solo or two players
on one screen. Made with Godot 4.

**Oyna / Play:** https://furkiozknn.github.io/zombi-salgini/ · [itch.io](https://furkiozknn.itch.io/zombi-salgini)

![Zombi Salgını](yayin-gorsel/afis.png)

## Nasıl oynanır

- Yanıp sönen sarı ışıklı dolaplardan üç telsiz pilini topla, tahliye pistine git, telsizle helikopter çağır,
  75 saniye dayan ve bin.
- Silah sesi zombileri çeker; levye sessizdir ama yakından vurur. Mermi sınırlıdır.
- Binaları ara: mermi, sargı, tahta ve parça çıkar. Tahtayla kapılara barikat kur.
- Sıcak ışıklı güvenli evlerdeki tezgâhta parçalarla geliştirme al (büyük şarjör, hızlı doldurma, kalın mont, sessiz adım).
- Sürü gelmeden önce uyarılırsın. Üç silah ve levye, üç zombi türü var.
- İki kişide düşen arkadaşını 25 saniye içinde yanına gidip etkileşimi basılı tutarak kaldır.

## Kontroller

| Eylem | 1. oyuncu | 2. oyuncu |
|---|---|---|
| Yürü | W A S D | Ok tuşları |
| Nişan | Fare | Baktığın yön (yakındaki zombiye yardım) |
| Ateş | Sol tık | Sağ Ctrl ya da Num 0 |
| Koş | Shift | Sağ Shift ya da Num Enter |
| Etkileşim (basılı tut) | E | Enter ya da Num 1 |
| Doldur | R | Delete ya da Num 2 |
| Sargı | Q | Page Down ya da Num 3 |
| Silah değiştir | 1-4 ya da tekerlek | End ya da Num 5 |

Esc ya da P duraklatır. Oyun kolu da desteklenir (gerçek kolla denenmedi).

## Yerelde çalıştırma

Godot 4.7 ile proje klasörünü aç ve çalıştır. Kural testleri:

```
godot --headless --path . --script res://tests/test_cekirdek.gd
```

## Yapı

- `scripts/sim/`: kurallar (şehir üretici, dünya, komutlar); görüntüden ve girdiden bağımsız, sabit adımlı
- `scripts/oyun/`: çizim, ışık, kamera, arayüz, girdi, kodla üretilen ses
- `scripts/ana.gd`: menü, koşu, duraklatma, tezgâh, sonuç
- `tests/`: kural testleri ve oyuncu profili ölçümü
- `DURUM.md`: durum, `DEGERLENDIRME.md`: değerlendirme, `REKABET.md`: rakip incelemesi

## Bilinen eksikler

Prototip. İçerik az (üç silah, üç zombi türü, dört geliştirme); bir koşu botla 2-6 dakika sürüyor.
Zorluk yalnız botla ölçüldü: sekiz bot profilinden üçü kurtuldu. Gerçek oyuncuyla, oyun koluyla ve telefonda denenmedi.

## Sürüm

- `v0.1.0`: ilk sürüm. Gece şehri, üç pil ve tahliye, üç silah ve levye, üç zombi türü, barikat, sürüler, bir ya da iki kişi aynı ekranda.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
