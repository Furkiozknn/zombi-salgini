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
- `scripts/oyun/`: palet (renkler tek yerde), sahne (çizim, ışık, kamera), ses (çoğu gerçek kayıt `ses/`, müzik `muzik/gece.ogg`), arayuz, girdi.
- **Ara sahneler (0.9.0):** `scripts/oyun/ara_sahne.gd` (bant, yazı, geçme; bütün Godot oyunlarında aynı dosya), `ara_sahneler.gd` (sahneler, helikopter çizimi). Giriş ilk tek kişilik koşuda, ilk tipi, ilk telsiz çağrısı ve ilk yenilgi birer kez, kurtuluş her kaçışta; iki kişilikte yalnız kapanışlar. Kamera `sahne.cekim`, ek çizim `sahne.ek`; `arayuz.yalniz_hava` göstergeyi gizler, kar kalır. `--oto` ve `--profil` sahneleri açmaz.
- `scripts/ana.gd`: menü, koşu, duraklat, tezgâh, sonuç. `scripts/bot.gd`: test botu. `scripts/oto.gd`: ekran turu.

## İçerik (ilk prototip)
- 100x70 karo şehir: sokak, park, otopark, 1-2 binalı bloklar (iç duvar, iki kapı, aranacak dolaplar), iki güvenli ev
  (tezgâh), tahliye pisti. 3 silah + levye, 3 zombi türü, kapıya tahta barikat, sürüler (uyarılı), final dalgaları.
- Geliştirmeler (tezgâh, 3 parça): büyük şarjör, hızlı doldurma, kalın mont, sessiz adım.
- İki kişi: P1 WASD + fare, P2 ok tuşları + sağ Ctrl/numpad ya da oyun kolu; düşen 25 sn içinde kaldırılır.

## Kış güncellemesi (19.12.2026)
- Isı, varil/soba ateşleri, tipi, yağmacı zombi (4. pil), şafak saati; harita 124x80.
- README'de "üç pil" ve "75 saniye" geçiyor; artık dört pil ve şafağa göre 75-240 sn (README ana oturumun).

## Buz ve gürültü güncellemesi, v0.3.0 (22.12.2026)
- **Donmuş zombi:** tipide dışarıda kalan yürüyen ve koşucular 7-18 sn sonra buz tutar; sokaktakilerin yaklaşık %22'si baştan
  donmuş. Levye tek vuruşta kırar (%25 parça). Oyuncu yanında 3,5 sn, ateş 3 sn, tipi bitince 6-16 sn içinde çözer.
- **Çalar saat:** herkeste 1, dolaplardan çıkar (en çok 3). 7 sn çalar; 460 px içindeki zombiler ona gider, oyuncunun
  75 px yakınındakiler kanmaz.
- **Yanan varil** vurulunca patlar (135 px, oyuncuya da hasar), bir daha yakılamaz. 60 px'ten yakından atılan mermi patlatmaz.
- **Müzik:** CC0 döngü; menüde orta, yolda kısık, finalde yüksek. "Ses: Kapalı" müziği de durdurur.
- **Düzeltilen hatalar (v0.2.0'da da vardı):** sahnedeki arka plan dikdörtgeni fareyi yuttuğu için nişan ve tekerlek
  çalışmıyordu; "Nasıl oynanır" metni panelden taşıyordu; levye yazısı envanter satırına biniyordu.
- **Testler:** 65/65. Adım süresi eskiyle aynı (yan yana 3,1 ve 3,2 ms).
- **Denge** (bot, tohum 11/23/37, eski → yeni): sıradan 1/3 → 2/3 kurtuluş, 7:37 → 8:08; acemi 0/3 → 0/3, 2:50 → 3:54.
  Diğer altı profil yeni sürümde ölçülmedi.
- **Web** (960x540, gerçek tuş ve fare): hata 0, müzik çalıyor ve döngüye giriyor. Aşırı yüklü makinede eski de yeni de 8 FPS;
  boş makinede web FPS'i ölçülmedi.

## Çevrimiçi için not
- `Dunya.adim(dt, komutlar)` yalnız `Komut` alır; ev sahibi dünyayı koşturur, istemciler `Komut.sozluk()` gönderir.
- Ev sahibi her kare `olaylar` + oyuncu/zombi konumlarını yayınlar; istemci yalnız sahne/ses/arayüzü çalıştırır.

## Ölçümler (18.12.2026)
- (19.12) Kurallar testi 50/50; Intel UHD 1280x720 57 FPS, 47 MB; profil ort. koşu 2:50-8:19, 6/24 kurtuluş.
- Kurallar testi 38/38. Pencereli tur 1280x720: ort. 17,5 ms (57 FPS), %95 18,1 ms, 44 MB (18.12).
- Kontrast: KUM 14,1 · BUZ 11,7 · SOLUK 7,1 · FENER 13,8 · ALARM 4,8 (hepsi ≥4,5:1). 960x540 ekranı okunur.
- Profil (8 profil, bot): son dengede 3/8 kurtuluş, koşu 2:17-5:27, en uzun boş aralık 81 sn.

## Sürüm
- Öneri: 0.2.0. Not: "Kış: ısı, ateşler, tipi, yağmacı zombi (4. pil), şafak saati, daha büyük şehir."

## Denenmeyenler / bilinen eksikler
- İnsan eliyle uzun oynanış yapılmadı; süre ve zorluk yalnız botla ölçüldü (bot koşuları 10-15 dk hedefinin altında).
- Oyun kolu gerçek cihazla denenmedi.
- Sesler ve müzik kulakla dinlenmedi. Yeni ateş/tipi sesleri mevcut seslerden türetildi.

## Son yedek
zombi-salgini_20261219-040606_kis-guncellemesi.zip

## Dokunmatik (v0.4.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.5.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## Karakter, kart, yay, yeni zombiler (v0.6.0, 22.12.2026)
- `S.KARAKTERLER` (Bekçi, Hemşire, Marangoz, Kurye), `S.KARTLAR` (10). Kart seçince 25 can, 25 ısı, 8 tabanca mermisi.
- Yay (5): sessiz, ok yerden alınır. Çığırtkan bağırınca çevredekiler koşar; Ayaz ölünce üşütür, zombileri dondurur.
- Denge botla (sıradan, 6 şehir): 2/6 kurtuluş, 6:45; aynı şehirlerde eski sürüm 3/6, 7:39.

## v0.6.2 (22.12.2026)
- Telefonda durum paneli büyük ve okunur; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Denge (sıradan bot, 12 şehir: 1-6, 11, 23, 37, 41, 53, 67): v0.5.0 4/12, v0.6.1 4/12 kurtuluş. Kart canı, Ayaz ve öfke hızını yumuşatmak sonucu değiştirmedi (3/12), geri alındı.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.6.3 (22.12.2026)
- İngilizcede kalan iki sözcük çevrildi, malzeme satırı panelden taşmıyor.

## v0.6.4 (22.12.2026)
- Tablette akıcılık: çizim ve zombi hesabı hafifledi, yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Harita kenarında oyuncu düğmelerin altında kalmaz, dışarısı ormandır. Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.6.5 (22.12.2026)
- Android geri tuşu oyun başlar başlamaz da duraklatır, sayfadan çıkarmaz.

## v0.7.0 (23.12.2026)
- Zombi iniltisi, hırıltı ve sürü sesi hazır ses kaydı. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

## v0.7.1 (23.12.2026)
- Tek kişide ok tuşları da yürütür.

## Görünüm mimarisi (v0.8.0)
- `scripts/oyun/zemin.gd`: harita 512 piksellik parçalar hâlinde, yaklaşıldıkça bir kez pişirilir (`iste`). Tek seferde pişirmek tablette WebGL bağlamını düşürüyordu. Sokak lambası ve güvenli ev ışığı zemine işlenir (`isiklar`), gerçek ışıkları yalnız resimleri aydınlatır.
- `scripts/oyun/atlas.gd`: zombi, oyuncu, eşya ve parıltı resimleri açılışta tek dokuya çizilir; sahne tek çağrıda basar.
- Uzak zombiler dört adımda bir ilerletilir (`Zombi.uzak`). Tablet (Galaxy Tab A7) oyun içi: 20'den 35 kare/sn'ye. Fener gölgesi düşük kademede yumuşatılmaz (`sahne.kalite`).
- Karşılaştırma görüntüsü: `-- --oto=vitrin --etiket=X` (araclar/ekran, sabit tohum).

## v0.8.0 (23.12.2026)
- Yeni görünüm: dokulu sokaklar, tuğla duvarlar, ay ışığı gölgeleri, yeniden çizilmiş zombiler ve oyuncular, ayak izi, duman, ateş parıltısı ve derinlikli kar. Telefon ve tablette belirgin biçimde daha akıcı.

## v0.9.0 (23.12.2026)
- Kısa ara sahneler: karlı şehir ve telsiz, ilk tipi, telsiz çağrısı, helikopterle kaçış ve ilk yenilgi. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## v0.10.0 (23.12.2026): gerçek sesler

- `ses/` 26 yeni OGG (~220 KB), kaynak `ses/KAYNAK.txt`. Kodla kalanlar: aldı, saat, kurtuluş, menü tıkı, helikopter pervanesi. Atışlar hafif doyurulup sentez seslerin düzeyine getirildi.
- `cal()` dizi verilen sesten her seferinde birini seçer. Sesli kayıtla düzeylere bakıldı; kulakla dinlenmedi.

## v0.10.1 (23.12.2026): hız ve paneller
- Fener dokusunun boş çevresi kesildi (`sahne.gd`, `KONI`): ışık ve gölge, dokunun kapladığı her noktada hesaplanıyor; alan üçte bire indi.
- Harita çevresindeki orman bir kez resme çiziliyor (`_orman_pisir`), haritanın altında kalan yeri çizilmiyor.
- Tablette aynı sahnede (kademe 2): tek kişi 42 → 57, iki kişi 29 → 48 kare/sn; görüntü aynı. Gölge atlasını küçültmek ya da gölge veren cisimleri azaltmak hız kazandırmadı.
- Dokunmatikte iki oyuncunun panelleri üst üste çiziliyordu; ikincisi sol üst köşede.

## v0.11.0 (23.12.2026): market
- `scripts/oyun/market.gd`: kilit, sınır, satın alma ve kart ekranı; bütün Godot oyunlarında aynı dosya, kullanımı dosyanın başında. Ürünler `S.MARKET`, eşikler `S.MARKET_ESIK`, kayıt `kayit["market"]` (para, al, sec, gor). Eski kayıt aynen açılır, seviye eski zombi ve kurtuluş sayısından hesaplanır.
- Para parça: `Dunya.depo_kazanci()`. Tezgâhtaki koşu içi geliştirmeler aynı kaldı; tezgâhta harcanan parça depoya gitmez.
- Etkiler `Dunya` 4. değişkeni (`cephane`): boşsa oyun eskisiyle birebir aynı. Tek seferlik ürün koşu başlarken çantadan düşer. İki kişide tek seferlikler sırayla dağıtılır, kalıcılar ikisine de işler.
- **Kayıt hatası düzeldi:** `use_custom_user_dir` web'de kaydı kalıcı depoya yazmıyordu; `config/use_custom_user_dir.web=false` ile web `app_userdata` altına yazar, masaüstü yeri aynı. Chrome'da yenileyerek denendi.
- Bot (4 sıradan, 2 acemi): marketsiz 1/8, bütün ürünlerle 5/6 kurtuluş.
- Görüntü: `-- --oto=market [--dil=en]` (kayda koşu sonucu yazar; önce `kayit.json` yedekle).

## v0.12.0 (23.12.2026): market kademeleri
- Ürün alanları `kd` ("n", "a", "e"; yoksa Standart) ve `kosul`. Efsane: `ana._basari(id)`; pilot montu `kurtulus >= 1`, kutup feneri `oldurme >= S.EFSANE_ZOMBI` (500). Yeni açılan efsane koşu sonunda "Markette yeni" satırına da yazılır.
- Eski ürün kimlikleri, fiyatlar ve kilitler değişmedi; eski kayıt aynen açılır.
- Fener rengi `sahne.fener` yalnız 1. oyuncuda; ışık gücü ve menzil aynı, oyuna etkisi yok.

## v0.12.1 (23.12.2026): karakter testi düzeltmeleri ve Android
- Karakter testinin bulguları düzeltildi. Zombi oyuncuya (`z.r + OYUNCU_R`) × 0.9'dan fazla yaklaşamaz; kamera payı (`kenar_payi`) artık bilgisayarda da var.
- Kazanç: duraklatmadan "Ana menü" ya da "Yeni şehir" parçayı ve öldürülen zombiyi siliyordu (`_kazanci_yaz`). En az bir zombi öldürülen koşu 30 saniyeyi geçince 1, 2 dakikayı geçince 2 parça getirir (`DEPO_TABAN_SURE`).
- Kart seçerken basılan 1-3 silahı da değiştiriyordu, düzeltildi.
- Android: `ortak.gd` geri tuşu (ana menüde çıkar, başka yerde Esc), arkaya atılınca duraklatma, paylaşma menüsü, "Görüntü" ayarı, gizlilik metni. Paket betiği `D:\Claude Code\android\godot-yap.py` (`--dene` hızlı deneme APK'sı); izin yok, satış kodu yok. Kullanılmayan dosya bulunmadı.
- Paket adı `io.github.furkiozknn.zombisalgini`. Uygulamada iki kişi, ikinci karakter ve Çıkış yok.
- Telefon düzeltmeleri (altı oyunda ortak): geri ve ses tuşları klavye sayılmaz (`klavye()`; yoksa ekran düğmeleri kalkıyordu), kaynaklar penceresini açan dokunuş onu kapatmaz.
- Galaxy Tab A7: menü 60, koşu 44-45 kare/sn, "Hafif" görüntüde 45-56; dokunmatik, geri tuşu, arkaya atma, market ve çıkış denendi. Dokunmatikte durum paneli çubukla "Saat" düğmesinin arasına sığacak boyda çizilir (`arayuz.gd`).

## v0.12.2 (23.12.2026)
- Oynanmış ilk koşu marketteki en ucuz ürüne yetecek kadar parça getirir.
- Android paketi v0.12.2 (sürüm kodu 1, 24.12.2026) tablette eski paketin üstüne kuruldu, kayıt korundu; koşu, geri tuşu, ana ekrandan dönüş, ekran kapanması, zorla kapatma ve uçak kipinde açılış denendi, hata yok. APK 72,8 MB, AAB 51,7 MB. Mağaza metni ve görüntüleri `D:\Claude Code\android\zombi-salgini\magaza` içinde, betik `magaza.mjs`.

## v0.12.3 (25.12.2026)
- Telefonda "Nasıl oynanır" açıkken geri tuşu artık sayfadan çıkarmaz, menüye döndürür. İngilizcede Türkçe kalan parça uyarıları çevrildi.

## İlk dakika (25.12.2026, v0.12.4 ile yayında)
- Mermisi hiç kalmayan silahla ateşe basınca dolu olan silaha, yoksa levyeye geçilir ve yazıyla söylenir; o silahın mermisi bulununca geri alınır (`_mermi_bitti`, `Oyuncu.biten`). Elle seçilen silaha karışmaz.
- Can %40'ın altındayken elde sargı varsa oyuncunun yanında hatırlatılır; vuruşun yönü kırmızı yayla gösterilir (`arayuz._uyari_ciz`).
- Dokunmatikte bildirimler ve etkileşim yazısı büyüdü, bildirimler üste alındı, hedef oku büyüdü; ilk görev yazısı 7 saniye durur.

## v0.12.4 (25.12.2026)
- Mermin bitince boş silahla kalmazsın: dolu silaha, yoksa levyeye geçilir, mermi bulununca geri alınır. Canın azalınca sargı hatırlatılır, vuruşun hangi yönden geldiği kırmızı yayla görünür. Telefonda yazılar büyüdü ve üste alındı, ilk görev yazısı daha uzun durur.

## Sonraki güncelleme (liste, 24.12.2026)

23.12.2026 karakter testi ve telefon boyu denemesinden kalanlar. Hiçbiri oyunu bozmuyor; işe başlarken önce hâlâ geçerli mi bak.

- Ortak `market.gd` eski sürüm: sahip olunan ürünün sonraki kademesi kilitliyse ürün sönük ve "Kilitli" görünüyor. Yenisi `gece-vagonu/scripts/oyun/market.gd`.
- Kilitli ürünlerde fiyat da yazsın; Marangoz düğmesinin yazısı sığmıyor.
- Koşu ilk saniyelerde bırakılırsa tek kullanımlık ürünler geri gelsin; kurtuluştan sonra zorluk basamağı.
- Telefonda yazılar küçük (13-21 birim, yaklaşık 7-10 dp).
