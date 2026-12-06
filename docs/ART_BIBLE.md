# Aion Endless Run · Sanat ve animasyon kuralları

## 0.76.0 · Görünür piksel ve hareket

- Her çizimi Aion ile aynı kamera ölçeğinde kontrol et. Paftanın saydam kenarları çıkarıldığında görünen ayrıntıyı, zemine dayanan noktayı ve malzemenin bir önceki karedeki tonunu karşılaştır. Dosyanın kenar uzunluğu yalnızca ilk kontroldür. `packaging/inspect_visual_assets.py` tüm PNG’lerin görünür sınırlarını kaydeder, kayıtlı animasyon hücrelerinde düşük çözünürlükten tam sayı büyütmeyi ayrıca arar.
- Görsel kanıtta eski ve yeni sürümün aynı kamerasını kullan. Dikey ve yatay telefon kadrajlarını ayrı incele. [Sahne karşılaştırmaları](evidence-art-076/README.md)
- Saha düşmanlarının 216 karesi ve 47 çevre karesi mevcut özgün kaynaklardan daha yüksek ayrıntıyla yeniden kaydedildi. Yirmi eşya, bölge zeminleri, mekanizma ve NPC teslim pozu aynı kamera ile incelenir. Parçaları bağlayan civata, metal kıvrımı ve ahşap uçları yakın planda okunmalı. Işığı çevredeki fenerle ilişkilendir. [Saha referansı](art-source/m1-field-mechanism-keys.png)
- Atölye sayfası, Dede’nin elinden çıkmış kömür kalem çalışmasıdır. İnce yapım çizgileri atış hedefi ve platformun arkasında kalır. Kıyı ve arena için dikey kadrajlar ayrı çizimdir. Diğer bölümlerde dikey kırpma, kamera sınırları ve saldırı okunurluğu birlikte denenir. [Manzara kaynakları](art-sources/m1-painted-scenery.md)
- Dört aracın arka gövdesi ve paletleri kabinin her pozunda aynı çizgidedir. Namluyu bağımsız döndür. Binme sırasında yolcuyu kapak örter. Kapalı kabin şeffaflık, arkaya nişan ve yolcu eşliğiyle birlikte sınanır. `tests/render_vehicle_cabins.gd` bu durumların görüntü tamponlarını karşılaştırır.
- Kök Motoru’nun hareketini çatlak metal, mafsal ve kök parmakları taşır. Kökler uyarıdan sonra zemindeki aynı noktadan doğar ve çekilir. Enkaz ayrı çizimlerden oluşur. Kovanın pervanesi şaftından kopana kadar gövdesiyle iner. Kovan yere değdiği anda bal peteği açılır. [Kök Motoru kaynakları](art-sources/root-engine) · [Kovan çarpışma pozları](art-source/m1-hive-ground-impact.png)
- Tavşan koşusundaki alevler iki katmana ayrılır. Namlu parlamaları silahın ağzına oturur. Light’ın dil boyları ile roketin sekiz patlama karesi kendi oyun ölçeklerinde çizilir. Sonsuz koşudaki altı manzara ve bölgesel nesneler yalnız o modun paketinde dağıtılır.

## 0.71.2 · Rota levhaları ve arka plan hareketi

Rota levhalarının iki durumu 192×128 kaynak karelerde çizilir ve 88×38 görünür dünya birimine oturur. Kıyı ve rota girişlerindeki levhalar aynı bakır, ahşap ve zemin paletini kullanır. `python3 packaging/draw_m1_route_signs.py` atlası üretir. Kaynak kontrolü görünen levhayı ve ayak hizasını ölçer, tam sayı büyütmeyle çoğaltılmış düşük çözünürlüklü kareleri yakalar.

Kamera 100 dünya birimi yürüdüğünde uzak panorama en fazla 6,5, yakın saçak en fazla 15,5 dünya birimi hareket eder. Kadraj payı kısıtlıysa hareket azalır. Azaltılmış harekette panorama, saçak ve atölye kâğıdı sabit kadraj kullanır.

## 0.71.1 · Kovan etkileri ve atış okunurluğu

Duman, bal ve toz için dört gerçek kareli ayrı sıralar kullanılır. Çarpma zerreleri yalnız fiziksel yer temasında çıkar, aşağı düşen bal zeminde kesilir. Bomba yayı aynı fizik yolu üzerinde açık kenarlı koyu sınırla çizilir. [Efekt paftası](art-source/m1-hive-fx-keys.png)

`python3 packaging/draw_m1_hive_particles.py`

## 0.71.0 · Kök Motoru evreleri

İkinci ve üçüncü evrenin bekleme, hazırlık ve saldırı pozları ayrı çizimdir. Kaynak paftada port, çekirdek ve zemin noktaları ayrı ölçülür. Sağlam kareler ve enkaz akışı dâhil 18 etkin hücre vardır. [Faz kaynakları](art-source/root-engine-phase-keys.png)

## 0.70.9 · Dede ve bekçi ölçeği

Atölye rehberinin dört yeni paftası ortak ayak çizgisinde. Aynı kaynak konuşma portresini de besliyor. Fener bekçileri artık dik duran Aion’un 1,36 katı, teknisyen 1,31 katı boyda. Hediye çantası bu ortak ölçüyü kullanır. [Dede kaynak paftası](art-source/m1-workshop-elder-poses.png)

`python3 packaging/draw_m1_workshop_elder.py`

## 0.70.8 · Ağır makineler ve muhafız ana pozları

Yedi aile için 28 ayrı ana çizim yeni malzemeye kayıtlı. Her sıra bekleme, hazırlık, saldırı veya yıkım pozu kullanır. 152 çalışma karesinin ikincil salınımı yerdeki sabit gövde desteğine göre bükülür. [Makine paftası](art-source/m1-heavy-poses.png) · [Muhafız paftası](art-source/m1-warden-poses.png)

`python3 packaging/draw_m1_machine_poses.py`

## 0.70.7 · Altı mekanik tehlike

Elektrik, sarmaşık, pençe, su kapağı, rüzgâr ve kristal için ayrı malzeme çizimleri ve beş durum var. Uyarı, ilk hareket, aktif darbe ve sönme zamanı gerçek tehlike döngüsünden hesaplanır. Kristalin atış yüksekliği görsel uçla hizalanır. [Kaynak pafta](art-source/m1-trap-keys.png)

`python3 packaging/draw_m1_trap_cels.py`

## 0.70.6 · Geçit duvarları ve çukur kenarları

Yosunlu taş, yıpranmış bakır, kök ve servis duvarı aynı malzeme setinde. Çizim başlangıcı fizik yüzeyinden alınır; uzun duvarda kenar kırpılarak devam eder. [Dört duvarın kaynak çizimi](art-source/m1-retaining-edge-keys.png)

## 0.70.5 · Kavşaklar ve yakın katman

Kıyı Kavşağı ve Tepe Kavşağı ayrı panoramalar kullanır. Kanal, Teras ve Kök Geçidi’nde mevcut resim tek yönde kayar. Yakın saçak, dal ve kök pikselleri daha hızlı hareket eden saydam katmanda kalır. Azaltılmış harekette her iki katman sabit kadraja oturur. [Kavşak kaynakları](art-source/m1-fork-panorama-keys.png) · [Yakın katman kaynağı](art-source/m1-overhang-keys.png)

## 0.70.4 · Dallar, orta geçit ve Bakır Röle

Üst yolda açık gökyüzü, orta yolda taş set ve terk edilmiş servis rayı, Bakır Röle’de merkez kule uzaktan işaret olur. Üç pano bölüme özgü kaydırma sınırlarıyla aynı çiziciyi kullanır.

`python3 packaging/draw_m1_story_panoramas.py canopy causeway relay`

## 0.70.3 · Kıyı, iskele ve arena panoramaları

Fener Kıyısı açık deniz ve feneri, Kırık İskele kazık ve vinci, arena ise karanlık kök odasını gösterir. Özgün panolar görüntü üretimiyle çizildi ve kaynak boyutunda ayrıldı. Her biri kendi sahne boyu boyunca sınırları içinde kayar. Onarım alanları ve sahne dekoru dâhil bütün fizik öndeki mevcut katmanda kalır.

`python3 packaging/draw_m1_story_panoramas.py shore quay arena`

## 0.70.2 · Ağır makine ve muhafız kareleri

Yedi atlasın 152 karesinden, ayrı bir pozun parlak ayrıntılarını tüm karelere taşıyan geçiş çıkarıldı. Kaynak çizim her karenin malzemesini kendi üzerinde taşır. Saydam silüet, ayak kökeni, kare bölgeleri ve oynatma sırası önceki atlasla eşleşir.

## 0.70.1 · Geçit ve saha donanımı

Kapı kasası, rayda yükselen kapı kanadı, fişek sandığı, sinyal dolabı, tahta ikmal kasası ve gözetleme çatısı yeniden çizildi. Ayak çizgisi ve etkileşim noktası sahnede sabit kalır. Fişek sandığını çizerken yakındaki gerçek platform veya zemin kullanılır. [Üretim paftası](art-source/m1-field-prop-keys.png)

```sh
python3 packaging/draw_m1_field_props.py docs/art-source/m1-field-prop-keys.png
```

## 0.70.0 · Sahne ölçeği ve malzeme

Kök Motoru, kahramanlarla aynı ışık yönü ve malzeme kontrastı için Mission 1 referansı. Koyu kontur silueti ayırır. Bakır, ahşap, yaprak ve camın ışığı farklıdır. Ortak oyunda küçük bir kabuk, büyük bir makine ve uzaktaki bir manzara farklı ayrıntı düzeylerinde çizilir. Kaynak dosyalar RGBA ve en az 128 px kenarlı. Yeni paftalar, çizildikleri oyun alanını her dünya pikseline iki kaynak texel düşecek şekilde kaydeder. Bu ölçü karelerin dosyadaki boyutunu ve sahnedeki ölçeğini birbirinden ayırır.

Mission 1 renk ve malzeme paftaları 28 ailedeki 415 kareyi kapsar. 20 eşya ve ikmal ve 18 kapı karesiyle birlikte 453 kayıt vardır. Kare sınırları, ayak ve çizim kökeni [pafta kaydında](../assets/CAMPAIGN-COLOR-PASS.json) bulunur. Eşya kutu ölçüsü ve eldeki silahın tutuşu ayrı kaydedilir. Kare seçimi, çarpışma ve saldırı zamanları oynanış durumuna bağlıdır. Arka planda ve Sonsuz koşuda parallax ekrana çizilirken piksel sınırına oturur.

Pafta yenilerken bir kareyi normal oyun yakınlığında ve hareket içinde kontrol et. Bekleme, yürüme, saldırı hazırlığı, darbe ve ölüm arasındaki geçişte zemini, namluyu, açık hedefi ve silueti karşılaştır. Küçük UI simgesi için okunaklılık, tam ekran pafta için kayıt denetimi gerekir. `python3 packaging/inspect_visual_assets.py --json build/test-results/visual-assets.json` kaynakları, yeni kayıtlı bölgeleri, örnekleme oranını ve pafta özetlerini doğrular.

Üretim paftaları [art-source](art-source/) altında paket dışında tutulur. Pillow ile aşağıdaki komutları çalıştır.

```sh
python3 packaging/draw_m1_root_engine_body.py docs/art-source/root-engine-reference.png docs/art-source/root-engine-poses.png docs/art-source/root-engine-phase-keys.png
python3 packaging/draw_campaign_pixel_pass.py
python3 packaging/draw_m1_machine_poses.py
python3 packaging/draw_m1_hive_defeat.py
```

## 0.25.0 · Oyun içinde bağlanan yeni pozlar

`FORGE-HEROES-PROVENANCE.json` dört yeni kaynak PNG'de 124 bağımsız çizimi kaydeder: ağızda silahlı Ömer/Melun için 24, altı kahramanın araç kapağına tırmanması için 36, normal ve ağızda yönlü nişan için 64 poz. On çizilmiş animasyon dizisi vardır; ters oynatılan altı inme dizisi ve 64 tutulmuş yön pozu yeni çizilmiş ek döngüler diye sayılmaz. [Kaynak ve oynatma kuralları](FORGE-HERO-ART.md).

`forge-items.png` 20 ayrı silah/destek nesnesi içerir; bunlar statik çizimlerdir. Mevcut meyve sanatı korunur. Eski 76 PNG'nin baytları değiştirilmedi. Yeni kaynaklar kullanıcı isteğiyle AI destekli üretildi; bu üretim kanon veya nihai görsel onayı iddiası değildir.

Araçlar mevcut 84 çizimi kullanır. `FORGE-VEHICLES-PROVENANCE.json` görünür gövdeyi, zemin temasını, gövde işaretini ve gerçek namlu ucunu ayrı kaydeder. Ayakta referans, elde tabancalı nötr Aion gövdesidir (73,243 dünya pikseli). Araçlar bunun iki katı, kurtarılabilir kızlar 1,75 katı yüksekliğindedir. Tüm kareler sabit ölçek kullanır ve ayaklar ya da araç desteği zemine oturur. Gövde ölçeği görünür silüetten ölçülür. [Araç kayıt ölçümleri](FORGE-VEHICLE-ART.md).

Binmede araç zeminde sabit kalır; karakterin .45 saniyelik tırmanışı kapağın ön gövdesiyle maskelenir. Ana karakter içeride tamamen gizlenir. Sola/sağa inme sırasında iki gövde katmanı aynı yöne bakar. Koyun takipçilerinin görünür kargo desteği korunur. Animasyon kapatıldığında ağız pozunun statik karesi ile namlu fiziği aynı kareyi kullanır. Fizik aktörünü kare hizasını örtmek için oynatma veya farklı kaynakları her kare ayrı ölçekleme yoktur.

## Kimlik ve kaynak

0.20.0 temel sanat katmanı: Aion, Ömer, Melun, Kutsanmış, Emre ve Eren için altı yeni `pixel-*.png` paftası. Kullanıcının kedi referansı; malzeme gölgeleri, seçici koyu kontur, renk kümeleri ve okunaklı siluet için kalite yönüdür; kostüm veya tür kopyası değildir. Özgün model referanslarının renk, tür ve ayırt edici kıyafetleri korunur. Bu çizimler, kullanıcının istediği oyun içi render yenilemesidir; pafta dosya adları yeni kanon onayı anlamına gelmez. Eski bütün kahraman PNG'leri byte düzeyinde korunur. 0.22.0 güncel katman: Aion ve iki ayaklı Kutsanmış için `polish-aion/sheep`; bu ikisinin alçak omuz taklası için `polish-rolls`; Ömer süzülme/kanat çırpma ve Eren şarj/sıçrama için `polish-abilities`; karga/cüce için `polish-enemies`; sekiz meyve ve on güç nesnesi için `polish-pickups`. Diğer dört kahramanın çalışan çizimleri korunur. Yeni kaynakların kesim/kare/ölçek/ankrajı `POLISH-PROVENANCE.json` içindedir. Güncel temel kaynak: `PIXEL-HEROES-PROVENANCE.json`; eski kayıtlar tarihsel/geri dönüş kaynağıdır.

Kareler eşit varsayılan genişliğe körlemesine bölünmez: gerçek atlas bölgeleri, şeffaf kenarlar ve ortak anatomik referans kullanılır. Güncel yatay hizalama; burun, yanak, göz ve yüz konturunu birlikte içeren, elle incelenmiş bütün-yüz RGB/alpha şablonuyla ölçülür. Tek renkli iris araması kullanılmaz; Aion'un mavi rozeti veya silahı göz sayılmaz. Kapalı gözler de aynı bütün-yüz alanıyla kaydedilir. Gerçek kaynak bileşeni komşu satırın sınırına uzanıyorsa tam siluet geri alınır; kulak/ayak kesilmez ve komşu karakter yapıştırılmaz. Kuyruk/gaga/uzak göz/yüzgeç yanlış pivot olamaz. Fizik konumu kare hizasını örtmek için oynatılmaz.

Paftaların mevcut piksel çözünürlükleri korunur; ortak yeni bir 16/32 piksel ızgarasına yeniden örneklenmez. Nearest filtre, izole kare dokuları ve piksele yuvarlanan çizim kullanılır. Kahraman başına ölçek animasyon boyunca sabittir. Mantarın amaçlı devliği ve küçük takipçiler ayrı davranıştır. Süre ve kare seçimi mevcut `frame_bank.gd`, `game.gd` ve provenance verisindedir; bütün hareketlere tek FPS dayatılmaz.

## Arayüz

Renklerin tek kaynağı `scripts/interface_options.gd`: koyu zemin `181620`, yüzey `27212e`, metin `f5ebd9`, vurgu `ffcf8c`, birincil `81374e`. Açık temanın karşılıkları aynı dosyadadır. Normal metin ve sınırlar için sayısal kontrast testleri vardır; bu bütün ekranın WCAG sertifikası değildir.

Normal arayüz SystemFont + güvenli sans yedeği; seçilebilir Pixelify Sans ve lisansı korunur. Marka/logo/dekoratif dünya metni pixel yazı kullanabilir. Panel köşeleri 0, sınırlar 2 mantıksal piksel, odak 3 piksel. Dokunmatik daireler basamaklı piksel kenarlı ergonomik istisnadır. Durumlar metin, işaret, odak çerçevesi, bekleme yayı ve kullanılamaz çizgisiyle anlatılır.

## Fragaria

`assets/fragaria-strawberry.png` referanstan üretilmiş şeffaf oyun türevidir; resmî nihai logo olduğu iddia edilmez. Özgün Drive referansları değiştirilmeden saklanır; `FRAGARIA-PROVENANCE.json` kaynağı açıklar. Siyah açılış zemini, büyük merkez çileği, Fragaria Interactive, on parça kırmızı/pembe/yeşil/açık gri çubuk ve gerçek sürüm. Web yüzdesi doğrulanan PCK akış baytlarına, yerel yüzde ResourceLoader ilerlemesine bağlıdır. Başlangıç/doğrulama aşaması belirsiz gösterilir; sahte bekleme süresi yoktur.

Kutlamada `evolution-celebrants.png` içindeki sekiz farklı mevcut kimlik kullanılır; yeni kanon kişi icat edilmez. Normal kutlama arka bankta kalır, dünya ilerledikçe geriye kayar. Hareket azaltma kamera sallanması, renk dalgası ve dekoratif konfetiye uygulanır; kahramanın koşusu dondurulmaz.

## Zamanlama ve ölçüm

Fizik 60 Hz, sunum hedefi 60 FPS'tir; bu fiziksel Poco'da ölçülmüş hız değildir. Koşu çevrimi174 dünya pikselidir; altı kahraman da altı farklı çizilmiş ana koşu pozu kullanır. Adım hızı dünya hızıyla artar; kopya karelerle sayım şişirilmez. Baykuş süzülme çevrimi 1 saniye; zıplama kareleri hız/uçuş evresine bağlıdır. Takla en az 0,68 saniye ve ileri saat yönündedir. Saldırı/ateş için kendi keyframe ve temas zamanlamaları korunur. Tek küresel FPS ile bütün paftalar yeniden örneklenmez. Sunucu software-GPU rAF kayıtları Drive doğrulamasında tutulur; cihaz benchmark'ı sayılmaz.

## 0.20.0 pafta sözleşmesi

Altı kaynak paftada11 satır ×6 gerçek çizim =396 çizim vardır. Kaynak PNG'lere yeniden boyutlandırma, palet filtresi veya rötuş uygulanmaz. Keskin siluet için alpha192 altındaki puslu kenar artıkları çizim span'ına alınmaz; bu, yeni çizim veya ek kare diye sayılmaz. PNG'ler kullanıcı yetkisiyle görüntü üretim aracıyla oluşturuldu; elle çizilmiş üretim iddiası yoktur.

| Satır | Eylem | Seçim |
|---|---|---|
| 0 | Bekleme |1,5s nefes/göz kırpma |
| 1 | Silahsız koşu/takipçi |174 dünya px çevrim |
| 2 | Sıçrama/iniş | Fizik hızına ve uçuş evresine bağlı |
| 3 | Tabancalı koşu |174 dünya px çevrim |
| 4 | Ateş | Mevcut0,30s animasyon;0,32s atış aralığı |
| 5 | Alçak omuz taklası | Eğil → el/kanat yere → omuz → kalça → ayak → alçak bekle; tek tur |
| 6 | Hasar/düşüş | Mevcut1,25s ölüm evresi |
| 7–9 | Donma, yanma, kül | Mevcut durum süreleri |
| 10 | Özel hareket | Aion çift sıçrama, Ömer kanatlı süzülme, Melun dört ayak depar, Emre şarj pozu; diğerleri kendi hoplama pozu |

`frame_bank.gd` eski mantıksal eylemleri güncel paftalara yönlendirir. Her kahramanın bütün satırlarında tek ölçek vardır; zıplama/saldırı/depar boyut büyütmez. Takla fizik kökeni sabittir; omuz hareketi çizilmiş pozdan gelir. Basılı tutunca son alçak kare bekler, ters/top döngüsü yoktur. Ömer'in kanat hareketi korunur; yüz sağa sola gezmez. Emre'nin güç biriktirmesi takla satırından değil ayrı şarj satırından çizilir. Havada silah ekinin kesimi daraltılmıştır: ikinci yüz/yanak taşınmaz. Mermi çıkışı yeni namlu ölçüsünü kullanır. Çarpışma kutuları, seviye temposu, kayıtlar, kontrol şeması ve beceriler değiştirilmez.

Kontrol: `python packaging/register_pixel_heroes.py` (Pillow/NumPy/SciPy; PNG'leri değiştirmez), `tests/test_pixel_heroes.gd`, `tests/browser_quality.py`. Başarılı derleme, sanatın kullanıcı tarafından onaylanması veya fiziksel cihaz testi yerine geçmez.

### Element durumlarında sabitlik

Donma ve yanmada büyüyen efekt sınırı, karakterin X kökeni değildir. Bu iki satır da anatomik baş penceresinde sınırlı bütün-yüz araması kullanır; ağır buzda Emre'nin kravatı yüz yerine seçilemez. X ortak yüz işaretine kaydedilir, mevcut zemin Y'si ve tek karakter ölçeği korunur. Bu72 pozun bankadaki kaydı ve gerçek oyun sahnesindeki seçimi ayrı denetlenir. Normal koşu/sıçrama/ateş/takla/özel/ölüm pozlarının bayt verisi bu son düzeltmede değişmemiştir. `tests/render_pixel_states.gd`36 gerçek native-rendered hasar sahnesi üretir; bunlar açık durum fixture'ıdır, normal giriş kanıtı değildir.

## 0.22.0 temas ve oynatma sözleşmesi

Zemindeki karelerde gerçek opak ayak tabanı yol referansına oturur; yatay hiza bütün yüz alanıyla belirlenir. Uçuşta baş/gövde referansı sabittir. Farklı çözünürlüklü bir paftanın tek sabit kaynak ölçeği, nötr kafanın oyun ölçeğiyle kalibre edilir; fizik aktörü kaydırılmaz ve aynı klip içinde ölçek değiştirilmez. Aion/Kutsanmış yeni taklaları saat yönünde ileri omuz dönüşü yapar; top silueti kullanılmaz. Basılı takla 0,62 saniyelik altı-kare döngüdür. Ömer flap 0,30 saniyelik altı gerçek pozdur; süzülme altı poz/1 saniyedir. Eren şarjı, 1,2 saniyelik gerçek birikime göre altı poz arasından seçilir. Meyve/güç simgeleri tek merkez referansıyla toplanma noktalarına çizilir; yeni buff veya hasar kuralı getirmez. Flora opak bağlı kök bileşenine kayıtlıdır; zemin çizgisinden 5 piksel yukarı yerleştirme kaldırıldı.

Yükleyicide kullanıcının son kararı önceki kırmızı/pembe/yeşil referansın üzerindedir: dolan tüm parçalar, yüzde ve belirsiz hazırlık noktaları `#ed394e` çilek kırmızısı. Gerçek ölçülemeyen hazırlık aşaması sahte yüzde göstermez.

## Pixel-art zemin malzemeleri

`terrain_view.gd` altı biyom için proje içinde kodla çizilmiş malzeme şeritleri üretir; dışarıdan görsel/asset alınmaz. Her biri1024×96 kaynak pikseli, dünya ölçeği2; tekrar aralığı2048 dünya pikselidir. Kumtaşı, kar/buz ve arduvaz, yosunlu toprak/kök, taş döşeme, orman toprağı ve bazalt ayrı sınırlı paletler kullanır. Yüzey ışığı üst soldadır; aşağıdaki ayrıntı koyulaşır ve kontroller arkasında sakinleşir. Kenarlardan taşan motifler doku içinde sarılır. Dokular biyom başına önbelleğe alınır, her kare yeniden üretilmez.

Görsel destek çizgisi `game.ground` olarak kalır. Kaynak veya fizik aktörüne dikey kaydırma uygulanmaz. Çukurlar mevcut ön katmanda zemini keser; mevcut çarpışmalar değişmez. Doku tekrarı ve tüm çizim dikdörtgenleri aynı piksel ızgarasını paylaşır. Biyomlar mevcut karışım oranını kullanır; yarı saydam doku kendi yarı saydam dolgusunun üstüne ikinci kez karıştırılmaz. Derin dolgu yalnız dokunun altından başlar. Kök/bitki/ayak ve kontrol geometrisi korunur.
