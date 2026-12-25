# Zombi Salgını

*English:* free browser game, [play it here](https://furkiozknn.github.io/zombi-salgini/). The menu has a Türkçe/English button.

Üstten görünümlü gece şehri hayatta kalma koşusu. Her koşuda yeni bir kış şehri: dört telsiz pilini bul, soğukta
donmadan şehrin öbür ucundaki tahliye pistine ulaş, helikopteri çağır, gelene kadar dayan ve bin. Tek kişi ya da iki kişi aynı ekranda.

A top-down night-city zombie survival run for the browser. Every run builds a new winter city: find four radio
batteries, keep warm, cross to the evacuation pad, call the helicopter and hold out until it lands. Solo or two players
on one screen. Made with Godot 4.

**Oyna / Play:** https://furkiozknn.github.io/zombi-salgini/ · [itch.io](https://furkiozknn.itch.io/zombi-salgini)

![Zombi Salgını](yayin-gorsel/afis.png)

## Nasıl oynanır

- Yanıp sönen sarı ışıklı dolaplardan üç telsiz pilini topla; dördüncüsü kaçan bir yağmacı zombinin sırtında,
  onu öldürünce düşer. Tahliye pistine git, telsizle helikopter çağır, dayan ve bin.
- Pilot şafakta (7. dakika) hazır: o zaman çağırırsan 75 saniye dayanırsın; erken çağırırsan bekleme uzar (en çok 240 saniye).
- Soğuk: dışarıda vücut ısın düşer, binada daha yavaş. Isı azalınca yavaşlar, koşamazsın; sıfırda canın gider.
  Varil ve sobaları 1 tahtayla yakıp ısın, ama ateşin sesi zombileri çeker. Ara sıra tipi çıkar: dışarısı çok soğur,
  zombiler yavaşlar ve az görür.
- Tipide dışarıda kalan zombiler buz tutar; sokaklarda baştan donmuş olanlar da var. Donmuş zombi levyeyle tek vuruşta
  kırılır, bazen parça düşürür. Ama yanında durursan nefesin, ateşin yanındaysa sıcaklık buzunu çözer. İri zombi donmaz.
- Çalar saat: baktığın yöne atarsın, 7 saniye çalar, çevredeki zombiler seni bırakıp ona gider. Dolaplardan yenisi çıkar.
- Yanan varile uzaktan ateş edersen patlar: çevresindeki zombileri biçer, yakındaysan seni de yaralar. Saatle çek, varille vur.
- Silah sesi zombileri çeker; levye sessizdir ama yakından vurur. Mermi sınırlıdır.
- Binaları ara: mermi, sargı, tahta ve parça çıkar. Tahtayla kapılara barikat kur.
- Sıcak ışıklı güvenli evlerdeki tezgâhta parçalarla geliştirme al (büyük şarjör, hızlı doldurma, kalın mont, sessiz adım).
- Koşudan kalan parça depoya gider: kurtulursan hepsi (ve 6 fazlası), düşersen yarısı; her 25 zombi de 1 parça getirir. Menüdeki markette
  bir sonraki koşuya erzak ya da kalıcı donanım al. Ürünler seviyeyle açılır (her zombi 1, her kurtuluş 80 puan) ve sayıları sınırlıdır. Dört kademe var: Standart, Nadir, Altın ve yalnız başarıyla açılan Efsane.
- Sürü gelmeden önce uyarılırsın. Üç silah, sessiz yay ve levye, altı zombi türü var.
- Dört karakterden birini seç; her telsiz pilinde ekip üç karttan birini alır, etkisi koşu boyunca sürer.
- Çığırtkan seni görünce bağırır ve çevredekiler koşar: bağırmadan indir. Ayaz ölünce soğuk patlar.
- İki kişide düşen arkadaşını 25 saniye içinde yanına gidip etkileşimi basılı tutarak kaldır.

## Kontroller

| Eylem | 1. oyuncu | 2. oyuncu |
|---|---|---|
| Yürü | W A S D (tek kişide oklar da olur) | Ok tuşları |
| Nişan | Fare | Baktığın yön (yakındaki zombiye yardım) |
| Ateş | Sol tık | Sağ Ctrl ya da Num 0 |
| Koş | Shift | Sağ Shift ya da Num Enter |
| Etkileşim (basılı tut) | E | Enter ya da Num 1 |
| Doldur | R | Delete ya da Num 2 |
| Sargı | Q | Page Down ya da Num 3 |
| Çalar saat at | G, F ya da sağ tık | Home ya da Num 4 |
| Silah değiştir | 1-5 ya da tekerlek | End ya da Num 5 |

Esc ya da P duraklatır. Oyun kolu da desteklenir (gerçek kolla denenmedi).

## Yerelde çalıştırma

Godot 4.7 ile proje klasörünü aç ve çalıştır. Kural testleri:

```
godot --headless --path . --script res://tests/test_cekirdek.gd
```

## Yapı

- `scripts/sim/`: kurallar (şehir üretici, dünya, komutlar); görüntüden ve girdiden bağımsız, sabit adımlı
- `scripts/oyun/`: çizim, ışık, kamera, arayüz, girdi, kodla üretilen ses efektleri, müzik
- `scripts/ana.gd`: menü, koşu, duraklatma, tezgâh, sonuç
- `tests/`: kural testleri ve oyuncu profili ölçümü
- `DURUM.md`: durum

## Bilinen eksikler

Prototip. İçerik az (dört silah ve levye, altı zombi türü, on kart, dört geliştirme); bir koşu botla 2-6 dakika sürüyor.
Zorluk yalnız botla ölçüldü: sıradan bot altı koşunun ikisinde kurtuldu. Gerçek oyuncuyla, oyun koluyla denenmedi. Telefonda ekran tuşları var; yalnız telefon benzetiminde denendi.

## Sürüm

- `v0.12.4`: mermin bitince boş silahla kalmazsın: dolu silaha, yoksa levyeye geçilir, mermi bulununca geri alınır. Canın azalınca sargı hatırlatılır, vuruşun hangi yönden geldiği kırmızı yayla görünür. Telefonda yazılar büyüdü ve üste alındı, ilk görev yazısı daha uzun durur.
- `v0.12.3`: telefonda "Nasıl oynanır" açıkken geri tuşu artık sayfadan çıkarmaz, menüye döndürür. İngilizcede Türkçe kalan parça uyarıları çevrildi.
- `v0.12.2`: oynanmış ilk koşu marketteki en ucuz ürüne yetecek kadar parça getirir.
- `v0.12.1`: zombiler artık karakterinin altına girip kaybolmaz; harita kenarında karakterin ekranın ortasında kalır; koşuyu bırakınca parçan silinmez ve oynanmış her koşu en az 1-2 parça getirir; Sargı yanında Q yazar; kartı 1-3 ile seçmek silahı değiştirmez; telefonda durum paneli ekran düğmelerinin altında kalmaz. Android uygulaması hazırlandı.
- `v0.12.0`: marketteki ürünler dört kademeye ayrıldı: Standart, Nadir, Altın ve Efsane. İki yeni Efsane ürün parayla alınmaz, başarıyla açılır: bir kez kurtulunca reflektörlü pilot montu, toplam 500 zombide kutup ışığı renginde yanan fener. Aldığın ürünler ve parçan aynen duruyor.
- `v0.11.0`: market: koşularda topladığın parça depoya girer, menüdeki markette harcanır. Altı standart ürün (sargı, mermi, tahta, saat, bir koşuluk pompalı, mermi kemeri) ve sekiz özel ürün (cep sobası, kancalı levye, sirenli saat, tüylü bot, uzun anten, avcı yayı, iki mont) var. Ürünler seviye kilitli, sayıları sınırlı; gerçek para yok. Düzeltme: tarayıcıda koşu, kurtuluş ve ayarlar sayfa yenilenince siliniyordu, artık saklanıyor.
- `v0.10.0`: gerçek ses kayıtları: tabanca, pompalı ve tüfek atışı, yay, tahta barikat, kırılan kapı, çatlayan buz, telsiz cızırtısı, yaralanma sesleri ve düşük canda kalp atışı.
- `v0.10.1`: telefon ve tablette oyun belirgin akıcı, en çok da iki kişide; görüntü aynı. Dokunmatikte iki oyuncunun panelleri artık üst üste binmiyor.
- `v0.9.0`: kısa ara sahneler: karlı şehir ve telsiz, ilk tipi, telsiz çağrısı, helikopterle kaçış ve ilk yenilgi. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.8.0`: yeni görünüm: dokulu sokaklar, tuğla duvarlar, ay ışığı gölgeleri, yeniden çizilmiş zombiler ve oyuncular, ayak izi, duman, ateş parıltısı ve derinlikli kar. Telefon ve tablette belirgin biçimde daha akıcı.
- `v0.7.1`: tek kişide ok tuşları da yürütür.
- `v0.7.0`: zombi iniltisi, hırıltı ve sürü sesi hazır ses kaydı. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.6.5`: Android geri tuşu oyun başlar başlamaz da duraklatır, sayfadan çıkarmaz.
- `v0.6.4`: tablette akıcılık: çizim ve zombi hesabı hafifledi, yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Harita kenarında oyuncu düğmelerin altında kalmaz, dışarısı ormandır. Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.6.3`: İngilizcede kalan iki sözcük çevrildi, malzeme satırı panelden taşmıyor.
- `v0.6.2`: telefonda durum paneli büyük ve okunur; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.6.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.6.0`: dört karakter, her telsiz pilinde üç karttan birini seçme (10 kart), sessiz yay ve iki yeni zombi (Çığırtkan, Ayaz).
- `v0.5.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.4.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.1.0`: ilk sürüm. Gece şehri, üç pil ve tahliye, üç silah ve levye, üç zombi türü, barikat, sürüler, bir ya da iki kişi aynı ekranda.
- `v0.3.0`: buz ve gürültü. Tipide donan zombiler, atılan çalar saat, patlayan variller, müzik. Düzeltme: fareyle nişan ve tekerlekle silah değiştirme çalışmıyordu.
- `v0.2.0`: kış güncellemesi. Vücut ısısı, yakılabilen varil ve sobalar, tipi, pili sırtında taşıyan yağmacı zombi (artık dört pil), şafak saati, daha büyük şehir.

## Lisans

MIT. Bkz. [LICENSE](LICENSE). Müzik: "Sketchbook 2024-02-14_L01", Abstraction (Tallbeard Studios), CC0;
bkz. [muzik/KAYNAK.txt](muzik/KAYNAK.txt).

Zombi sesleri: PhlegmLee, [Horror Sound Pack](https://phlegmlee.itch.io/horror-sound-pack), CC0. Ayrıntı: `ses/KAYNAK.txt`.

Öteki sesler (ayrıntı `ses/KAYNAK.txt`): yaralanma Dillon Becker, [Super Dialogue Audio Pack](https://dillonbecker.itch.io/sdap), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); yay The Soundrack, [Archery Sound Pack](https://thesoundrack.itch.io/archery-sound-pack), CC BY 4.0; atış, patlama ve çığlık rubberduck, [25 CC0 bang](https://opengameart.org/content/25-cc0-bang-firework-sfx) ve [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx), CC0; vuruş, tahta, doldurma Ci, [400 Sounds Pack](https://ci.itch.io/400-sounds-pack), CC0; telsiz, buz ve kalp Freesound kayıtları, CC0. Kayıtlar kesildi ve seviyeleri eşitlendi.
