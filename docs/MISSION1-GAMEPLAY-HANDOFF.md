# Mission 1 · Oynanış geliştirme devri

Bu belge Mission 1 oynanış çalışmasının tek devir defteridir. [M1-DELIVERY.md](M1-DELIVERY.md) tarihsel teslim kaydıdır; bu çalışmanın güncel durumu buradadır. Mission 2 geliştirmesi kullanıcı Mission 1'i kabul edene kadar başlamaz; Mission 1 sonucu oyuncuyu Mission 2'ye göndermez.

## 0.90.0 · Fifth review round

Fifth whole-game review: enemies and sections, the front end and web shell, and the hero and enemy art. Every finding was reproduced headless or in a rendered frame before it was fixed.

- Desktop: closing the window (close button, Alt+F4, Cmd+Q) quits again during the campaign; it used to be ignored there.
- The water sluice next to keeper 5 no longer shoves the hero out of a rope cut (it cancelled the cut whenever it fired mid-cut).
- Foes that never walk (causeway seed, terrace mirror) no longer spawn inside a crate cover, where shots could not reach them or leave it.
- Heavies and mini-bosses flash on every non-lethal hit, so damage reads on the sprite, not only on the small bar.
- Rabbit and Eren, who have no drawn death cels, now fall with a bruised, flickering tint instead of freezing in a smiling crouch.
- Sheep, Rabbit and Eren draw their face over the held gun, as Aion already did, so the pistol no longer looks held in the mouth.
- The keeper's gift label stacks below her "Thanks!" caption instead of cutting into it.
- Portrait phones: the sprint hint sits under the stick in the touch band instead of over the hero's legs; the hero ability line on character select is measured with the real font and steps its size down to fit above Start.
- Controller Settings name the B binding "Grenade", which is what it does in the campaign (it said Roll).
- Web: changing language inside the campaign also switches the update button's language.
- New suite `campaign_review5_fixes` (14 checks).

## 0.89.0 · Fourth review round

Fourth whole-game review: three reviewers covered movement and combat, saving and mission flow, and the phone screen and controls; every finding below was reproduced headless before it was fixed.

- Leaving a practice run after a failed save goes to the main menu instead of opening a mission pause whose Save button could overwrite the real saved mission.
- The practice "Save" retry writes again once storage works, so earned medals and berries are no longer stuck unsaved.
- Rabbit, Eren and Frog: letting go of a held jump during a rope cut no longer leaps out of it, and a jump pressed just after running off a ledge now leaps (coyote time, as the other heroes already had).
- An older-format save (no encounter data) restores with foes stepped back from the rally point, so the hero no longer lands on a patrol.
- Timed traps on solid ground keep 90px clear of pit edges, so a pit jump never lands inside one.
- Keyboard: a direction or Fire key held through a section change, a respawn or a pause works again without re-pressing.
- Short landscape phones: the briefing, Controls and Game Over panels scroll when they do not fit.
- Gamepad: one stick push moves menu focus one step, not two.
- The campaign text-size setting steps 100/125/150/200% like the main menu (it could reach 225%).
- The shell craft's touch button says Jump, which is what it does; Turkish font setting reads "Piksel font".
- New suite `campaign_review4_fixes` (17 checks).

## 0.88.0 · Üçüncü tur inceleme (9 Aralık 2026)

- Kayıt: `section_losses_start` ve `section_best_chain` restore sonrası `enter_section` tarafından sıfırlanıyordu; devam eden oyuncu öldüğü bölümde "temiz" alıp kazandığı "zincir"i kaybediyordu. Düzeldi (CONFIRMED).
- Profil: görev doğrulaması düşen kayıt `host.saved={}` bırakıyor, ilk kayıt bütün profili siliyordu. Artık `best_score, medals, berries, sections, daily_best, daily_streak, rank_s, cosmetic, cosmetics_seen, performance` korunur, `phase:"dead"` ile devam önerilmez.
- Kapanış: brifingten açılan Stil/Pratik/yeniden başlat menüsünde pencere kapanınca taze dünya kayıtlı görevin üstüne yazılıyordu. `run_live` bayrağı `begin_new`/`resume_saved` ile açılır, pratik bitince kapanır.
- Görüntü: kurtarma teşekkürü ve hediye adı 844×390'da ~8 px'ti; artık `font_size(17/16)` ve koyu zemin. Çıkış bayrağı kahraman ve atışların arkasında. 320 px haritada çakışan adlar düğümün üstüne geçer. Hareket azaltmada `melee`/`rescue_cut` 3. kare.
- Bölüm: su havzası akıntısı (x 5520–6350) 0,6 sn'lik ip kesmede kahramanı 83 px sürükleyip `water:keeper:3` kesimini boşa çıkarıyordu; artık kesim sürerken itmez. fork_one teknisyeni iskele evinin içine (x≈1095) yürüyordu; artık x≈1180'de duvarda durur.
- Dokunulmayan: Teras `garden_vantage` tohumu ve platformu yokuşun 15–39 px içinde (öldürülebilir; taşımak zırhlı kirpinin atışını bozmuştu). Su sürgüsü yanındaki 5. kurtarmada itme zamanlaması, Teras sarmaşık tehlikesinin bazı tohumlarda çukura düşmesi, eski kayıtlarda kontrol noktalarının düşmana yakınlığı doğrulanmadı.
- Sweep (CONFIRMED): 11 bölüm × 8 tohum; ulaşılamayan toplanacak, çukurdaki düşman, desteksiz bekçi veya geçilemeyen çıkış muhafızı yok.

## 0.87.0 · Android geri tuşu (9 Aralık 2026)

- Önce: Godot'nun varsayılan `quit_on_go_back=true` ayarı yüzünden Android geri tuşu görevin ortasında uygulamayı kapatıyordu (yalnızca kontrol noktası kaydı kalıyordu).
- Şimdi: `project.godot` içinde `config/quit_on_go_back=false`. `AionCampaignGame.go_back()`: oynarken Duraklat; açık menüde `menu_back()` (Duraklat → devam, harita/ekipman → Duraklat, ayarlar → önceki, brifing → ana menü); `dead` ve `complete` → ana menü; ölüm/geçiş/boss girişi sırasında `pause_when_playing`. Ana sahne `go_back(true)`: dil seçici kapanır, ayarlar/yardım → önceki sayfa, sonuç → ana menü, patron listesi → karakterler, ön ekran → `quit_game()`. Esc aynı yolu kullanır ama hiç çıkış yapmaz.
- Test (CONFIRMED, başsız): proje ayarı, oyunda geri → Duraklat, Duraklat'ta geri → devam. Ana sahne sondası: ayarlar ve patron listesinden geri → karakterler. Gerçek Android cihazda denenmedi.

## 0.86.0 · Kızların elleri ve ikinci tur onarım (9 Aralık 2026)

- Eller: kullanıcı A/B karşılaştırmasında aynalanmış eli seçti. `packaging/fix_keeper_hands.py` ilk karede el maskesini renk kuralıyla bulur, sonraki 11 karede eli bir önceki konumdan izler (alan sapması %20'yi aşarsa önceki el biçimiyle sınırlanır), eli ana eksen boyunca yansıtır, boşalan pikselleri en yakın el dışı pikselle doldurur ve dış çizgiyi yeniden çizer. İkinci kez çalıştırılmaz (`assets/KEEPER-HANDS.json`). Bilinen kusur: 1 numaralı bekçinin 10. karesinde manşete yakın küçük bir leke kalıyor (oyun ölçeğinde 1–2 piksel).
- Şarjlı zıplayıcılar (tavşan, Eren, kurbağa): bekleme sırasında kenardan çıkan kahraman koyote süresi içindeyse şarjsız zıplama yapar; havada basılan zıplama tamponlanır ve inişte tutuluyorsa şarj beklemesine, bırakılmışsa şarjsız zıplamaya döner. Ölçüm (CONFIRMED): su çukuru kenarında 50/100/150 ms dokunuş artık zıplıyor (önce yalnızca 50 ms).
- Bilerek değiştirilmedi: dolu özel silahla ve boş tabancayla ölen kahraman 0 mermiyle döner; `campaign_forge_relay` ve `campaign_rhythm` bunu tasarım kuralı olarak sabitliyor.
- Zırh iadesi: özel silahın son mermisi kapalı zırha çarparsa silah 1 mermiyle geri verilir.
- Araç: `CampaignVehicles.step` yerçekimini 1/60 sn dilimlerle uygular; tepe 60/30/20 fps'te 118,9/118,9/118,4 px.
- Giriş: geçiş veya yeniden doğuş sonrası sürükleme olayı çubuk alanındaysa parmak çubuğa yeniden bağlanır; Ateş düğmesinde hareket eden parmak ateşe döner (hiç kımıldamayan parmak için Godot olay üretmez).
- Odak: oyun dışı durumda (ölüm, yeniden doğuş, geçiş, boss girişi) odak kaybı `pause_when_playing` bayrağını kurar, oyun ilk oynanabilir karede Duraklat açar.
- Kayıt hatası: Game Over ekranında Ana menü artık Duraklat menüsü açmaz; `close_menu` yalnızca duraklatılmış dünyayı sürdürür.
- Rapor: açıldıktan sonraki 600 ms içinde Space/Enter/A/X/Start yok sayılır.
- Testler: `campaign_play_fixes` 49 denetim, yeni `campaign_host_fixes` 4 denetim; dördü de eski kodda düşer.
- Doğrulanmayan: Android geri hareketi görevi kapatabilir (`quit_on_go_back` varsayılan); başsız test edilemediği için dokunulmadı.

## 0.85.0 · Teras bekçisi ve Geçit rotası (9 Aralık 2026)

- Teras bekçisi: bekçi yalnızca 1,12 sn'lik toparlanma evresinde hasar alır. Kapalıyken zırha çarpan mermiler önceden tükeniyordu, tabanca bitince saldırı bıçağa dönüyor ve yerden bekçiye ulaşılamıyordu. Artık `campaign_world.gd` bu isabette `CampaignWeapons.refund_round` çağırır ve `armour_hit` olayı yayar. Yalnızca tetik başına tek orta mermi (`refundable`) geri gelir; sürüşte ve saçmalarda geri verme yok.
- Ölçüm (CONFIRMED, `tests/test_campaign_play_fixes.gd`): 6 kahraman × 150/260 px × 60/30 fps; tümü 25 sn sınırının altında, 8–16 sn, hasar yok. Eski kodda 3 denetim düşer. Paket 35 denetim, 0 hata.
- Geçit rotası: geometri değişmedi; x=1230'da alt zeminden 6 kare zıplayıp sağa yürüyen her kahraman `causeway` dalına girer (denetim her kahraman için).
- Bot (`tests/play_campaign_expansion.gd`): bekçileri uçan hedefi saymaz; çıkıştan 650 px içindeki muhafızları atlamaz; Geçit kenarında zıplar; şarjlı zıplayıcılarda (tavşan, Eren, kurbağa) tuş basılıyken yeniden basmaz; fork_two'da kapak kapalıyken kilidi geçerse geri dönüp ateş eder. Önceki başarısızlıklar (tavşan/Eren Geçit, tavşan Kökler) bot hatasıydı, oyun hatası değil.
- Sonuç (CONFIRMED, 60 fps): Su, Teras, Geçit, Kökler × 6 kahraman = 24/24 bitti. Örnek: tavşan Geçit 347 sn, Eren Geçit 392 sn, tavşan Kökler 448 sn.

## 0.84.0 · İskele ve geçitler

Kısa atölye ilk hava atışını öğretir. Tek ve çift bomba ikmalleri ile atış güçlendirmesi gerçek ödülü gösterir. Kanal, teras ve kök geçidi kendi hedefini taşır. Çıkıştaki canlı muhafızın yönü HUD’da görünür. Sekiz bekçinin taban kayıtları, Kök Motoru’nun açık çekirdeği ve evre geçiş sesleri yenilendi. Dört rota testi kıyıdan arenaya gerçekten geçilen sahneleri doğrular.

## 0.83.0 · Baştan sona oynanış onarımı (8 Aralık 2026)

- Yöntem: dört bağımsız kod incelemesi (hareket/dünya, düşman/boss/kurtarma, ana makine/giriş/kayıt, bölüm verisi/çizim maliyeti) ve `tests/play_campaign_expansion.gd` tam görev botu 6 kahraman için 60 ve 30 fps'te. Her düzeltme önce bir sondayla doğrulandı, sonra `tests/test_campaign_play_fixes.gd` içine alındı (eski kodda 14 denetim düşer).
- Zıplama: `campaign_world.gd` yerçekimini en fazla 1/60 sn'lik dilimlerle uygular. Tepe yüksekliği 60 fps 118,9 px; 30 fps 113,7 → 118,9 px; 20 fps 108,5 → 118,4 px (örnekleme).
- Çukur: koruma (yeniden doğuş, bölüm girişi, kalkan toparlanması) varken düşen kahraman `CampaignGround.return_to_lip` ile can kaybetmeden yakın kenara konur. Önceden çukurun dibinde yürüyüp karşı kenara 1000 px sıçrıyordu.
- Giriş: Godot yalnızca ilk parmağı fare tıklamasına çevirir. `CampaignInput.second_finger_button` ikinci parmağın altındaki düğmeye bırakınca basar (Duraklat, Devam seçici, menüler). Yeniden doğuş sırasında çubuğa konan parmak kaydedilir.
- Günün Rotası: duraklat menüsündeki ve ölüm menüsündeki Yeniden Başlat `world.daily` anahtarını taşır.
- Devam sayacı: sekmeye dönüşteki ilk kare en fazla 0,5 sn harcar (önce tek karede bitebiliyordu).
- Sülük: yavaşlatma yalnızca hasar gerçekten işlediğinde uygulanır.
- Yeni rekor: yalnızca genel `best_score` aşılınca; rota/kahraman kayıtları ayrı tutulur.
- Bölüm verisi: zemin içine düşen boş platformlar (Kanopi geçidi) tepeye göre yükseltilir; üstünde düşman olan Teras platformu bilerek yerinde bırakıldı (düşmanı taşımak atış açısını değiştiriyor, zırhlı kirpi yokuş aşağıdan ıskalıyordu). İlk çatal el bombası yürüme yolunun içinden altına alındı.
- Çizim: kahraman gövdesi ve silah yerleşimi karede bir kez; palet ayrıştırma, toparlanma noktaları ve mermi pozları için ucuz önbellek anahtarları. `draw_world` 623–651 → yaklaşık 470–490 µs (başsız, 844×390, 7 ölçüm medyanı). Yazı önbelleği ölçülebilir kazanç vermediği için eklenmedi.
- Bot: sekiz yönlü nişan, iskele evine eğilerek giriş, ulaşılamayan uçanı 12 sn sonra bırakma, takılınca zıplama. Sonuç: Kıyı → Rıhtım → Çatal → Su/Kanopi → Kökler → Röle → Kök Motoru 60 fps'te 3/6, 30 fps'te 5/6 kahramanla bitti. Teras bekçisinde bot yavaş kalıyor (bekçi 1 cana kadar indirildi); Geçit rotası botla oynanmadı.
- Bulunup dokunulmayan: dar Su/Teras çukurlarına zıplamadan yürüyerek girilen kahraman karşı kenara çıkar (çukurları ölümcül yapmak oyunu zorlaştırır). Tarayıcı araç çubuğu boyutu değiştirince tutulan girişler bırakılır (doğrulanmadı). Geçit dalı Su ve Kanopi dallarından yaklaşık 17.000 px kısa.

## 0.82.0 · Daha hafif kare (7 Aralık 2026)

- Ölçüm: 844×390 dokunmatik düzen, başsız yazılım çizimi, bölüm başına iki konum. Çizim işlemci süresinin yarıdan fazlası `RunnerTerrainView.draw_campaign_floor` içindeydi: her karede 314 şerit için `floor_at` örneği ve sözlük oluşturma (şerit + birleştirme 900–1300 µs).
- Düzeltme: `campaign_chunk_runs(world, chunk)` 256 birimlik dünya hizalı parçaların çizim koşularını bir kez üretir; anahtar dünya örneği, bölüm ve çukur listesidir. Çatal bölümlerinin zemini pompa ve kapak durumuna bağlı olduğu için önbelleğe alınmaz.
- Sonuç (aynı makine, aynı sahneler): zemin 1100–1700 → 110–510 µs; `draw_world` 2000–3600 → 760–2000 µs. Telefon ölçümü yok; oran telefonda da geçerli olmalı ama mutlak süre ölçülmedi.
- Koruma: `tests/test_frame_budget.gd` önbellekli parçaların taze örneklenenle eşit olduğunu ve altı parçanın 150 µs altında kaldığını denetler.
- Silinen ölü kod: `campaign_world.gd` `ARMED_ART`, `ARMED_HEROES`; `frame_bank.gd` `LOW_ROLLS`; `game.gd` `ADVENTURE_DATA`, `EVOLUTION_DATA`; `campaign_game.gd` `result_records`; üç kullanılmayan sabit.
- Bulunup dokunulmayan: doku belleği başlangıçta yaklaşık 340 MB, tüm bölümlerden sonra 450 MB (başsız ölçüm). En büyük tek doku `mission1-assists.png` 4096×3072 (48 MB) açılışta yüklenir. Küçültmek görsel kaliteyi, tembel yüklemek ilk yardımcı anında takılmayı etkiler; karar bekliyor.


## 0.75.0 · Vuruş hissi, bölüm provası, rütbe rozeti (6 Aralık 2026)

- Vuruş hissi (`scripts/campaign_feel.gd`, CampaignFeel): ana sahne tam dünya adımlarını gerçek zamanda bekletir; `CampaignWorld` değişmedi. Süreler: yenme 35 ms, ağır/çoklu/bombalı yenme 60 ms, kahraman hasarı 70 ms, Kök Motoru evre kırılması ve ölümü 110 ms. Tek duraksama en çok 120 ms, iki duraksama arası en az 180 ms (boss kırılması hariç). Aynı tohumlu dövüş his açık, kapalı ve azaltılmış harekette aynı puan, yenme ve dünya zamanını verir.
- Sarsıntı yalnız çizim sırasında kamera ve zemin çizgisini kaydırır (en çok 8 sahne birimi, karesel sönüm); HUD, dokunmatik düğmeler, `view.at()`, nişan ve QA verisi görmez.
- Titreşim: kol ve dokunmatik telefon, mevcut `pad_haptics` tercihiyle; bu satır artık görev ayarlarının 2. sayfasında da var. Varsayılan kapalıdır.
- Azaltılmış hareket duraksamayı ve sarsıntıyı kapatır; sarsıntı ayrıca ana menüdeki `effects` tercihine bağlıdır.
- Depar ipucu: ilk gerçek depardan ya da 8 saniyelik oyun zamanından sonra 0,6 saniyede söner, yeni koşuda döner.
- Bölüm provası (`scripts/campaign_practice.gd`, CampaignPractice): görev ekranından açılır, yalnız profilin ulaştığı bölümleri ve Kök Motoru'nu listeler, bölümün giriş kontrol noktasından standart donanımla başlar. Madalya ve gizli çilek profile yazılır; görev rekoru, en hızlı bitirme, S rütbesi, günlük sonuç ve seri değişmez; süren görevin kontrol noktası kaydı korunur.
- Sonuç ekranı: `scripts/campaign_rank_badge.gd` rütbeyi kodla çizilen, damga animasyonlu rozet olarak gösterir; yeni rekor etiketi eklendi. Azaltılmış harekette son hâl hemen görünür.
- Testler: `tests/test_campaign_feel.gd` (83 kontrol), `tests/test_campaign_practice.gd`. Ekran görüntüleri `review/0.75-practice/`.
- Doğrulanmayan: gerçek kol ve telefon titreşimi; duraksama ve sarsıntının gerçek telefondaki hissi.

## 0.74.0 · Kod sağlığı ve test güveni (5 Aralık 2026)

- `scripts/campaign_game.gd` 2100 → 1152 satır. Yeni modüller: `campaign_audio.gd` (CampaignAudio), `campaign_save.gd` (CampaignSave), `campaign_menus.gd` (CampaignMenus), `campaign_input.gd` (CampaignInput), `campaign_web_bridge.gd` (CampaignWebBridge). Hepsi `host: AionCampaignGame` alan statik işlevlerdir; durum ana sınıfta kalır, testlerin ve köprünün çağırdığı eski adlar tek satırlık yönlendiricidir.
- Satır cırcırı: `packaging/check_line_lengths.py`, `scripts/` altında 300 karakteri aşan satırları `packaging/line_length_baseline.json` ile karşılaştırır (53 satır); sayı artarsa ya da yeni bir betik uzun satır içerirse CI kırılır. `--update` yalnız düşürür.
- Kare bütçesi: `tests/test_frame_budget.gd`, 5 tohumlu koşunun ortancasını sınırla karşılaştırır (ör. tam `_process` 285 µs, sınır 8000 µs; gerçek çizimli kare 1966 µs, sınır 25000 µs). Sınırlar yavaş CI makinesi için geniştir; gerileme yakalar, hız kanıtı değildir.
- Android: `packaging/android_smoke_retry.py`, duman testini yalnız çıktıda ya da logcat'te `android.os.DeadSystemException` / `FATAL EXCEPTION IN SYSTEM PROCESS` varsa bir kez yeniden çalıştırır; ilk deneme `build/android-smoke-attempt1.txt` olarak saklanır. Oyun hatası yeniden denenmez.
- Kurtarma botu: 0.72.0'daki dokunmatik yatay yakınlaştırma (1,12) botun dünya-ekran dönüşümünde yoktu; atışlar ıskalıyor ve arama takılıyordu. Görev durumu `world_zoom` yayınlar, `tests/browser_forge.py` onu kullanır. Yerelde düzeltmeden önce 4 koşunun 1'i, sonra 4'ü geçti.
- Doğrulanmayan: Android tekrar yolu yalnız sahte çalıştırıcıyla sınandı; gerçek emülatör ölümünde denenmedi.

## 0.73.0 · Günlük seri, paylaşım ve görünümler (5 Aralık 2026)

- Seri: `CampaignProgress.streak(profile, today)`; profil anahtarı `daily_streak = {last, count}` yalnız günlük görev bitince güncellenir, bu yüzden 30 günlük `daily_best` kırpması seriyi bozmaz. Son gün bugün ya da dünse seri yaşar. Eski kayıtlar seriyi `daily_best` günlerinden kurar.
- Paylaş (`scripts/campaign_share.gd`): sonuç ekranında tek satır düz metin (oyun adı, günlük tarih, kahraman, skor, rütbe, seri, madalya, çilek). Web'de `navigator.share`, yoksa pano; yerelde pano. Bağlantı ve kişisel veri yok, ağ isteği yok.
- Görünümler (`scripts/campaign_cosmetics.gd`): Klasik, Çilek mürekkebi (3 çilek), Çilek kıvılcımı (8 çilek), Yaprak mürekkebi (10 madalya), Buz yayı (20 madalya), Kraliyet (S rütbesi, profilde `rank_s`), Fener ışığı (%100). Yalnız çizim katmanı okur; yeni görsel dosyası yok. Seçim profilde `cosmetic`; bilinmeyen ya da kilitli değer Klasik'e döner. Seçici görev ekranındaki Görünüm düğmesindedir. Hareket azaltma kıvılcımı gizler.
- Sonuç ve görev ekranı düğmeleri telefonda en az 44 px. `tests/test_campaign_replay.gd` 863 kontrol; her görünümle aynı dövüşte skor, zincir ve rütbe aynıdır.
- Doğrulanmayan: gerçek tarayıcıda paylaşım sayfası ve pano.

## 0.72.0 · İlk indirme, telefon arayüzü ve yazı ailesi (5 Aralık 2026)

- 0.70.1–0.71.2 görsel turlarının kaydı [FORGE.md](../FORGE.md) ve [sanat defterindedir](ART_BIBLE.md).
- Ertelenen paket: `RunnerDeferredArt` listesindeki 54 sayfa yalnız Web dışa aktarımında `aion-legacy-<sha>.pck` içine yazılır (`addons/aion_runs_pack/deferred_art_export.gd`). Ana paket 127,8 → 79,7 MB, ilk indirme 166,8 → 118,6 MB. Sayfa paketi sonsuz koşu ilk açıldığında indirir, boyut, imza ve SHA-256 denetler, çevrimdışı için saklar. Masaüstü ve Android tek paket kalır. Sonsuz koşunun şu an menüde girişi yoktur; indirme sayfası yeniden deneme ve ana menü sunar. Bütçe `tests/test_web_packaging.py` ile sabit: ana paket ≤ 84 MB, ilk indirme ≤ 124 MB.
- Yazı: Jersey 10 (OFL) başlık, düğme, HUD ve sayılar; Lexend paragraflar; Noto/CJK yedekleri korunur. `font_mode` "pixel" (varsayılan) veya "readable"; eski kayıtlar `font_mode_revision=2` ile bir kez "pixel"e geçer. Pixelify Sans yalnız Fragaria yazısında kalır (küçük boyda B/5/2 karışıyordu).
- Telefon (dokunmatik yatay): HUD, ipucu, hedef satırı ve düğme yazıları en az 16 CSS px (`tests/test_campaign_phone_layout.gd`, 269 kontrol). Sahne 1,12 kat çizilir; kamera çapası 0,34 → 0,26 ekran genişliği, ileri görüş 925,3 birimde aynı, geri görüş 477 → 326. Dokunmatik düğmeler tek sırada ve zemin çizgisinin altında. Masaüstü kadrajı değişmedi.
- Yükleme: web açılış ekranı ve yerel yükleyici Ayarlar'da seçilen dili, yoksa tarayıcı dilini kullanır.
- Doğrulanmayan: gerçek telefon, Firefox ve Safari; Android'de düzeltilmiş 44 dp alt sınırı.

## 0.70.0 · Bomba nişanı, eğitim ve görsel uyum

- Basılı bomba nişanında ilk temas elmasla, patlama konumu nişangâh ve etki çemberiyle gösterilir. Etkilenecek hedeflerin köşeleri belirginleşir. Açı ve güç kahramana yakın göstergede durur. Oyuncu hareketi, açı, güç veya çarpışma geometrisi değişene kadar aynı fizik izi kullanılır. Hareketli hedefler kendi konumlarına göre değerlendirilir.
- Açılış atölyesinde **Eğitimi atla / Skip tutorial** doğrudan göreve gider. Kayıt varken yeni görev onayı korunur. Atölyeyi oynayanlar ilk bomba taliminde basılı tutarak nişan almayı dener.
- Kök Motoru 16 kayıtlı kareyle adım, saldırı hazırlığı, atış, açık çekirdek ve çöküş gösterir. Optikler, zemin desteği ve çekirdeğin isabet konumu sabit kayıtla çizilir. Son evrede çatlak ışığı ve buhar saldırıyı haber verir. Kovandan ayrılan rotor ve parçalar gerçek düşme ve zemin temasıyla birlikte çalışır. Arılar, bal ve toz bu anlara eşlik eder.
- Mini bosslar, ağır makineler, su/bahçe/kök düşmanları, çevre eşyaları, ikmaller, kapı yüzleri ve iskele ahşabı malzeme geçişi aldı. Önceki paftalar kayıtlı hareketlerin ve ölçeklerin kaynağıdır. Kahraman, NPC ve manzara kaynaklarının görsel tutarlılığı sahne turunda denetlenir. [Sanat ölçütleri](ART_BIBLE.md).

## 0.69.0 · Görsel bütünlük ve bomba nişanı

- Kök Motoru için 2× kaynaklı 12 gövde karesi ve aynı metal ailesinden optik yuvalar, çekirdek, kırık parçalar, ikmal kutusu ve arena fenerleri kullanılıyor. Çatışmanın çizim, isabet ve mermi çıkış noktaları tek kayıt kullanıyor. Ayak çizgisi canlı ve çöken karelerde sabit. Bakır röle parçası aynı malzeme diline alındı. Bekçilerin ayakta görünümü Aion referansının 1,42 katı. Teknisyen 1,36 katı.
- Kovanın ilk darbe karesi canlıyken görülen son kareyi koruyor. Kanat, motor arızası, rotor ayrılması, düşüş ve zemin enkazı canlı paftanın malzemelerinden üretiliyor. Gerçek zemin temasında mevcut tek çarpma olayı çalışıyor.
- Bomba kısa basıp bırakınca normal atılıyor. Dokunmatik ekranda Bomba'yı basılı tutup sürükle. Farede sağ tuşu basılı tutup fareyi yönelt. Klavyede G ile birlikte okları, oyun kolunda B ile birlikte sol çubuğu kullan. Yay boyunca ilk temas, sekmeler ve fünyenin patlama noktası görünüyor. Dokunmatik sürüklemeyi düğmeye geri getirerek, zıplayarak veya duraklatarak nişanı iptal edebilirsin.
- Bomba öngörüsü ve gerçek atış aynı 120 Hz fizik adımını kullanıyor. Oyuncu sonucu onaylayana kadar cephane ve ses olayı oluşmuyor. 128 px eşiği kaynak görselin en küçük kenarına uygulanıyor. Kök Motoru referansı ve montaj koordinatları [üretim kaydında](../assets/m1-root-engine-body-PROVENANCE.json).
- Oynanış doğrulaması için kaynak testleri, açık motor sahnesi kayıtları ve gerçek tarayıcı girdileri ayrı tutuluyor. Bu sürümde görsel öncelik Kök Motoru, kovan, bekçi ölçekleri ve görev parçaları.

## 0.68.1 · Kayıt, ilk talim ve mobil okunurluk

- Karakter seçimi aktif kaydın kahramanını ve bölgesini gösterir. Geçerli bir kayıt varken yeni görev veya yeniden başlatma, kayıt değiştirilmeden önce onay ister. Vazgeçince sahnedeki konum ve kayıt korunur. Yeni görev için açılan atölyeden kahraman seçimine de dönülebilir.
- İlk dersin zıplama etiketi platformun üzerindedir. Zıpla düğmesi aynı renkle işaretlenir. Dede sahnede kalır. Sonraki dersler ve isteğe bağlı talimler ilerledikçe açılır.
- Can, kalkan, silah ve bomba savaş şeridinde öne çıkar. Yedek, skor ve bekçi bilgisi daha sakin yazılır. Bölge veya hedef değişimi kısa bir şerit açar. Harita her zaman son konumu, hedefi ve kontrol noktasını gösterir. **Keşif** sayfası tamamlanma, madalya, çilek ve hikâye notlarını taşır.
- Duraklatma, harita ve ayarlar dokunma alanlarında 44 ekran pikselini hedefler. Büyük yazıyla kısa ekranda harita içeriği kaydırılabilir ve gezinme düğmeleri yerlerinde kalır.

## 0.68.0 · Günün Rotası, bölüm madalyaları, gizli çilekler (4 Aralık 2026)

- Hepsi isteğe bağlı hedeftir: puan, rütbe, stok, düşman ve rota değişmez (`tests/test_campaign_progress.gd`, 89 kontrol).
- Günün Rotası (`CampaignProgress.daily_*`): anahtar yerel tarih `YYYY-AA-GG`; tohum `1+abs(hash)%1999999999`; kahraman tohumdan seçilir ve `selected_hero` değişmez. Brifingde `CampaignDaily` düğmesi. Bitirilen günlük görevin en iyi skoru profilde `daily_best` altında son 30 gün tutulur.
- Bölüm madalyaları: `MEDAL_SECTIONS` (9 bölüm, çatallar hariç). Darbesiz (`losses` bölüm başından beri aynı), 4'lü zincir (`section_best_chain`), bekçiler (yalnız `KEEPER_SECTIONS`, gizli oda tutsakları sayılmaz). Toplam 26. Bölüm geçişinde ve arena zaferinde hesaplanır, notice + `medal` olayı (sır sesi).
- Gizli çilek: `BERRY_SECTIONS` (8 bölüm). Yolun %25'inden sonra, son 300 px'ten önce, zeminden 40–95 px yüksekteki en yüksek ≥60 px platformda (zıplama yaklaşık 113 px yükselir). Puan ve güç vermez; aynı görevde geri gelmez.
- Profil: `save_checkpoint` içinde `CampaignProgress.merge_profile` madalya, çilek, görülen bölüm ve günlük skorları önceki kayıtla birleştirir. Haritada (çok dar ekran dışında) "Tamamlanma %X · madalya a/26 · çilek b/8"; sonuç Ayrıntılar'ında bu görevin madalya/çilek sayısı.
- Kapsam dışı: Sönen Fener modu (zorlaştırır), co-op ve hayalet tekrar (büyük mimari iş, ayrı onay gerekir).

## 0.67.0 · Zincir hissi ve S/A/B/C rütbesi (4 Aralık 2026)

- Kullanıcı kararı: önce anlık his, hedef cihaz telefon, oyun zorlaşmayacak. İsabet duraklaması/ekran sarsıntısı ve kahraman ustalığı görevleri kapsam dışı bırakıldı. Var olan 35 ms isabet duraklaması olduğu gibi kalır.
- Zincir: puan kuralı değişmedi (4 s pencere, adım başına +25, en fazla +100, bıçak/basma +25; üç hızlı öldürme 375 puan).
  - Zincir 2 ve üstündeyken kahramanın başının üstünde "Zincir N" rozeti ve kalan pencereyi gösteren çubuk görünür. Rozet HUD'un altına itilir. Hareket azaltma açıkken büyüme olmaz.
  - Her adım bir `chain:N` olayı gönderir. Ses, adım başına bir tam ton yükselen iki notalı bir zildir; 7. adımdan sonra en tiz notada kalır.
  - Puan baloncukları zincirle 14'ten 22 punto ölçeğe ve kremden altına geçer.
  - `chain_pulse` yalnız sunumdur ve kayda yazılmaz.
- Rütbe (`CampaignRank`) 100 puandır:
  - Tek canda kurtarma: 35 puan, 6 kurtarmada tam.
  - Darbe: 25 puan. 0 darbe 25, 1–2 darbe 15, 3–4 darbe 5.
  - Sır: 15 puan, 2 gizli odada tam.
  - En iyi zincir: 15 puan, 6'da tam.
  - Devamsız bitiriş: 10 puan.
  - Eşikler: S 85, A 65, B 40. Görevi bitiren en az C alır.
  - Sonuç ekranı rütbeyi ve bir sonraki rütbe için en büyük eksik kalemi yazar. Ayrıntılar kalem kalem dökümü gösterir. Skor değişmez.
- Test: `test_campaign_rank` (37 kontrol).

## 0.66.1 · Bölüm içi sayfa çözmeleri kaldırıldı (3 Aralık 2026)

- Ölçüm: 11 bölümlük ilk ziyaret turunda (sabit adım, ateş ve bıçak, gerçek çizim) oyun içinde 18 sayfa çözülüyordu. Bunların sekizi tam sayfaydı ve 35–60 ms sürüyordu. Kaynaklar: `campaign-environment`, `polish-pickups`, `forge-items` (iki kez), `mission1-hive`, `m1-redraw-aion-actions`, `polish-enemies`. Şimdi 0 çözülüyor (tur testi 8/8 geçti).
- Üç neden vardı:
  - `assets/SECTION-SHEETS.json` 0.59–0.66 sanatından önceki hâlinde kalmıştı.
  - Oturum kayıtları (başlık demosunun çizdikleri dâhil) ısındırma listesinin sonuna eklendiği için bütçe dolunca üretilmiş liste dışarıda kalıyordu.
  - Isındırma, ekranda olan kahraman sayfalarını da bellekten atabiliyordu.
- Kurallar:
  - Üretilmiş liste her zaman en son ısınır.
  - Ekranda olan kahraman sayfaları bütçeden önce ayrılır.
  - Başlık demosu bölüm kaydı yazmaz.
  - `CampaignPrewarm` ayrıca kahramanın 5 temel klibini (30 kare), geri yürüme, bomba, yaralanma ve ölüm karelerini ve 20 eşya ikonunun tamamını keser. Kesilen kareler süreç boyunca saklandığı için bu iş oturumda bir kez yapılır.
- Üretici (`tests/gen_section_sheets.gd`):
  - Her bölümü ayrı bir alt süreçte tarar. Kare bankaları kestikleri kareleri süreç boyunca tuttuğu için, tek süreçte sonraki bölümler önceki bölümün kestiği sayfaları istemiyordu.
  - 40 px adımla ve savaşarak tarar.
  - Yeni sanat eklendiğinde yeniden çalıştırılmalıdır.
- Bedel: 11 bölüm yüklemesinin toplamı yaklaşık 1,14 s'den 1,41 s'ye çıktı (en kötü tek yükleme 291 → ~500 ms, yerel Xvfb). Bu süre karartmanın tam siyah orta noktasında geçer. Sonraki kare `dt` 0,05 ile sınırlı olduğu için animasyon atlamaz. Tepe bellek 72 MB bütçede kalır. 96 MB bütçe ek kazanç getirmedi.
- Koruma:
  - `tests/render_section_tour.gd` (CI adımı) tam sayfa çözen bölümde düşer.
  - `test_perf_paths`'e 4 yeni denetim eklendi: oturum kayıtları listeyi itmez, kahraman sayfası korunur, demo kayıt yazmaz, prewarm sonrası ilk kullanımlar çözme gerektirmez.
- Ölü kod: hiçbir yerden çağrılmayan 11 fonksiyon (`held_gun`, `draw_special_weapon`, `legacy_muzzle_offset`, `character_portrait`, `runner_region`, `max_jumps`, `mouth_aim`, `refresh_preview_state`, `endless_limited_label`, `endless_availability`, `preview_spec`) ve kullanılmayan `RUNNER_DATA`, `HERO_ART`, `ABILITY_ART` sabitleri silindi.
- Değişmeyenler: oynanış, sonuç ve kayıt biçimi aynı. Kaynak PNG'ler bayt bayt aynı.

## 0.66.0 · Kavşak, savaş ritmi ve canlı fener hattı

- Kırık İskele’nin son çatışması kara nişancısı, taş siperler ve iki basamaklı üst iniş ile kavşağa bağlanır. Kavşakta büyük panonun yerini asansörde roketatar, orta yol girişinde devriye ikmali ve aşağı inişte pompa işareti alır. Harita bunların tam açıklamasını korur. İlk görüş hattında sadece konum başlığı kalır. Eski kayıtlar yeni geçiş tabliyelerini aynı konumda alır.
- Su Kanalı’nda akıntı ve üst iskele iki farklı yaklaşım sunar. Su çanağı ve Kök Geçidi’nde zemine bağlı mermi siperleri var. Bahçe’de rüzgâr ikmali, Bakır Röle’de üst tabliye ve alçak ızgara kendi girişinden okunur. Üç bölgenin seçili dövüşlerinde üst üste binen uçan ve genel atıcı rolleri azaltıldı. Fener Kıyısı’nın zorunlu köprüsü ve açık geçişleri korunuyor.
- Kovan ikazı, petek bırakışı ve zemin sıçraması üç ayrı ses kullanır. Ömer, taşa geçmeden önce hem x hem yükseklik olarak yerini alır ve taşı pençesinin açıldığı karede bırakır. Melun’un temas sesi yalnız isabetli ısırışta çalar. Root Engine donanımı yerel üretimle 15 özgün 128×128 kaynak hücreye işlendi. Top enkazı, pompa ve ikmal kasası kendi kayıtlı oturma noktalarında yeni malzeme ayrıntıları kullanır.
- Kök Motoru 270 canla kalır. İkinci dalga bittikten sonra yeni bir çekirdek penceresi var. Daha gerideki düşük stok ikmali, son evre hücumunun erişim alanından ayrılır. Boyutlar, gerçek çarpışmalar, sonuç ve kurtarma puanı mevcut sahiplerinde kalır.
- Dede’nin çıkış feneri kıyıdaki kabloyu işaret eder. İlk fenerin etkileşimi kabloyu birleştirir ve feneri yakar. Bakır Röle’deki kesici sahte emrin izini Harita notlarına kaydeder. Önceden toplanmış ekipman ve kullanılabilir eski kontrol noktaları korunur.
- Gerçek Chromium tuş/fare koşusu yerel `cb67c520ae46d8eb` adayında iki fiziksel üst geçidi, Bahçe Terasları’nı ve Bakır Röle’yi geçti. Röle kesicisi ipucunu kaydetti. Kök Motoru üç evrede sıfır cana ulaştı ve sonuç kaydı sekiz Devam ile doğrulandı. Bu paket son fener giriş çakışması düzeltmesinden öncedir. Ayrı Godot arena kurulumunda sıfır tabanca mermisi ve sıfır bombayla üçüncü evreden başlanarak normal girdilerle ikmal ve zafer doğrulandı. Son fener düzeltmesi, Doğukan’ın hareket hâlinde aynı tuşla yuvarlanmasını korur.
- Son yerel Web paketi `afd29d1eeaa0dab6` Türkçe ve İngilizce açılış, atölye, dokunmatik zıplama, döndürme, sanal Xbox ve kontrol noktasından sürdürme denemelerinden geçti. Ayrı normal oynanışta ilk fener dokunarak onarıldı. Alt rotada teknisyen kurtarıldı, röle parçasıyla pompa açıldı, üç boss evresi dört Devam ile geçildi ve sonuç kaydedildi.
- Beşer taze Chromium/SwiftShader ölçümünde karakter seçimine ulaşma ortancası 7,86 → 7,44 saniye, p95 8,61 → 9,14 saniye. Linux OpenGL/llvmpipe üzerinde beşer kontrollü paket görüntülemesinde arena hazırlığı ortancası 178,2 → 167,5 ms, ilk düşman ölüm karesi 15,2 → 14,4 ms, yoğun boss kare ortancası 16,76 → 16,73 ms. Boss p95 örneklerinin ortancası 22,14 → 24,93 ms. Ölçümler yazılımsal render ortamına ait. Paket 111.698.144 → 111.724.876 bayta çıktı.

## 0.65.0 · Kaynak ve sprite dokularında 128 px alt sınırı

- PNG denetimi iki kenarı da en az 128 px olan RGBA8 veya RGBA16 kaynakları kabul eder. Önceki küçük PNG’ler özgün çizim ızgarasını kayıpsız koruyan tam sayı ölçekleriyle saklanır. Çizim, atlas kayıtlarını [özgün ızgaradan](../assets/SOURCE-PIXEL-GRIDS.json) okur.
- Kahraman, düşman, bekçi, araç, silah, nesne, efekt ve çevrenin kesilmiş raster kareleri çizim sırasında her kenarda en az 128 px olacak şekilde hazırlanır. Görünen ölçek, pivotlar ve kaynak kırpma koordinatları özgün ızgarayla çalışır. Çizgi, yazı ve vektör simgeler hedef çözünürlükte çizilir.
- Düşük çözünürlüklü çizimleri tam sayılı en yakın komşu ölçeklemesi korur. Bu sürüm yeni el çizimi ayrıntısı ekleyen bir sanat revizyonu içermez.

## 0.64.0 · Karakter seçimi ve Dede’nin talimi

- Tüm açılışlar ve Mission 1’den ana ekrana dönüş doğrudan altı kahramanın seçimine gider. Seçim ekranındaki **Başla** her yeni görevi atölyeden başlatır. Geçerli bir kontrol noktası varsa aynı ekranda **Sürdür** bulunur. Talime giriş mevcut görevi kaydetmez veya değiştirmez.
- Dede’nin dört yeni karesi paftadaki yeşil cüppe, yaprak rozetleri, altın sonsuzluk tokası ve DNA kuyruğunu kullanır. Girişte kahramanın önünde, derslerde yönerge portresinde ve talim tamamlandıktan sonra çıkışta görünür. Ayak hizası ve azaltılmış hareket davranışı kaynak testinde denetlenir.
- Talim sayacı gerçek alıştırmaya bağlı. Yeni son alıştırma, hedefe hareket ederken ateş etmeyi gerektirir. Çıkış feneri temel talim tamamlanınca göreve geçirir. **Göreve geç** her an kullanılabilir.

## 0.63.0 · Ölümsüz Dede’nin Atölyesi

- İlk açılış kahraman seçimidir. Seçilen kahraman, Ölümsüz Dede’nin çizim kâğıdı atölyesinde gerçek oyun girdileriyle hareket, nişan, yumruk, bomba, kurtarma ve kendine özel beceriyi dener. Sağdaki ileri talim Skimmer, yeni silah ve biten cephaneyi gösterir.
- **Göreve geç** veya çıkış feneri, talimin puanını ve stoklarını taşımadan Mission 1'i başlatır. İlk görev kaydı oluşmadan talim tercihi yazılmaz. Eski geçerli kayıt **Sürdür** üzerinden kendi karşılaşmasını açar. Duraklatmadan açılan talim ayrı dünya kullanır ve aynı duraklatılmış göreve döner.
- Bıçak çizimi ve kesme teması aynı el ve bıçak ölçüsünü kullanır. Talim ve sahada yüze çevrilmemiş ip çözülmez. Mermiyle kurtarma ve temasla hediye alma aynı akışta sürer. [Özgün atölye müziği ve üretimi](../assets/audio/MISSION1-MUSIC.md)

## 0.62.0 · Eğilme, top ve görsel bütünlük

- Aion’un 48 çömelme, geri adım, alçak bomba ve dar geçit karesi onaylı baş oranını kullanır. Ellerin silahla, ayakların basılan yüzeyle teması test edilir. Yeni alçak pafta ilk kullanımdan önce hazırlanır. İki eski pafta üretim girdisi olarak depoda durur.
- Sabit topun hazırlık, geri tepme, ilk isabet, patlama ve enkaz görüntüsü vardır. Mermi görünen namludan çıkar. Taş kaide hasar almaz. Siper doğrudan mermiyi ve öteki taraftaki patlamayı keser. Tabanca, araç, roket ve bombanın imhası aynı kayıtlı enkaz durumunu üretir. Dört ses [bu kaynakla](../packaging/prepare_m1_turret_audio.py) üretilir.
- Kıyı, İskele, Kavşak, bakım yolu, Bahçe, Su Kanalı, Kök Geçidi, Röle ve arenada oynanabilir kenarlar ile destekler görünür. Kavşak duvarı özgün atlasla çizilir, arazi parçaları birleştirilerek çizilir ve derinlik renkleri panorama dokusuna hazırlanır. Böylece her karede ayrı bir ekran örtüsü çizme maliyeti kalkar.
- Araçtaki görünür sürücü gövdeyle hizalıdır. Skimmer hasar sonrasında zemine oturan enkaz bırakır. Arazi ikmalleri, ışın ve dalga görselleri oyun ölçeğinde okunur. Mobilde yazılar fiziksel çizim ölçeğine göre örneklenir. Sonuç ekranı saha puanı, bitirme ve kurtarma bonusunu ayrı gösterir.
- Normal klavye ve fare girdileriyle Fener Kıyısı’ndaki ilk topun zırhı vuruldu. Aion top mermisinin altından eğilerek kaçtı, ikinci isabetten sonra enkazı gördü ve topun devre dışı durumu kayda geçti.

## 0.61.0 · Dikey oynanış ve 32-bit renk denetimi

- Fener Kıyısı, Kırık İskele ve Bakır Röle levhaları üst ikmali ve alt siper yolunu gelişte tarif eder. İskele’nin son tabliyesi gerçek mermi siperi olarak çalışır. Karganın yön okuyla çatıya kesilen işareti aynı temas hesabına bağlıdır.
- Fener Kavşağı’nın asansörü, çatıları ve bakım tabliyeleri aynı bakır, ahşap ve patina paletini paylaşır. Tabliye dudakları ve destekler gerçek basma ve siper hatlarıyla hizalanır. Arka plan tonları oynanabilir katmanları öne çıkarır.
- Su Kanalı’nın hızlı çanağı ve sakin üst yolu, Bahçe Terasları’nın esintiyle ulaşılan üst yolu ve siperli alt hattı, Kök Geçidi’nin açılabilir bakım kapağı ve üst kemeri farklı ikmaller sunar. Aynı röleye bağlanırlar. Alınan ikmaller ve daha önce okunan bakım kopyası kayıt geçişinde korunur.
- Kök Motoru’nda kapalı ve açık çekirdek, kök sınırı, ardışık dalgalar ve hücum ayrı şekillerle görünür. Cephanesi azalan oyuncu ikmal hattını görebilir. Gövde gerçek zeminde çöker. Sonuç ekranı skoru, rütbeyi ve Devam edecek satırını gösterir. Rota ayrıntıları Ayrıntılar ekranındadır.
- Atış, roket izi, patlayan petek, toplanabilir ikmal ve enkaz görselleri oyun ölçeğinde düzenlendi. Baykuş taşı pençenin açıldığı karede bırakır ve taş ilk fiziksel tabliyeye çarpar. Altı kahramanın havada ateş, araç ve bekçi yürüyüş kareleri ölçek, hizalama ve yön açısından denetlendi.
- Dört opak PNG, görünür RGB değerleri korunarak RGBA8’e taşındı. [Kaynak envanteri](../packaging/inspect_visual_assets.py) paketleme sırasında 168 PNG’nin kanal derinliğini, [motor testi](../tests/test_source_pixels.gd) içe alınan pikseli, SVG rasterizasyonunu ve üretilen zemin dokusunu doğrular. Onaylı kahraman çizimleri ve portreler korunur.
- Klavye ve fare girdileriyle ayrı dört tam koşu Su Kanalı, Orta Yol, Bahçe Terasları ve Kök Geçidi üzerinden sonuca ulaştı. Altı kahramanla yapılan arena denemeleri ayrıca boş cephane ile başlayıp pistol ikmalini ve üç evreyi doğruladı. Görsel inceleme için hazırlanan sahne durumları ayrı çizim testlerinde kullanıldı.

## 0.60.0 · Fener Kavşağı’nda üç farklı oynanış

- Kırık İskele’nin son karşılaşmasında taş siperler merminin gerçek yolunu keser. Kavşakta yük asansörü normal bir zıplamayla binilebilen tek yönlü bir tabliyedir. Kayıt, hareketin evresini ve oyuncunun ayak konumunu korur. Üstteki çatı karga dalışını keser. Roketatar tek seferlik bir üst yol ödülüdür.
- Bakım yolunda kabuklu böcek, mandal kurulunca açık kafese çekilebilir. Kafese giren böcek içeride kalır. Devriyeyi atlayarak çıkışa ulaşmak mümkündür. Devriyeyi dağıtmanın karşılığı 450 puan ve tabanca stoğunda yer varsa ikmaldir.
- Alt kanalda akıntı, zemine basan oyuncuyu çömelme açıklığına taşır. Teknisyenin parçasıyla pompayı çalıştırmak daha derindeki bekçiyi ve bakım basamaklarını açar. Oyuncu aşağıdan Su Kanalı’na devam edebilir veya basamaklarla Bakım Yolu’na çıkabilir. Harita, pompa çalıştığında açık basamakları gösterir.

## 0.59.0 · Açık rotalar, iniş kamerası ve dev Kök Motoru

- Eski savaş kapıları yüklenen kayıtlar dahil temizlenir. Muhafızlar yerinde kalır ve oyuncu açık çıkışa ulaşabilir. Pompa, kök kapağı, isteğe bağlı ikmal ızgarası ve gizli oda mekanizmaları kayıtlı durumlarını korur. Kıyının kırılmaz uçurum köprüsü fiziksel geçişini korur.
- Kıyı, İskele, Canopy, Orta Bakım Yolu, Su Kanalı, Bahçe Terasları, Kök Geçidi ve Röle yeni eğim ve tabliyeler kullanır. Kamera iniş yerini yaya veya araç hareketinden öngörür. Revizyon 4 kayıtta zemine dayanan aktörleri yeni desteğe oturtur ve alınmış ödülleri korur.
- Karganın hazırlığı 0,90 saniye, dalışı ve dönüşü toplam 0,95 saniye sürer. Tek görünür dalış hazırlanır, diğer uyarı inişten sonra en az 0,45 saniye bekler. Doğuş seçimi aktif hattı ve gerçek çatı kesişimini dikkate alır.
- Kovanın [12 karelik ölüm paftası](../assets/m1-hive-defeat-PROVENANCE.json) rotor sendelemesinden zemine oturan enkaza kadar ilerler. Temas sesi bir kez çalar. Çukurda kovan düşer. Havadaki mevcut petekler kendi uyarı ve çarpışma kurallarını korur. Diğer ölüm efektleri metal, toz veya tüy kullanır.
- Kök Motoru 1,5 kat gövdede yeni omuzlar, kök ayakları ve zırh parçaları kullanır. Evreler sırayla zırh yuvalarını, ayrı uyarılı kök şeritlerini ve ağır hücum ile çift dalgayı kullanır. Çekirdek ve namlu temasları çizime bağlıdır. 270 can ve arena ikmali korunur. Üç saniyelik çöküş ve fenerler sonrasında aynı görev raporu ile «Devam edecek…» açılır.

## 0.58.10 · Okunabilir dalış ve siper çatışması

- Karga hazırlıkta dalış noktasını kilitler. Piksel izleri gidiş hattını, iki köşe ucu vuruş alanını gösterir. Gerçek ahşap çatı hattı kesiyorsa iz çatıda sonlanır. Kuş aynı temas noktasından sekerek yükselir. Hasar iniş boyunca süpürülür ve yükseliş sırasında oyuncu karşılık verebilir. Eski bir kayıt hazırlığın ortasında açılırsa hedef ilk karede sabitlenir.
- Bakır Röle’de Keşifçi tabliyenin iki ucuna ayağı destekli biçimde yürür. Namlu taşı geçince uyarı başlar ve mermiyle aynı hizada görünür. Önceden soldaki ilk kaya teması namludan 1,44 piksel uzaktaydı. Siperin arkasına geçen oyuncu hâlâ korunur. Atışlar ve açık verme süreleri mevcut döngüyü kullanır.
- Fareyle tek girdide yön değiştirip tıklama, ateş, yumruk ve ip kesme seçimini güncel nişana göre yapar. Bölge levhası kontrol noktası bildirimini devralır ve tam okuma süresi boyunca görünür. Zekâ yükseltmesinin kanal hedefi, pompa parçası bulunana kadar teknisyeni işaret eder.

## 0.58.8 · Bölgesel karşılaşmalar ve Kök Motoru

- Bakır Röle’de iki yükseklikteki taş siperler süpürülmüş mermi yolunu keser. Fener Keşifçisi ikinci atıştan sonra en az 0,75 saniye açık kalır ve drone aynı saldırı sırasını paylaşır. Alt çanaktaki isteğe bağlı ızgara silah veya iki yumrukla açılır. İkmal hakkı kayıt, ölüm ve tekrar girişte korunur.
- Fener Kıyısı’nda ilk karganın saldırı hazırlığı fiziksel sinyal kutusunu çalıştırır ve siperin kestiği dalış temas noktasında görünür. Su Kanalı’nın alt akıntısı zemindeki yayayı taşır, üst tabliye sakindir. Bahçedeki rüzgâr uyarı, kaldırma ve durulma evrelerine sahiptir. Kök Geçidi’nin bakım emri kopyası alt çanaktan keşfedilir ve Harita notlarına eklenir.
- Dikey Web koşusunda Kırık İskele’de 7068 konumundaki eski dekor kapısı geçişi geri itiyordu. Kırık İskele ve isteğe bağlı orta bakım yolunda bu tür kapılar yeni oyun ve eski kayıttan Sürdür sırasında temizlenir.
- Otomatik giriş demosu teras kapısını ve uyuyan Kök Motoru’nu çizerken oyun içi arayüz alanlarına erişiyordu. Demo kendi afiş yüksekliğini ve metin boyutunu sağlıyor. Bekleme animasyonu boss ara sahnesini paylaşan çizicide güvenli biçimde açılıyor.
- Su Muhafızı yön değiştirip alçak dalga gönderir. Teras Muhafızı tabliyeden yalnız üst koridoru tarar. Kök Muhafızı zeminde işaretlediği noktaya vurur. Son çarpışmalardaki iki tekrar eden düşman çıkarıldı. Her muhafızın karşılık verme penceresi var ve altı kahraman mermi veya yumrukla karşılık verebilir.
- Kök Motoru 270 can ve üç evreyi korur. Açık çekirdek çizimle aynı noktadan vurulur. Kök patlaması işaretli zemini hedefler. Son evrenin ikinci dalgası ayrı renk ve ses kullanır. Zaferde fenerler üç adımda yanar ve görev sonuçları mevcut hikâye geçişinden açılır. Mermisi tamamen boş olan oyuncu bir yedek canla döndüğünde tabancasında altı mermi olur.
- Yeni sahne nesneleri özgün 32 kareli [piksel paftası](../assets/m1-forge-props-PROVENANCE.json) kullanır. Kök Motoru’nun beş yeni sesi [kaynak üreticisinden](../packaging/prepare_m1_finale_forge_audio.py) yeniden üretilebilir. Pafta ilk çizimde yüklenir. Motor denetimi açılışta en fazla 19 doku sınırını doğrular.
- İlk bekçi yürüyüşü ve ölüm anında yalnız ilgili altı karelik şerit açılır. 102 oyun karesi eski görünümle RGBA ve konum açısından eşleşir. Beş taze Linux Godot OpenGL ölçümünde ayrı çizim denemesinin ortancası ilk bekçi yürüyüşünde 252,7 → 35,8 ms, ilk düşman ölümünde 174,9 → 10,1 ms oldu. Bu değerler yazılımsal çizicideki ölçümlerdir. Boss dokusu önceden hazırlandığı için bu iki bankanın dışındaki atlas akışı aynı kaldı.

## 0.58.6 · Eğim, tabliye ve karşılık verme

- Kırılabilir nesne ödülü zemine bağlı. Sarmaşık saldırısı ve uyarısı aynı yerel alana bağlı. Sülük hücumunun son konumu ayak desteğini belirliyor. Kök Geçidi’ndeki çıkış uyarısı düşmanın gerçek zemininde. Havada tabliyeye yaklaşan ayak, fiziksel iniş gerçekleşene kadar yerde sayılmıyor.
- Bakır Röle’nin üst fener geçidi cephane verir. Alt çanak yamaçla siper sağlar. Yeni Fener Keşifçisi son tabliyeyi tutar ve drone ile açılış saldırılarını sırayla yapar. Altı kahraman iki geçidi de iki yönde normal girdilerle motor denemesinde geçti.
- Su Kanalı’nda akıntı yalnızca alt zemine basan yayayı taşır. Derin çanağın tabliye ayakları gerçek zemine uzanır. Bahçe Terasları’nda rüzgâr üst tabliyeleri erişilebilir kılar. Kök Geçidi’nde üst kemer ve karanlık çanak farklı görüş ve ikmal sunar. Eski kayıtlar yeni tabliyeleri edinir ve mevcut ödül haklarını korur.
- Hedefli yerel denetimde 12 Godot test paketi ve 10.465 kontrol geçti. Yoğun Bahçe Terasları sahnesindeki beş Linux başsız ölçümünde kapı ve düşman sorgularının p95 değeri 43–57 µs, dünya adımının p95 değeri 524–703 µs aralığındaydı. Bu ölçüm GPU veya tarayıcı kare süresini kapsamaz.

## 0.58.5 · İngilizce tabela metni

393 × 740 Chromium oynanışında iki İngilizce satırın çerçeveyi aştığı görüldü. Cümleler aynı ödülü daha kısa anlatsın diye düzenlendi. [Rota ve düşük cephane koşusu](https://github.com/kaansavukduran/aion_endless_run/pull/37)

## 0.58.4 · Kıyı kavşağı ödülleri

- İlk kavşağın girişinde yön okları ve üç ödül Türkçe ve İngilizce görünür. Duraklatma menüsünün Harita ekranında aynı bilgiler yer alır.
- Üst iskeleye tabanca mermisi ve bomba koyuldu. Orta yolun son devriyesini dağıtan oyuncu 450 ek puan alır ve devriyeyi atlayarak da Bakır Röle’ye gidebilir. Eski kayıtlar açıldığında önceki savaş kapısı temizlenir.
- Teknisyenin parçasıyla pompa çalıştırıldığında bakım odasında tabanca mermisi ve bir puan rafı açılır. Alt çıkış odanın arkasına taşınır. Alınan ikmal ve ödüller kayıttan geri yüklenince yeniden verilmez.
- Yerel Godot 4.6.3 üzerinde rota, saha arayüzü, arena, gizli yollar, ritim, görev mantığı ve görev menüsü paketlerinde 2.663 kontrol geçti. Bu paketler geometri ve kayıt senaryoları için doğrudan kurulan oyun durumları da içerir.

## 0.58.3 · Doğuş, ikmal ve Kırık İskele

- Kırık İskele’nin iki bekçi kilidi kaldırıldı. Eski kaydı yükleyen oyuncu aynı karşılaşma konumundan kovalamacaya devam edebilir. Yükleme sırasında iki kilit temizlenir.
- Koruma bittiğinde kahraman ilk yatay girdi gelene kadar durur. İlk adımın ardından ayarlardaki yürüme yardımı güvenli zeminde yeniden çalışabilir. Başlangıç tabancası stoğu korunur ve temas edilen son özel silah hemen kuşanılır.
- Light ve Doğukan adları önceki kahraman kayıtlarıyla eşleşir. Light, Ayça ve Eren’le aynı kısa, kısmi ve tam şarjlı zıplama eğrisini kullanır. Geniş portreli ekranda bir kahraman seçildikten sonra onun giriş satırı ilk oynanabilir karelerde görünür.
- Su Kanalı, Bahçe Terasları ve Kök Geçidi için üç özgün Vorbis döngüsü var. Kök Geçidi bestesi orta yola ve Bakır Röle’ye de eşlik eder. Müzik yeniden doğuşta devam eder, sekme gizlendiğinde ve duraklatmada durur. [Ses kaynakları](../assets/audio/MISSION1-MUSIC.md)
- Su Kanalı’nda sabit yedi nesne üzerinden yedi tekrar ve her tekrarda 48.000 süpürülmüş atış sorgusu ile nesne isabet kontrolü ölçüldü. Godot 4.6.3 Linux headless ortancası 5,88 → 2,06 µs, üst örnek 6,04 → 2,59 µs idi. Ölçüm isabet işlevine aittir.
- Yeni müzikler bağlandıktan sonra eski ortam WAV dosyaları dışa aktarım filtresine alındı. İki yerel Web çıktısında PCK boyutu 110.689.056 → 109.614.220 bayt olarak ölçüldü.

0.58.2 seçim düzeni, 393 × 670 Türkçe Chromium önizlemesinde 0.57.8 ile piksel karşılaştırmasından geçti. GitHub Pages’te bir 0.58.1 oturumu gerçek güncelleme düğmesiyle 0.58.2’ye geçti ve seçili Ayça’yı korudu. [0.58.2 yayın kaydı](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45768745836)

## 0.58.1 · Yön tuşları ve yürüme yardımı

0.58.0 ana dal kaydı `dfadab0` üzerinde A/D/W/S ve ok tuşlarının basılı durumu fiziksel tuş başına tutuluyor. Aynı yönü veren tuşlardan biri bırakıldığında diğeri çalışmaya devam ediyor. Karşıt yönler birbirini iptal ederken yürüme yardımı bekliyor. Sekme değişiminde ve duraklatmada basılı yönler temizleniyor.

Önceki kodla dört regresyon yeniden üretildi. Düzeltmeyle yedi Godot kaynak paketi, toplam 9.450 kontrol geçti. 0.58.0 Web çıktısında Ayça ile ilk kıyıda A tuşu bırakıldığında sol okun iptal edildiği gerçek Chromium girdisiyle tekrarlandı.

## 0.58.0 · Sönen Fenerler genişlemesi

Temel `main` kaydı `0e98f3ca7612c2beacb355a76578d3475c0a7794`. Çalışma dalı `forge/mission1-field-expansion`. Başlangıçta GitHub Pages 0.57.8 `b5b1c5e4098fe2e9` sunuyordu. Godot 4.6.3 ile geliştirildi.

- Birinci kavşakta üst iskele, bakım yolu ve su kanalı gerçek yüksekliklerde ayrılıyor. Kamera ayağı takip ediyor. Geçit pompası su düzeyini düşürüyor ve kısa bir kuru bakım yolu açıyor. Ahşap sundurmalar karganın dalış hattını kesiyor. Açık kafesin tek kullanımlık mandalı var. Fener Kıyısı’nın zorunlu köprüsü kırılmaz.
- Kör nokta hesabı karganın dalış ve çıkış koridorunu dikkate alıyor. Doğuşta üç saniyelik koruma ve ardından dört hasarsız saniyede biriken kalkan var. Yürüme yardımı ayarlardan açılıyor. Uçurum, tuzak, kapı, kavşak ve arena önünde duruyor. Hareket tuşu öncelikli. Sekmeye dönünce Devam et aynı tercihi kullanıyor. Ayça ve Eren kısa basışta normal zıplıyor, bir saniyelik tutuşla şarj pozuna geçiyor.
- Tabanca cephanesi sınırlı. Özel silah tükendiğinde yedek tabancaya geçilebiliyor. Stok tamamen tükendiğinde yumruk, kırılabilir ikmal sandığı ve geçitlere de vuruyor. Röle Roketatarı ve alan patlaması oyun içi özgün piksel çizimleri kullanıyor. Ateş ve isabet için üretilen WAV’ların kaynağı `packaging/prepare_finale_audio.py`. Eski örümcek eşyaları roketatara uyarlanıyor ve aynı yerde dekoratif yürüyüş kalıyor.
- Duraklatma haritası bulunduğun bölgeyi ve keşfedilen bağlantıları gösteriyor. Ekipman kısıtlı cephaneyi, bombayı, aracı ve yardımcıyı açıklıyor. İlk kurtarmadan sonra Zekâ, Büyü ya da Direnç seçilebiliyor. Fener telinden Bakır Röle’ye uzanan ipuçları oyuncu hareketini kesmeden çıkıyor. Zafer, donmuş gözlemevi ipucu ve “Devam edecek…” ile bitiyor.
- Kök Motoru 270 can, üç evre ve kısa çekirdek açılışlarıyla çalışıyor. Arena ikmali tabanca stokunun tükendiği koşuları açık tutuyor. Altı kahraman arena girişinden gerçek klavye ve fareyle üç evreyi tamamladı. Bu arena denemesi başlangıçtan bütün görevi oynama kanıtından ayrı tutuldu.

Duraklatma ve HUD denetimi 492 kontrol, fiziksel rota denetimi 310 kontrol ve rota çizicisi 16 kontrol geçti. Aynı girdilerle yapılan yedi HUD mikro ölçümünde sabit durum yenileme ortancası 52,12 → 5,95 µs, aralıklı skor güncellemesi 76,86 → 17,71 µs idi. Bu ölçüm HUD işlemi için geçerli. Aynı karedeki birden fazla kayıt olayı artık tek kontrol noktası yazımı yapıyor. Firefox’ta dikey ve yatay dokunmatik girişler, Chromium’da klavye, dokunmatik, sanal Xbox ve çevrimdışı Sürdür doğrulandı. Görünürlük olayları tarayıcıda simüle edilerek Devam et ve kayıtlı yürüme tercihinin birleşimi sınandı. Gerçek tarayıcı girdileriyle Su Kanalı ve Bakım Yolu ayrı koşularda açıldı. Bakım Yolu koşusu normal girişten Kök Motoru’nun sıfır canına ve “Devam edecek…” kartına ulaştı. Koşu betiği son kartta eski düğme etiketini beklediği için rapor adımı ayrıca yerel arena ve arayüz testlerinde doğrulandı. Fiziksel telefon, fiziksel gamepad ve kullanıcı kabulü bekliyor. [Birleştirme isteği](https://github.com/kaansavukduran/aion_endless_run/pull/33)

### Park pozları, geçitler ve depar alevi · Yerel aday

Çalışma dalı `perf/mission1-visual-motion`. Yerel kalkan ve final değişiklikleri ile güncel `main` `e5dae9669ee22d64e7dfd4fdfdf8247b543045fd` birleştirildi. Birleşim tabanı `5b60d53`. Godot 4.6.3. İnceleme Kod Optimizasyonu ve Yazılım Denetle becerileriyle yapıldı.

| Bulgu | Düzeltme ve doğrulama |
| --- | --- |
| M1-V01 · Orta · Park etmiş gövde dünya saatiyle kare değiştiriyordu | Dört araç parktayken sabit kaynak kareyi kullanıyor. Binme sabit gövdeden başlıyor. Havada terk edilen gövde mevcut fizik kurallarıyla zemine oturuyor. Oturduğunda park hareketi sonlanıyor. Aynı kamerada iki zamana ait Skimmer gövdesi örneğinde değişen piksel sayısı 18.415’ten sıfıra indi. |
| M1-V02 · Düşük · Düz kapı ve tuzak çizimleri arka planla karışıyordu | Üç malzemedeki geçit kapılarında altı kare, kök kapağında kapalı döşeme ve kırık kenar, kristal ile rüzgârda ayrı uyarı ve etkin kareler var. Kapı sayacı koyu zemine alındı. Azaltılmış hareket durumunda iki kapı ailesi açık poza doğrudan geçiyor. |
| M1-V03 · Düşük · Depar alevi altı bağımsız küçük parçayla çiziliyordu | Ayça ve Eren’in ön ve arka alevi sabit ayak noktasına bağlı sekiz kare kullanıyor. Depar başladığında 420 ms’lik özgün ses bir kez çalıyor. Doku çizimi kare başına 6’dan 2’ye indi. Yedi başsız CPU mikro ölçümünde efekt hazırlama medyanı 11,8 → 3,9 µs/kare. Bu ölçüm GPU veya toplam oyun FPS’ini kapsamaz. |
| M1-V04 · Orta · Kalkan için yeni süre dört saniye | Eski sekiz saniye sınırındaki kayıtlar açılıyor ve dört saniyenin üstündeki şarj dolu sayılıyor. Doğuş koruması üç saniye sürüyor. Chromium’da hazırlanmış doğuş kaydı, gerçek Sürdür ve ateş girdisiyle açıldı. Kalkan ilk kez toplam 7,02 oyun saniyesinde doldu ve düşman mermisini emdi. |
| M1-V05 · Düşük · Dar ekranda sistem yazısı köşeli örnekleniyordu | Arayüzde sistem yazısı için yumuşak, isteğe bağlı piksel yazısı ve dünya sprite’ları için keskin örnekleme kullanılıyor. Dikey oyun ve kapı sayacı gerçek çiziciden örneklendi. |

74 Godot test grubunda 52.177 kontrol ve 7 web paketleme testi geçti. Altı kahramanın uçuş pozu ve namlusu ayrı ölçüldü. 970 OpenGL çizim kontrolü de geçti. Chromium’da normal açılış, Ayça seçimi, Shift deparı ve havada ateş geçti. Firefox’ta dokunmatik Zıpla ve Ateş et dikey ve yatay pencerede ayrı ayrı geçti. Yerel web paketi 0.57.7 `e9d752756bc3b2bc` ve 13 manifest dosyası doğrulandı. Canlı Pages paketi `798e982ff580f009`. Fiziksel telefon ve kol testi bekliyor. [Varlık kaynakları](../assets/M1-ARCADE-ART-PROVENANCE.md)

### Doğuş koruması ve kalkan · Yerel aday

Tek canlı kahramanın doğuş koruması yere bastığı andan itibaren üç aktif oyun saniyesi sürüyor. Ateş, bomba ve özel yetenek süreyi kesmiyor. Koruma bittikten sonra kalkan sekiz hasarsız oyun saniyesinde bir darbe için doluyor. Portre köşesindeki küçük kalkanın içi dolulukla birlikte yükseliyor. Darbe emildiğinde kısa bir toparlanma süresi veriliyor ve şarj yeniden başlıyor.

Duraklatma sayaçları donduruyor. Bölge geçişleri ve kontrol noktası şarjı koruyor. Önceki kayıtlar boş kalkanla açılıyor. Yeni hayatta şarj sıfırdan başlıyor. 10 Godot test grubu ve 2.499 kontrol geçti. Gösterge masaüstü ve dikey pencerede çizildi. Yerel web paketi `08b860a5a9e48822` ile Chromium’da doğuş kaydından Sürdür, koruma sırasında klavyeyle ateş ve dolu kalkanın bir düşman mermisini emmesi doğrulandı.

### Kök Motoru finali · Yerel aday

Taban `8bac305`, çalışma dalı `feat/mission1-finale-polish`, Godot 4.6.3. Kök Motoru’nun üçüncü evresinde kırılmış yuvalardan bağımsız çekirdek salvosu, iki uyarılı dalga ve yönü önceden belirlenen hücum var. Hücum sonrası karşılık verme süresi korunuyor. Geç kısımlardaki yer tohumu mermileri 210’dan 228’e çıktı.

Silahlar ve araçlar kendi atış seslerini mermi ve namlu parlamasıyla aynı olaydan başlatıyor. Kök Motoru teması savaşta açılıyor ve zaferde sönüyor. Üç ikmal eşyası için özgün çizimler var ve bekçi hediyesi çantadan gerçek iniş konumuna gidiyor. Son sahne “Devam edecek…” kartını açıyor. Kısa ekranda %200 yazıyla puan dökümüne Ayrıntılar’dan ulaşılabiliyor. [Ses kaynakları](../assets/audio/MISSION1-MUSIC.md) · [Görsel kaynaklar](../assets/M1-ARCADE-ART-PROVENANCE.md)

73 Godot test grubunda 51.954 kontrol geçti. Toplam, eşya ölçeği ve sonuç ekranı düzeltmelerinden sonra yeniden çalıştırılan testleri içeriyor. Arena başlangıcına kurulan test sahnesinde altı kahraman gerçek tuş ve fare girişleriyle üç evreyi başlangıç tabancasıyla tamamladı. Ayrı çizim sahnelerinde 970 karakter ve 48 bekçi kare/hiza kontrolü geçti. İkmal atlası önbellekten atıldığında daha önce tutulan 6.292.176 baytlık tam kaynak görüntü serbest bırakılıyor.

Yerel web paketi 0.57.5 `99d8af58a4519ebf`. 13 dosyanın boyutu ve SHA-256 özeti doğrulandı. Chromium’da son evre için hazırlanmış kontrol noktası normal Sürdür düğmesiyle açıldı. Son evre tuş/fareyle tamamlandı. WebAudio çıkışında boss müziği ölçüldü. Dikey pencereye geçiş, bitiş kartı ve skor kaydı doğrulandı. Firefox’ta normal girişten sonra dikey ve yatay dokunmatik ateş ve zıplama geçti. Başlangıçtan yapılan ayrı Chromium koşusu süre sınırında Kırık İskele’deydi. Canlı Pages kontrolünde 0.57.5 `eb9d94d515335102` görünüyordu. Fiziksel telefon ve kol testi ile kullanıcı kabulü bekliyor.

### Güncel durum · Mission 1 teknik adayı

AIONIA v1.7 bu turda canlı standart belgesinden okundu. Drive’daki 21 Kasım tarihli Neon devam ve oynanış devri temel alındı. Eski 0.48 paketi zaten sürüm ağacında bulunduğu için yeniden aktarılmadı.

- 0.55.0 [PR 15](https://github.com/kaansavukduran/aion_endless_run/pull/15) ile `main` `da4e7c669ebc015e010a6f3433f366dde55bebf9` oldu. [PR doğrulaması](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45183289836) 70 paket ve 54.940 kaynak kontrolüyle geçti. Android emülatörü, Windows/macOS paketleri ve Linux tarayıcı/renderer işleri de başarılı. PR Web çıktısı `9ee777554eedf4b8`. [Aynı main commit’inin derlemesi](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45187292906) ve [Pages dağıtımı](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45190702402) başarılı.
- **Canlı 0.55.0 `ba50961df0326477`.** Manifest ve 13 gerçek HTTP dosyası SHA-256, boyut ve WebAssembly MIME türüyle doğrulandı. Canlı Chromium Continue, Firefox ve tam görev akışları çalışıyor. [GitHub Pages](https://kaansavukduran.github.io/aion_endless_run/)
- Önceki canlı sürüm 0.52.0 `1303c953cb98dce4` ve kaynak `d85ac8a`. [Pages kaydı](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45182729343) ve 13 gerçek HTTP dosyasının boyutu, SHA-256 özeti ve WASM MIME türü doğrulandı. Gerçek canlı Chromium’da 23 kontrol ve Linux Firefox’ta açılış/hareket/dikey dönüş geçti. [Canlı oyun](https://kaansavukduran.github.io/aion_endless_run/)
- 0.52.1 [PR 14](https://github.com/kaansavukduran/aion_endless_run/pull/14) ile `main` `9c26f28` oldu. Sıfır boyutlu dokunma düğmesi hatası yeniden üretildi ve düzeltildi. Linux renderer’da 42, hedefli kaynakta 1.565 kontrol geçti. İki Chromium main denemesinde sanal Start beklenirken test kahramanı üç yaşamını kaybetti. 0.52.1 için Pages yayını üretilmedi. Yerine geçen 0.55.0 PR’ında aynı sanal Start ve A akışı geçti. [0.52.1 ana derleme kaydı](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45183998492)
- Gerçek yerel Web paketi 0.55.0 `6a6055e881b8dd9f`. Kök Geçidi’nde Armadillo 36.625, Su Kanalı’nda Kurbağa 32.275 skorla üç evreyi geçip sonuçlarını kaydetti. İki koşu da gerçek menü ve klavye/fare girdileriyle başladı. Su Kanalı’nın sonu aynı tarayıcı oturumunda klavye/fare kumandası devralınarak doğrulandı. Eren iki fiziksel üst ayrımdan Bahçe Terasları’nı ve Bakır Röle’yi geçti, üç boss evresini bitirdi ve 35.875 skoru kaydetti. Aynı tarayıcı oturumundaki ayrı kumanda kaydı üç evreyi gösterir. İlk sürücü arenada durdurulduğu için kendi evre örnekleri kontrolü başarısız kaldı. Kukla karakter veya durum enjeksiyonu kullanılmadı.
- Linux Firefox aynı yerel paketi açtı, klavyeyle ilerledi ve dikey geçişte kahramanı ve koşuyu korudu. Fiziksel Poco/iPhone veya Xbox kolu ve oyuncu kabulü bekliyor.

### 0.57.2 · Hızlı giriş, portreler ve havada ateş

- Taban `4cd108e`. İlk rehber altı portreye açılır. Sonraki **Oyna** ve seçimdeki **Başla** ilk karşılaşmayı doğrudan oynatır. **Sürdür** kayıtlı kahraman ve konumu açar. Boss tanıtımı ve zafer sahnesi kendi yerlerinde çalışır.
- Beş kahramanda ateş parlaması uçuş karesini başa sarıyordu. Uçuş karesini altı kahramanda yerçekimi ve uçuş süresi seçer. Fare karakterin iki olası el konumu arasındaysa yönü gövde merkezi belirler.
- Altı yeni portre kartı doldurur. Açık, yarı kapalı ve kapalı göz kareleri aynı baş ve arka plan kaydını kullanır. Uzak saldırılarda kara keşifçisinin mermi hızı 345 yerine 372 ve her üç saldırının ikisi çift atıştır. Uyarı ve toparlanma süreleri korunur.

### 0.57.1 · Canlı Continue paneli

- Taban `212afe9`. Öndeki kontrol rehberi Türkçe ve İngilizce olarak kahraman seçimini adlandırır.
- Son can sonrası seçim sol üstte aynı on saniyelik sayaçla açılır. Düşmanlar, boss, mermiler ve çevre hareketleri devam eder. Geri dönüş onayla aynı karşılaşmada gerçekleşir. Eski seçim kayıtlarındaki kahraman ve kalan süre korunur. Pencere odak dışındayken sayaç durur.
- Sabit topun atışı 140 birimlik yakın alanda kurulur kurulmaz iptal olur. Dışarıda namlu animasyonu ve yönüne göre atış yapılır. Gövde temasından hasar alanı oluşmaz.
- Oyun değişiklikleri [PR 25](https://github.com/kaansavukduran/aion_endless_run/pull/25) ile `bf6c14e` commit’inde ana dala birleşti. Godot’ta 72 kaynak paketi ve 51.300 kontrol geçti. Gerçek Chromium girdileriyle yatay ve dikey seçim, devam süresi, çevrimdışı yükleme ve zaman aşımı doğrulandı. İngilizce giriş ve altı portre Firefox’ta açıldı. Windows ve macOS paketleri, Linux tarayıcı denetimi ve Android emülatörü [PR doğrulamasında](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45493825380) geçti. Fiziksel cihaz testi yapılmadı.
- Birleşme sonrası ana dal derlemesi görünmedi. Bu devir güncellemesi normal ana dal gönderimini yeniden tetikler. Canlı Pages sürümü, dağıtım ve tarayıcı açılışı doğrulandığında belirlenir.

### Mission 1 · Kahraman yetenekleri

Kurbağa zıplama tuşunu tutup bırakarak Ayça ve Eren gibi yükseğe sıçrar. Dilin ağız bağlantısı açık çene karelerine hizalı. Yutma aralığı 5 saniye ve halka kalan süreyi gösterir. Armadillo ayaktayken özel yetenekle yuvarlanır ve iki yeni basışla atılışı zincirleyebilir. Üç atılışın ardından dolum 3 saniye sürer. Havada gövde karesini zıplama evresi belirler. Ayça ve Eren deparın ilk 3 saniyesinde temasla düşmanları yener. Ateş söndükten sonra temas can kaybettirir. Yeni ateş için deparı bırakıp en az 3 saniyelik dolumu beklemek gerekir. Aion üç zıplama hakkına, Kutsanmış bir yedek koyuna sahip. Eski Mission 1 kayıtları bu sınırlara uyarlanır.

### 0.55.2 · Fener Kıyısı köprüsü ve kurtarma paftaları

- Zorunlu uçurum köprüsünün iki tabliyesi kalıcı. Eski bir kayıt çökme sırasında alındıysa Continue tabliyeleri onarır ve düşmekte olan oyuncuyu köprüye çıkarır. Bahçe Terasları'ndaki çöken servis geçidi kendi kurallarını kullanır.
- Sekiz kurtarılabilir karakterin pozları ve korsanın altı yürüyüş karesi yeniden işlendi. Kimlikler, ayak hizası ve yürüyüş yönü korunarak yeni kareler mevcut kurtarma akışına bağlandı.
- Altı kahramanla eski çökme süresini aşan bekleyiş ve normal geçiş, eski kayıt onarımı, gerçek Linux görüntüleme ve yerel Web dışa aktarması doğrulandı. Mission 1 için oyuncu kabulü bekliyor.

### 0.57.0 · Altı portre, kilitler ve özel saldırılar

- Taban `ac61733680960814e3d470104b0d93d7dd3cf41b`, Godot 4.6.3. AIONIA v1.7 ve Mission 1 regresyon kaydı canlı belgelerden okundu. Başlangıçtaki boş sayfa, altı uzun kartın genel sayfalayıcıya sığmamasından geliyordu.
- Fragaria yüklemesini atlanabilir kontrol rehberi izler. Dikeyde 2×3, yatayda 3×2 portrelerin tamamı tek ekrandadır. Üç kareli göz kırpma seçili kahramanda oynar. Başla, yeni görev açılışına girer. Eski Sonsuz modu oyuncu menüsünden kaldırıldı. Kampanya kayıtları ana ekrandan sürdürülebilir.
- Üç kilit malzemesi ve üç zemin tuzağı için yeni pixel art kareleri yerinde çizilir. Kurbağa dört küçük düşman türünü yutar ve aynı girişle ileri atar. Etki alanı 115 dünya pikseli, yutma aralığı 10 saniye. Armadillo'nun etkin hücumu 0,78 saniye, hız 660 ve hasar 5. [Varlık kaynakları ve kare ölçüleri](../assets/M1-ARCADE-ART-PROVENANCE.md)
- Yerel Chromium’da Türkçe masaüstü ile İngilizce dikey ve döndürülmüş dokunmatik görünüm kullanıldı. Kapalı göz karesi ve Kurbağa ile ilk oynanış açıldı. Tuzak ve kapı durumları ayrıca Linux Godot render sahnesinde görüldü. Nihai kaynak ve Pages paketi sürümün kendi GitHub kontrollerine bağlıdır.

### 0.56.0 · Kovan geçişi ve bitiriş skoru

- Kırık İskele ve Bakır Röle’de birer uçan bal kovanı, işaretli bir geçişte üç ayrı petek bırakır. Petekler zemine veya tabliyeye varınca yakın oyuncuya hasar verir. Kovanın gövdesi yukarı nişanla vurulabilir.
- Sekiz bekçinin altışar gerçek yürüyüş karesi ayak hizasına kaydedildi. Yürüyüş fiziksel mesafeyle ilerler. Altı oyuncu kahramanının geri adım klibi ters çevrildi ve nişan yönünü korur. Araçlar tek namludan daha sık ateş eder. Skimmer’ın yüksek namlusu için yere doğru nişan gerekir.
- Oyuncu öldüğünde anlık skor ve bekçi simgeleri temizlenir. Görevdeki kurtarma ve ödül geçmişi kayıtlı kalır. Bitirme kartı son canlı puanı, bitirme ve kurtarma bonusunu sayar. Y ve Oyna, yeni görev öncesi kahraman seçimini açar. Sürdür aynı kayıttan devam eder.
- [MintoDog’un iki CC0 parçası](../assets/audio/MISSION1-MUSIC.md) orman rotaları ve Root Engine savaşı için deneme olarak eklendi.

### 0.55.3 · Yaya karşılaşmaları ve yardımcı animasyonları

- Yedi yürüyüş bölümündeki seçili karşılaşmalara 13 yer düşmanı ve 15 isteğe bağlı tırmanma yüzeyi eklendi. Fener Nöbetçisi dönüşümlü tek ve işaretli çift atış yapar. Mantar Atıcısı ve sabit makineler daha kısa arayla hazırlanır. Uçan düşmanların saldırı ayarları bu geçişte kapsam dışı.
- Ömer’in uçuşu ve pençe açarak taş bırakması ile Melun’un bekleme, dört ayaklı koşu ve ısırma döngüleri 30 yeni kare kullanır. Hedef ve yüz yönü saldırı sırasında sabitlenir. Melun’un isabeti temas menzili ister.
- İlk skimmer da dahil olmak üzere boş araçlar kahramanın atışını izlemiyor. Namlu, taban ve tutuş noktaları korunarak dört araç ve altı kahramanın ana çizimleri ile seçili geri yürüyüş, bomba ve tepki paftaları işlendi.

### Uygulama ve kanıt

| Forge | Oyuna bağlanan kapsam | Gerçek doğrulama | Açık kalan |
| --- | --- | --- | --- |
| F1 · Yaşam ve Continue | Bir etkin, iki yedek yaşam. 10→0 Continue, altı kahraman, korunmuş karşılaşma ve şema 4 kayıt. | Canlı 0.52.0 normal Chromium 23 kontrol. PR 15 aynı kapıda 23 kontrol ve çevrimdışı tekrar yükleme. | Canlı adayda tekrar. Fiziksel cihaz odağı. |
| F2 · Araçlar | 4 araç, 1 HP, 100 ms darbe duruşu, tek patlama ve güvenli tahliye. | Motor yaşam/araç paketi ve Xvfb gerçek çizim geçti. | Dört aracın her birinde aynı normal oyuncu akışının kayıtları. |
| F3 · Arazi | Yedi bölümde doğal yükselti ve havza, final arenasında ayrıca arazi. Sekme, atış, NPC, araç ve yedek yaşam aynı yüzeyi kullanır. | Gerçek çizim ve üç rota üzerinde sıradan girdi. Su Kanalı ayağı y=208, köprü sonrası açık destek y=−98. | Yeni fiziksel düzenin canlı rotaları. |
| F4 · Kara atıcıları | İki özgün atlas ve iki ayrı düşman rolü. Her düşmana altı yürüyüş karesi, ayrı hazırlık/atış/toparlanma ve üç yenilgi karesi. | 24 hedefli motor kontrolü ve dört çizim. İki rol, normal Chromium’da ayrı karşılaşmalarda hazırlık/atış/toparlanma verdi. | Son adayda yeni seslerin normal karşılaşma kaydı. |
| F5 · Kök Motoru | Arenadan yükselen boss, üç evre, atış portları, kırılan üst yol, çekirdek penceresi, son hücum ve zafer. | Başlangıç tabancası ile ayrı arena koşusunda 6/6 kahraman. Normal girişten üç tamamlanmış rota. Yeniden başlatma rekoru korudu. | Canlı sürümle tam rota ve oyuncu kabulü. |
| F6 · Sanat, giriş ve performans | Aion ve Kutsanmış’ın pafta temelli atlasları önceki teslimden sürer. Yeni düşmanlar ve arena çizimi eklendi. | İki dilde yerleşim ve Xvfb çizimi. PR’da 38 genel tarayıcı, 55 Forge tarayıcı kontrolü, sıfır kaydedilen hata. WebAudio oynat/duraklat örneği. | Yoğun finalin cihaz doğrulaması ve kapsamlı hareket kaydı. |
| F7 · Yayın ve kabul | 0.55.0 `main` ve Pages’te. | PR ve main paketleri geçti. Gerçek sitede `ba50961df0326477` ve 13 dosya doğrulandı. | Canlı normal final ve açık kullanıcı kabulü. |

Yerel kanıt kökleri `/workspace/work/arcade-lives` ve `/workspace/work/mission1-root-engine-runtime`. Dosya adları `roots-final-normal/playthrough.json`, `water-final-frog/operator-arena-result.json`, `water-final-frog/actual-terrain.json`, `terrace-final-eren/manual-fork-proof.jsonl` ve `pr15-evidence-0/source-results.json`. Yerel paket ile PR paketi farklı parmak izlerine sahiptir. Oyun kaynakları karşılaştırılmıştır ve her ölçüm kendi paketiyle anılır.

### 0.55.1 · Dikey menü ve arena toparlanması

- [PR 16](https://github.com/kaansavukduran/aion_endless_run/pull/16), `de8d192`. Dikeyde ölçülmüş eylem panelinin hemen arkasına kahraman seçimi geliyor. Önizleme için daha geniş bir oyun sahnesi kullanılıyor. 320 piksel ve %200 metin dahil 1.181 yerleşim kontrolü geçti. Bu sürümün iki dilli gerçek tarayıcı ve yayın kapıları ayrıca izleniyor.
- Gerçek Teras koşusunda art arda ölüm oyuncuyu Kök Motoru’ndan uzaklaştırdı, sağ kalan dronlar yeni dalgayla üst üste bindi. Yedek yaşam kamerası artık etkin boss’un sol yaklaşımını çerçeveliyor. Eski kamera zaten karşılaşmayı gösteriyorsa konumu korunur. En fazla iki etkin dron var ve sonraki dalga yalnız kaybedilen dronları yerine koyar. Boss sağlığı, kırılmış portlar, gerçek üst soldan giriş ve tek yaşam tüketimi korunur.
- Yeni yaşam/araç paketi eski kaynakta 15 hatayı yakaladı. Düzeltmeden sonra 184 kontrolün hepsi geçti. Ayrı arenadan altı kahramanla üç evre, başlangıç tabancası ve gerçek tekrar düğmesi tekrar geçti. Kayıtlı Teras koşusu değişiklik öncesi 0.55.0 davranışını gösterir.

### Yerel tarayıcı performans ölçümleri

Chromium SwiftShader, 1280×720, yerel HTTP, iki ayrı yeni profil ve pasif QA telemetrisi. Sıralı ölçümler sırasında çalışma makinesinde başka testler de yürüyordu. Sayılar bu koşulun örnekleridir.

| Gözlem | 0.52.0 `669a347596465d0d` | 0.55.0 `6a6055e881b8dd9f` |
| --- | ---: | ---: |
| İlk açılış ve önbellekli açılış | 17,81 / 16,34 sn | 23,47 / 18,32 sn |
| Beş gerçek yeniden başlatma medyanı | 7,18 sn | 9,25 sn |
| Beş yeniden başlatmada düğüm sayısı | Her ölçümde 24 | Her ölçümde 24 |
| Beşinci yeniden başlatmada gözlenen CDP JS heap | 19,06 MB | 18,79 MB |
| PCK | 200.341.712 bayt | 203.421.636 bayt |

Oyunda gözlenen kare aralıkları bu yük altında hedef cihaz performansı ölçümü olarak kullanılamaz. Açılış örneğinde 0.55.0 daha uzun sürdü. Beş örnekteki heap değişimi kalıcı sızıntıyı doğrulamaz. Kanıtlar `performance-baseline/performance-session.json` ve `performance-candidate/performance-session.json` altında.

### Sıradaki ilk işler

1. 0.55.0 canlı açılış, Continue, ses ve normal rota sonucunu kaydet. 0.55.1’in aynı kaynak doğrulamasını ve gerçek tarayıcı kontrollerini tamamla.
2. Güncel pakette tam canlı Mission 1 oynat. Fiziksel cihaz ve kullanıcı onayı açık.

## 23 Kasım 2026 · Yerel 0.54.0 kara atıcıları adayı

- Fener kıyısında Fener Nöbetçisi ve Mantar Atıcısı normal bölüme bağlı. Nöbetçi okunur bir düz atış hattı gösterir. Atıcı önceden işaretlediği noktaya doğru yerçekimli bir kapsül yollar. İkisi de zeminle birlikte yürür, görünür alanda tam hazırlık yapar ve tek atıştan sonra kendi toparlanma süresini geçirir.
- Özgün iki pafta oyunda çiziliyor. Her düşmanda altı yürüyüş karesi, ayrı hazırlık/atış/toparlanma pozları ve üç karelik yere çökme var. Kaynak, ayak ve atış bağlantıları [varlık kaydında](../assets/CAMPAIGN-GROUND-SHOOTERS-PROVENANCE.json).
- 24 hedefli kaynak kontrolü ve dört Linux görüntüleme örneği geçti. Fener Nöbetçisi ve Mantar Atıcısı, 0.54.0 yerel Chromium çıktısında ayrı koşularda görünür hazırlık, gerçek atış ve toparlanma verdi. Bu makbuzlar `ordinary-4` ve `ordinary-5` doğrulama klasörlerindedir. İki farklı atış sesi daha sonra bağlandı. O sesleri içeren son derlemenin sıradan tarayıcı koşusunu tamamlamak gerekiyor.

## 23 Kasım 2026 · Yerel 0.53.0 arazi adayı

- `feat/mission1-ground` çalışma dalında Fener kıyısı, Kırık iskele, Dalların arası, Su kanalı, Bahçe terasları, Kök geçidi ve Bakır röle gerçek yükseklik profilleri kullanıyor. Ortak yüzey hesabı yürüyüşü, araçları, yürüyen düşmanları, NPC ayaklarını, ikmali, mermi engellemesini, bomba sekmesini ve yedek yaşam inişini taşıyor. Eski kaydın konumu ve bekleyen yer hediyeleri gerçek yeni yüzeye uyarlanır.
- 54.871 kaynak kontrolü ve beş Linux görüntüleme örneği geçti. Yerel Chromium normal girişinde Fener kıyısında `y=56`, Kırık iskelede `y=38` ve Su Kanalı havzasında `y=208` seviyelerinde gerçek ayak desteği gözlemlendi. İlk ayrımda normal Aşağı + Zıpla, sonra eğilerek iskele altından Su Kanalı’na inildi. Koşu Bakır röleye ulaştı.
- Sonraki ilk eylem, açık tarayıcı koşusunu sonuca kadar izlemek ve Dalların arası üzerinden Teras ve Kök Geçidi girişlerini doğrulamak. Aday yerel ve üç rotalı test sürüyor.
## 23 Kasım 2026 · 0.52.1 · Dokunma düğmesi yerleşimi

- 0.52.0 PR’sı geçti ve `d85ac8a` ile `main`e alındı. İlk `main` paketinde normal kurtarma akışı geçti. Konsol kapısı `TextServer` sıfır yazı boyutu hatasını yakaladı. Başarısız iş aynı `main` commit’inde yeniden çalıştırılıyor. [GitHub Actions](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45177198891)
- Gerçek Linux çiziminde aynı hata sıfır boyutlu mobil Ateş düğmesiyle yeniden üretildi. Yığın `scripts/touch_button.gd` içindeki yazı ölçümünü gösterdi. Boyutu henüz verilmemiş düğmeler çizilmiyor. Ufak geçici boyutta yazı ölçüsü pozitif tutuluyor.
- Yeni görsel regresyon sıfır boyutu, iki piksellik geçici boyutu ve geçerli düğme boyutunu çiziyor. Boyut verilince dokunma alanı açılıyor. Linux render sürecindeki 42 kontrol geçti. 0.52.1’in tam CI ve Pages doğrulaması bekliyor.

## 23 Kasım 2026 · 0.52.0 · Arcade yaşamı ve araçlar

- Başlangıç, uzaktaki `main` `482d5781da4c58507031c5ce2ea47416750bfd44` ve canlı Pages 0.51.1 (`93a6fb65be472fed`). Neon'un iki Drive devir belgesi 0.48 paketini ve 28 dosya manifestini veriyor. Güncel AIONIA belgesi v1.7. Depodaki altılı kadro ve 0.51.1 düzeltmeleri temel alındı.
- Yaya kahraman tek isabette bir yaşam kaybeder. Bir etkin, iki yedek yaşam vardır. Yeni beden sol üstten aynı karşılaşmaya döner ve ilk bilinçli saldırıya kadar en çok 1,25 saniye korunur. Yaşam bitince ücretsiz Continue 10’dan 0’a sayar ve yeni bir onayla altı gerçek kahramanı açar. Kullanılmış Continue sonuçta sayılır. Duraklatmadaki **Görevi baştan başlat** gerçekten yeni koşu açar.
- Şema 4, karşılaşmayı ve harcanan yaşamı birlikte kaydeder. Şema 1–3 kayıtları ilk açılışta üç yaşamla göç eder. Canlı toparlanma, yükleme veya Continue; boss, ölen düşman, açılmış geçit ve ödül kimliğini geri sarmak için bölüm kurulumuna çağrı yapmaz.
- Dört araç ilk isabette 0 HP’ye iner. Kendi 100 ms hasar pozundan sonra bir patlama ve güvenli pilot tahliyesi oluşur. Sağlık ve onarım ikmali bomba, dolu stokta puan verir. Kutsanmış’ın takipçileri meyve toplar.
- Yerel doğrulama: 144 yaşam/araç, 709 sunum ve giriş, 82 düşman/boss döngüsü, 21 gerçek Linux render kontrolü geçti. Chromium Web çıktısında oyun girdileriyle üç yaşamın tükenmesi, iki yedek dönüş, ağ isteği engellenirken çevrimdışı sayaç yükleme, dikeyde altılı seçim, Kurbağa’yla aynı kıyıya dönüş ve süresi biten kaydın tekrar oynatılamaması doğrulandı. Ayrı gerçek girdi testinde ara açıdaki atış ve sentetik Xbox düğmeleri çalıştı. Masaüstü tarayıcı sekme odağı örneği, gerçek odak kaybı gözlemlenmedikçe **NOT TESTED**. Native odak olayı testi ve fiziksel aygıt testi birbirinden ayrıdır.
- Yayın kanıtı bu kaynakla çalışan [Test and package](https://github.com/kaansavukduran/aion_endless_run/actions/workflows/build.yml) ve [GitHub Pages dağıtımı](https://github.com/kaansavukduran/aion_endless_run/actions/workflows/publish-pages.yml) kayıtlarındadır. Canlı Pages sürümü [manifestten](https://kaansavukduran.github.io/aion_endless_run/build.json) eşleştirilir.
- Sıradaki Forge, Fener kıyısında çizilen ve fiziksel olarak kullanılan bir yürüyüş yüzeyi örneğiyle başlar. Aynı yüzey oyuncu, yürüyen düşman, NPC, araç, mermi, bomba ve yeniden girişe uygulanır. Ardından rota başına arazi farklılaşması, iki yürüyen atıcı rolü ve Kök Motoru finali gelir. Son kullanıcı kabulü bekliyor.

## Tarihçe · 23 Kasım 2026 · 0.50.0

Aşağıdaki kayıt, 0.50.0 doğrulamasının tarihçesidir. Kullanıcı görsel/oynanış kabulü bekliyor; teknik test sonucu kullanıcı kabulü değildir.

- Yetkili kaynak: `kaansavukduran/aion_endless_run`, Godot4.6.3. [PR10](https://github.com/kaansavukduran/aion_endless_run/pull/10) başı `e88bad79b9d4c70c8e84ece2ca15f4f3ec227394`; geçmiş korunarak main'e birleştirme commit'i `8167621180f4c9b5817e5f7e3a9cfbc637e97d43`. Çalışma başlangıcındaki gerçek main `466492f` korundu; eski prompt commit'ine dönülmedi.
- [Son PR CI45098562466](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45098562466), deneme2: **SUCCESS**. Godot66/66 paket, **54.217 kontrol PASS**; Python web7/Android40/macOS3 PASS. [Makinece okunabilir son kaynak sonucu](evidence-sol62/source-results-0.50-final-ci.json) tam e88 kaynağını tanımlar. Önceki sonuç dosyaları kendi commit'lerinin kanıtı olarak korunur.
- Aynı kaynağın Windows/macOS/Linux paket işleri PASS; Linux gerçek render kapıları40/961/308/21, normal tarayıcı kontrolleri/offline, altılı seçim/nişan/kurtarma Forge akışı ve ses yaşam döngüsü PASS. Android'in ilk denemesi uygulama açılmadan Google Emulator indirmesinde bozuk ZIP ile durdu. Özgün hata saklandı; yalnız bu işin tekrarında gerçek emülatör/çevrimdışı/girdi testi PASS. Ürün veya test kapısı değiştirilmedi.
- Main için ayrı [CI45100627441](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45100627441) **SUCCESS**; aynı66/54.217 kaynak kontrolü, masaüstü/Android/tarayıcı kapıları yeniden geçti. [Pages45102014529](https://github.com/kaansavukduran/aion_endless_run/actions/runs/45102014529) **SUCCESS**, tam `8167621` artifact'ını doğrulayıp yayımladı. Aşağıdaki gerçek canlı0.50.0 kabul koşuları ilk yayının **`abfb88139e9af7d3`** build'ine aittir; yerel son `a69aaa019e01382d` ve PR CI `2398c507556061b3` kimlikleri canlı kimlik diye kullanılmaz. Bu son belge/kanıt gönderimi ürün kodunu değiştirmez. Sonraki paketlemenin kimliği [canlı build.json](https://kaansavukduran.github.io/aion_endless_run/build.json) ve aynı commit'in başarılı Actions/Pages kaydıyla doğrulanır; bu dosyanın kendi commit kimliği kendine referansla uydurulmaz.
- Vercel commit durumu **failure / Account is blocked**. Bu hesap engeli giderilmiş veya Vercel güncellenmiş sayılmaz. Yetkili yayın hedefi mevcut [GitHub Pages oyunu](https://kaansavukduran.github.io/aion_endless_run/). Gerçek HTTP'den13 asset indirildi; boyut/SHA-256 manifest ile birebir, WASM MIME doğru. [Canlı bütünlük makbuzu](evidence-sol62/public-0.50-integrity.json); PCK199.168.144 bayt, SHA-256 `40d3157afe9fa8d61cef54b99c7a482ab840e0168a4b8d64a053c6ba13df1859`. Bu dosya kontrolü oyun içi kullanıcı akışı testi yerine geçmez.
- Tam okunan resmi AIONIA kaynağı **v1.7**; son metadata kontrolü aynı13 Kasım2026 kaynağını doğruladı. Neon26 betik+2 test28/28 özgün baytla doğrulandı, son Drive listesi aynı kaldı. Drive'a yükleme/yedek yapılmadı.
- Kanıt sınırlaması: gerçek Linux Firefox/Chromium, Android emülatörü, sanal gamepad ve kontrollü native render fiziksel Poco/iPhone/Xbox/PS/Safari/Edge testi değildir. Yazılım renderer kaydı60fps hedefini kanıtlamaz. Beş kişilik pilot ve kullanıcı sanat/oyun hissi onayı **NOT TESTED / bekliyor**.
- Teknik sınır: altı kahramanlı Mission1 adayı uygulandı ve aşağıdaki kaynak/normal oyun/yayın kapıları tamamlandı. Son belge/kanıt commit'inin standart main/Pages zincirini de izleyip son yanıtın yayın makbuzunda ayır. Sonraki ürün adımı kullanıcı Mission1'i oynayıp açıkça kabul etmeden Mission2 değildir; yalnız yeni kanıtlanan Mission1 kusurunu aynı akışla yeniden üret/düzelt. Fiziksel cihaz erişimi ve kullanıcı sanat/oyun hissi kabulü bekliyor.

### Canlı0.50 kullanıcı akışları

- **Ayça WATER PASS**: gerçek yayımlanmış canvas0.50.0/buildabfb, Chromium156,424,03 saniye,4 gerçek ölüm/kontrol noktası tekrarı,17 kontrol, yakalanan script/tarayıcı hatası0. Gerçek seçim/başlatma, shore→quay→fork_one alt iskele geçidinde çömelme→water→relay→arena, final boss/sonuç, tamamlanmış kalıcı kayıt ve ana menü. Salt gözlem CDP aynı oyun bağlamına bağlandı; konum/sağlık/RNG setters, dokunulmazlık veya düşman temizleme kullanılmadı. Ham kanıt `050-live-rabbit-water/`, gerçek video özgün zamanlıdır ve60fps kabulü değildir.
- **Eren TERRACE PASS**: aynı gerçek kamu build'i/canvas0.50,361,59 saniye,2 gerçek ölüm/kontrol noktası tekrarı,15 kontrol, script/tarayıcı hatası0. İki fiziksel üst ayrım→canopy→terrace→relay→arena, boss/sonuç/kalıcı tamamlanma/ana menü. Ham kanıt `050-live-eren-terrace/`. Bu iki canlı sonuç, tüm6×3 kombinasyonunun oynandığı iddiası değildir; yeni ikinin üçer yerel rotası ve eski kahramanların tam akışları yukarıdaki kesin build kapsamlarıyla ayrı tutulur. [Kompakt canlı sonuç makbuzu](evidence-sol62/live-0.50-results.json) iki görevi ve kayıt/tarayıcı kapsamını birlikte gösterir.
- **Eski0.29 profilinden0.50'ye güncelleme ve Continue/offline PASS**: orijinal ilk açılışta3 kontrol eski profil/karakter/kalıcı verinin yeni runtime'a geçtiğini doğruladı. Aynı profil korunarak nihai devam/çevrimdışı makbuzu10 kontrol ve0 uncaught hata ile tamamlandı. Ayça/Rabbit, shore, skor25, `taken` ve `awarded` içinde yalnız `shore:fruit:1:true` aynen kaldı. Online ve offline tek gerçek dokunuş; menü nesli1/briefing→2/playing gözlemlendikten sonra kesin eşitlikler kontrol edildi. Offline manifest gerçek `aion-offline-abfb88139e9af7d3` CacheStorage'dan okundu; yeni ağ cevabı gibi sunulmadı. Ham son kayıt `050-live-upgrade-complete/`.
- İlk güncelleme testinin4. kontrolü yalnız250ms bekleyip henüz briefing/time0 gözlemini okudu; kalıcı skor hâlâ25'ti. Aynı başarısızlığın hemen sonraki gerçek ekran görüntüsünde gameplay ve SCORE00025 zaten görünüyordu. Bu eski gözlem, veri kaybı kanıtı değildir. Test artık tek dokunuştan sonra en çok15s içinde gerçek menü/nesil onayını bekler;25 skor ve iki kimlik kümesinin kesin şartları gevşetilmez. İlk kırmızı makbuz `050-live-upgrade/` korunur.
- İkinci devam denemesi9 gerçek online/offline sonucu geçti, sonra QA dosya yazıcısı offline iken `no-store` ağ isteği yaparak durdu. Ürün hatası değildir; manifest kaynağı ağdan bağımsız, açık provenansla kaydedildi. İlk serializer hatası `050-live-upgrade-ack/` saklandı; tam test PASS'i yalnız son10/0 makbuzuna aittir. Kaydı hazırlarken normal oynama/kaydetme akışı kullanıldı; QA doğrudan oyun durumu/depolama değeri yazmadı veya silmedi.
- Kamu tarayıcı taşımaları OpenAI bulut TLS proxy'si içinden geçer. Chromium yalnız pinlenmiş proxy leaf SPKI kullanır; doğrudan üretim sertifika zinciri veya fiziksel telefon kabulü iddia edilmez.
- **Gerçek canlı Linux Firefox153 PASS**,10 açılış/offline Continue kontrolü, canvas0.50/buildabfb,0 hata. İlk deneme oyundan önce `SEC_ERROR_UNKNOWN_ISSUER` ile BLOCKED kaldı; `security.enterprise_roots.enabled` tek başına bu Linux ortamında yetmedi. Mevcut OpenAI proxy CA'sı hem issuer hem imza/CA niteliğiyle doğrulandı ve yalnız yeni geçici Firefox NSS test profiline eklendi. `ignore-TLS`, genel güven deposu veya kullanıcının tarayıcısı değiştirilmedi. `050-live-firefox-nss/` tam makbuzdur; ilk issuer engeli saklanır. Bu10 kontrol tam Firefox görevi veya Poco testi değildir; önceki33/9 yerel Gecko kapsamı ayrı kalır.
- Bütün son canlı tarayıcı süreçleri başarı koduyla kapandı; açık tarayıcı bağlamı0. Beş kişilik pilot, fiziksel telefon/tablet/kol, macOS Safari ve Windows Edge uygulanmadı. Video/FPS yazılım renderer sınırları değiştirilmedi. Kullanıcı kabulü bekliyor.

## Başlangıç ve kaynaklar

- Başlangıç: `main` 24fb2850e9eaa7274415f9fa8342956be48411ca (0.29.0, Godot 4.6.3/GDScript). Dal: `ccr-bb237833-janqhg`; her tur PR ile `main`'e alınır.
- Okunan Drive belgeleri (21 Kasım 2026, Google Drive bağlayıcısı): `01_Bolum_Incelemesi.md` (MS3 Mission 1), `04_Bolum_Ritmi_Rotalar_ve_Hikaye.md`, `baslangic_backlog.csv`. Diğer klasör belgeleri listelendi, bu turda tam okunmadı. Canlı AIONIA standardı ve regresyon kaydı bu turda okunmadı; repo içi `AIONIA_STANDARD.md` (son okuma v1.7) ve `.agents/skills/*` sözleşmeleri uygulandı.
- Repo talimatları: `AGENTS.md` yok. `.agents/skills/unslop` ve `fragaria-unslop` (proje sözleşmesi, regresyon kapıları) okundu.

## Faz 0 · Teşhis (kod ve çalışan oyun)

| Soru | Gözlem | Kaynak |
| --- | --- | --- |
| Oyuncu nerede "sağa bas + ateş"e geçiyor? | Ana rotalar 28–30 bin piksel. Platform her 650 px, kapı her 1000 px, sandık her 780 px, meyve her 220 px mekanik aralıkla diziliyor. Alt rotalar 8 adet aynı kalıp beşli düşman grubuyla `lerpf` ile eşit aralıklı dolduruluyor. | `campaign_world.gd` `load_section`, `campaign_content.gd` `populate` |
| Rota değişince eylem değişiyor mu? | 0.29.0'da iki ayrım birebir aynı geometriydi (aynı 3 rampa, aynı alt kanal, aynı 12 meyve, 2 nöbetçi). Seçim yalnızca çıkışa hangi yükseklikte varıldığına bağlıydı; yol boyunca eylem değişmiyordu. | `campaign_routes.gd` (0.29.0) |
| Hangi işaret yapay? | Ayrımda yukarı/aşağı ok tabelaları vardı; dünyadan okunan bir giriş yoktu. | `draw_landmarks` (0.29.0) |
| Arayüz sürtünmesi | Ana menü: "Oyna" ana eylem; Sonsuz/Nasıl oynanır?/Kahramanlar/Ayarlar ikincil. HUD tek şeritte skor, can, bomba, silah ve bekçiler gösteriyor; ayrıntılı inceleme sonraki turda. | Ekran görüntüsü, 0.29.0 |

Öncelik sırası: (1) fiziksel ayrımlar, (2) alt rotalarda elle tasarlanmış karşılaşma ritmi ve sıkıştırma, (3) düşman hazırlık/toparlanma okunurluğu, (4) Kök Motoru evreleri, (5) HUD ve sonuç ekranı.

## Tur günlüğü

### 0.30.0 · Doğal ve farklı iki yol ayrımı

- **Ayrım 1 · Fener Kavşağı (`fork_one`)**: Alt kanal, iskele binasının altındaki gerçek tavanlı bakım geçidinden geçer. Ayakta duran gövde (74 px) ve araç (132 px) geçemez; çömelmiş gövde (40 px) tavanın altına sığar. Geçitte Aşağı bırakılsa da kahraman tavana gömülmez, çömelik kalır. Tavan altında zıplama reddedilir, çıkışta kendiliğinden doğrulur. Binanın çatısı katıdır: üst güverteden Aşağı+Zıpla ile geçide düşülmez. Bina iki yönden de mermi geçirmez. Geçidin içinde ışık çizgisi gibi meyveler, çıkışında bomba ikmali vardır. Ayakta ağza dayanan oyuncuya bir kez "Alçak geçit · sürünmek için eğil (S/↓)" ipucu görünür. Üst yol basamaklardan tırmanmadır.
- **Ayrım 2 · Asma Geçit (`fork_two`)**: Farklı fikir. Alt kök kanalı kökle kilitli bir kapakla kapalıdır; kilit mekanizması (4 vuruş) kırılınca kapak zemini açılır ve +1 kalkan verir. Açılan kapak kalıcı kimlikle (`fork_two:root_lock`) kontrol noktasında açık kalır. Kapalı avlu, üst güvertenin altındaki çitte biter, rota seçmez. Üst hizmet yolu farklı aralıklı basamaklardan oluşur; orta açıklık basıldıktan 2,4 s sonra çöker ve oyuncuyu çukura değil avluya düşürür. Avludan kapak yolu her zaman açık kalır; bölüm kilitlenmez.
- Ok tabelaları kaldırıldı; girişler bina/geçit ve kapak/kilit ile okunur. Rota yardım metni güncellendi.
- Kurallar: `scripts/campaign_routes.gd` sabitleri (`PIER`, `CRAWL_CEILING`, `STAND_HEIGHT`, `CROUCH_HEIGHT`, `MOUNTED_HEIGHT`, `SERVICE_WALKWAYS`, `SERVICE_BRIDGE_SECONDS`, `HATCH_*`). Çizim aynı dikdörtgenleri kullanan geçici şekillerdir.

## Testler (ortam: bulut Linux, Godot 4.6.3 headless/Xvfb llvmpipe, Chromium 1243 SwiftShader)

| Tur | Kontrol | Sonuç |
| --- | --- | --- |
| 0.30.0 | `run_source_tests.py` tüm paketler | PASS · 38.904 kontrol |
| 0.30.0 | `test_campaign_routes.gd` (4 kahraman × 2 ayrım × 2 yol normal hareketle, geçit/tavan/araç/çatı/mermi, kapak/kilit/kayıt, çöken açıklık) | PASS · 169 kontrol |
| 0.30.0 | `browser_campaign.py --combat-controls --offline`, `browser_campaign_audio.py` | PASS |
| 0.30.0 | `browser_forge.py --scenario all --rescue` | 3 denemede 1 PASS. 2 denemede 8 yönlü nişan dizisinde kahraman 1 canla sol sınırda düşman temasıyla öldü ve bekleme zaman aşımına uğradı. Kıyı bölümü; değişen rota koduna girmiyor. Oynak test olarak kayıtlı. |
| 0.30.0 | Fiziksel telefon, fiziksel gamepad | NOT TESTED |

## Bilinen eksikler ve sonraki adım

- Alt rotalar (su 30.000, teras 28.000, kökler 29.000 px) hâlâ eşit aralıklı beşli gruplarla dolu. Sonraki tur: her rota için elle yazılmış, rol öğreten karşılaşma listesi; sıkıştırma; rotaya özgü hareket problemi (su akıntısı, teras rüzgârı, kök karanlığı) ile bağlantı.
- Kök Motoru evreleri, HUD hiyerarşisi ve sonuç ekranı henüz bu çalışmada değişmedi.

## Sol 6.2 sanat sözleşmesi (0.30.0 itibarıyla)

- İskele binası: çarpışma `PIER` = x 780–1180, y −195 (çatı/üst güverte) ile 35 (geçit tavanı) arası. Geçit açıklığı 55 px (zemin 90). Sanat, tavan alt kenarını y=35'te göstermeli; daha alçak çizilirse oyuncu tavanın içinden geçiyormuş gibi görünür.
- Kahraman gövde yükseklikleri (kural): ayakta 74, çömelik 40, araçlı 132 px. Çömelik vuruş merkezi ayaktan −20, ayakta −37.
- Kapak: kilit nesnesi x=820 (vuruş noktası y=−35, yarıçap 45). Kapak zemini x 900–1400; çit x=1400. Çöken hizmet açıklığı x 540–740, y=−140, 2,4 s.
- Bu değerler kuraldır; yeni sprite yalnızca görüntüyü değiştirmeli, çarpışma ve zamanlama sabitlerini değiştirmemelidir.

## Sol 6.2 · 23 Kasım 2026 (Europe/Istanbul) · 0.49.0 ara entegrasyon doğrulaması

Bu tur altı kahramanlı Mission 1 kabul adayı değildir. Ara sürümde mevcut Aion, Kutsanmış, Ayça ve Eren korunur; Armadillo ve Kurbağa ile yeni geri yürüme ve bomba sanatı sonraki entegrasyonda doğrulanacaktır. Kullanıcı kabulü bekliyor. Mission 2 kapsam dışıdır.

- Kaynak: `main` `466492fac40eb4760456738a648eb36f3f2a61c7` (0.30.0) üzerine özgün Neon 0.48 yamasının 28 dosyası, ardından düşman evreleri ve karakter seçimi düzeltmeleri. Canlı AIONIA v1.7, ilgili v1.1 regresyon kaydı ve güncel referans dizini bu oturumda yetkili Drive bağlayıcısıyla okundu. Özel belgelerin tam metinleri depoya eklenmedi.
- Başlangıç yayın ayrımı: GitHub Actions `44913207727`, 0.30.0 Linux render adımında `Rendered junction actor has real collision support: fork_two` ile başarısızdı. Son başarılı Pages işi `44902975788`, `24fb2850e9eaa7274415f9fa8342956be48411ca` kaynaklıydı. 22 Kasım başlangıç canlı `build.json`: 0.29.0, `56d6256c05dff7a1`. Bu eski yayın yeni adayın doğrulaması sayılmaz.
- İlk yerel web çıktısı: Godot 4.6.3, tek iş parçacığı, `packaging/build_web.py`; 0.49.0, build `31309b2d2e4a89f6`. Bu çıktı rota kanıtının kimliğini korumak için `http://127.0.0.1:8798` üzerinde saklandı. Son küçük düşman düzeltmelerinden sonraki nihai yerel çıktı: `a053514fb2ad2016`, `http://127.0.0.1:8799`. Bunlar yayımlanmış adres değildir.

| Kontrol | Durum ve kanıt |
| --- | --- |
| İlk 61 motor paketi | 59 PASS; `campaign` içinde iki eski doğrudan-platform meyve koşulu FAIL; `campaign_selection_flow` 19/19 gözlendiği halde sonuç satırı biçimi nedeniyle çalıştırıcı FAIL. Özgün günlükler korundu. |
| Meyve erişimi düzeltmesi | PASS, `campaign` 419/419. Yeni test, boşluğun üstündeki meyveyi keyfî mesafe eşiğiyle kabul etmek yerine destek yüzeyinden gerçek zıplama fiziğiyle `taken[id]` oluştuğunu sınar. Bu yalıtılmış geometri testi tam normal oyun kanıtı değildir. |
| Seçim testi sonuç satırı | PASS, düzeltilmiş `campaign_selection_flow` 19/19. Önceki yanlış FAIL silinmedi. |
| Son yerel gerçek renderer | PASS, Godot 4.6.3 / Linux X11: 657/657 kontrol (`049-render.log`). Bu görsel/motor kontrolü normal oyuncu rotasının yerine geçmez. |
| İngilizce normal ön yüz | PASS, Chromium/SwiftShader, Linux, 1280×720; 26 kontrol. Dört kahramanın gerçek seçim/onayı, yardım ileri/geri, açılışı yeniden oynat/atla, 393×873 ve 873×393 yön değişimi, kayıt yazmayan Attract, Sonsuz başlat/duraklat/ana menü. Yakalanan Godot/tarayıcı script hatası yok. |
| İlk normal su rotası denemesi | FAIL, 210 saniye sonunda `fork_one` x=764, y=48, araçta. Bot araçtan inmeden alçak geçide basıyordu; görünen araç ve gerçek tavan çarpışması doğru biçimde geçişi engelledi. Bu kayıt ürün kusuru diye sınıflandırılmadı. İlk hata görüntüsü, gözlemi ve performans oturumu korundu. |
| Düzeltilmiş normal su rotası | PASS, ilk `31309b2d2e4a89f6` çıktısı: 348,49 saniye, sıfır ölüm. Shore → quay → gerçek çömelerek iskele geçidi → water → relay → üç evreli boss → zafer/sonuç → kalıcı tamamlanma → ana menü. Gerçek E silah değişimi ve `crawled_under_pier` gözlendi. Godot/tarayıcı script hatası yok. Rota düğmesi, konum/zafer yazımı, düşman temizleme veya dokunulmazlık kullanılmadı. |
| Normal teras rotası | PASS, ilk `31309b2d2e4a89f6` çıktısı: iki fiziksel üst geçit → canopy → terrace → relay → boss → sonuç/kayıt/ana menü. İki gerçek ölüm ve checkpoint tekrarları günlükte korundu. Gerçek E ile heavy → disc değişimi gözlendi; script hatası yok. |
| Normal kök rotası | PASS, nihai `a053514fb2ad2016`, Kutsanmış: gerçek seçim/onay → üst ilk ayrım → canopy → atışla açılan kök kilidi/alt ikinci ayrım → roots → relay → boss/sonuç/kayıt/ana menü. Sıfır ölüm. Gerçek bıçak/mermi kurtarmaları, teşekkür sırasında uzaktan ödül verilmemesi, fiziksel çanta hediyesi, temasla tek seferlik alma ve kalıcı `awarded`/`taken` kayıtları doğrulandı; script hatası yok. |
| Beş ardışık gerçek Retry | PASS, teras denemesinin başında normal duraklat → checkpoint Retry; 10 doğrulama. Her denemede kahraman/bölüm ve `awarded`/`taken` durumu korundu, düğüm sayısı 24 kaldı. Gözlenen süre 1,32–1,82 saniye. |
| Gerçek WebAudio yaşam döngüsü | PASS, nihai `a053514fb2ad2016` üzerinde 35 gözlem, yaklaşık 54 saniye. Gerçek paused → playing → paused girişlerinde `music_starts=1` kaldı, uzun örnek başlatma çoğalması gözlenmedi, yakalanan tarayıcı hatası yok. Bu kontrol işitme/ses kalitesi değerlendirmesi değildir. |
| Linux Firefox 153.0 | PASS, nihai `a053514fb2ad2016`, gerçek Gecko/X11 yazılım render ortamı. Normal menüden başlatma, hareket/ateş/bomba, dokunma, dikey/yatay, duraklat/devam, çevrimdışı yeniden yükleme ve gerçek Continue kayıt koruma; script hatası yok. Chromium'a özgü CDP çoklu dokunma bu kontrolde iddia edilmedi. İlk iki giriş, oyun URL'sinden önce yerel “Profile Missing” nedeniyle BLOCKED idi; yazılabilir TMPDIR yanında XDG_CONFIG_HOME/DATA_HOME/CACHE_HOME kullanılarak ortam düzeltildi, HOME değiştirilmedi. İlk kayıtlar ve bir test-metadata TypeError düzeltmesi ayrı korundu. |
| Nihai yerel build smoke | PASS: `a053514fb2ad2016`, yeni profil, gerçek hareket/ateş/bomba, dokunma/çoklu dokunma/iptal, yön değiştirme, Shift/RMB ve sentetik Xbox sprint/duraklat/devam/ateş/zıpla/bomba. Çevrimdışı tekrar açılış ve gerçek Continue checkpoint/skoru korudu. Script hatası yok. Sentetik gamepad fiziksel donanım kanıtı değildir. |
| Fiziksel cihazlar | NOT TESTED: gerçek telefon/tablet, fiziksel Xbox/gamepad, macOS/Safari ve Windows/Edge. Tarayıcı boyutlandırması fiziksel cihaz testi sayılmadı. |
| Yayın | NOT VERIFIED: bu ara kayıtta 0.49.0 için yeni main/Pages yayını doğrulanmadı. |

Performans kaydı oyun ve tarayıcı ölçümlerini ayırır: gerçek Godot process/physics kare sayaçları, QA `Performance.TIME_PROCESS` / `TIME_PHYSICS_PROCESS` gözlemleri, ayrı tarayıcı rAF/uzun görev örnekleri ve CDP heap bilgisi. 10 Hz monitör gözlemleri tüm motor karelerinin izi değildir. Web'de `MEMORY_STATIC` sıfır döndüğünde bellek sıfır diye sunulmaz, ölçüm kullanılamaz olarak kaydedilir. İlk deneme açılışı 12,66 saniyedir; iki eşzamanlı yazılım render bağlamında ölçülmüştür ve fiziksel cihaz performansı iddiası değildir. Önbellekli açılış, beş ardışık gerçek checkpoint Retry, rota geçişi ve boss örnekleri ayrıca tamamlanacak.

Modern Web Guidance: kurulu paket 1.0.1; kaynak HEAD `64a6d708f5a43f2cd3fde5d4d7db3905ba1bdf65`. `DISABLE_TELEMETRY=1` ile genel, hedefli sorgular kullanılarak `performance`, `interaction-paint-timing`, `progress`, `spatial-navigation`, `accessibility` okundu. Bu tur HTML/CSS/ürün JavaScript'i değiştirilmedi. Canvas içindeki sahne değişimi DOM soft-navigation veya içerik boyaması sayılmadı; browser rAF oyun FPS'i diye raporlanmadı. Mevcut Godot renderer, WASD ve onaylı dokunmatik düzen korundu; deneysel API açılmadı ve dış tarama yapılmadı.


Doğrulanmış kaynak anlık kopyası: [neon-import.json](evidence-sol62/neon-import.json). 26 betik ve 2 testin tamamı özgün baytlarıyla karşılaştırıldı; indirme sonrası iki Drive klasörünün kimlik, boyut ve değiştirilme tarihleri tekrar listelendi, değişiklik yoktu. Yama körlemesine mevcut dosyaların üstüne kopyalanmadı; temiz güncel temel üzerine uygulandı.

Bu entegrasyonda saldırı etkinliği ile toparlanma ardışık hale getirildi; toparlanma saldırı sırasında tüketilmez. Gerçek mini-boss mermisi testi önce iki hatayı yakaladı, düzeltmeden sonra 53/53 döngü kontrolü geçti. Kardeş ritim/genişleme/seçim testleriyle son odaklı tur 632/632 PASS. Gerçek Xvfb/llvmpipe CampaignGame renderi 657/657 PASS; önceki fork_two zemin desteği hatası yeni koşuda görülmedi. Web paketleme 7, Android paket sözleşmeleri 27 ve macOS DMG sözleşmeleri 3 test PASS; bunlar fiziksel cihaz veya kurulmuş paket testi değildir.


## Sol 6.2 · 0.50.0 · Altı kahramanlı teknik aday (doğrulama sürüyor)

23 Kasım 2026, Europe/Istanbul. Teknik aday ile kullanıcı kabulü ayrıdır; kullanıcı oyunu oynayıp açıkça onaylamadı. Mission 2 geliştirilmez. Bu bölüm önceki kayıtları değiştirmeden devam eder. PR #10'daki 0.49 ara aday hiçbir zaman main/Pages'e yayımlanmadı. Onun doğrulanmış düzeltmeleri korunarak aynı PR altı kahramanlı 0.50 adayına ilerletiliyor; 0.49 yayımlanmış önceki sürüm olarak sunulmaz. main/Pages henüz bu kayıtla başarılı ilan edilmez.

### Uygulanan kararlar ve gerçek nedenler

- Eski dört kahramanın kimliği/sırası ve kaynak PNG'leri korunur. Mission 1 kadrosu `aion,sheep,rabbit,eren,armadillo,frog`; Ömer ve Melun iki kullanımlık yardımcı rollerde kalır. Klasik Sonsuz modu özgün dört kahramanla ayrıdır; yeni ikisi sessizce Aion'a çevrilmez. Ana Enter/Space görünür ana eylem olan Mission 1'e gider.
- Geri adım, ileri klibin ters oynatılması değildir. Ortak yüz-X ve gerçek zemin köküyle yeni bağımsız çizimler kullanılır; fizik konumu kare hizasını gizlemek için oynatılmaz. S ile yerde eğilmek artık masaüstü fare nişanını ele geçirmez. Aynı gerçek sahne/girdide eski koşulu geri koyan kontrollü karşılaştırma dört hatayı yakaladı; düzelmiş sahne 108 kontrolü geçti.
- Sınır/kapı tarafından engellenen hareketin amaçlanan hızı sıfır değilken alınan yol sıfır kalıyordu; bu, tutulan bir yürüme karesi üretiyordu. Altı kahramanda aynı sınır örneği önce 6 FAIL, gerçek çözümlenmiş hızı kullanınca 6 PASS. Bu artık fiziksel hızdır; çizimi sabitleyen bir konum telafisi değildir.
- Armadillo: eğil + E/Y/bağlamsal dokunma; hazırlık, kilitli yönde kabuk hücumu, tek temas hasarı, fren ve toparlanma. Kurbağa: aynı eylemle hareket eden ağza bağlı, sonlu menzilli, ilk temasta dönen dil. Yakındaki araç/silah değişimi öncelikli; Shift/LB depar ve üç ana dokunma eylemi korunur. Şarjlı tavşanlar ve Aion çift sıçraması korunur.
- El bombası: tek simülasyon sahibi, `.16` saniyede tek tüketim/bırakma, `.42` saniyelik beden hareketi; gerçek yüzey sekmesi ve süreli patlama. Aynı opak tutuş pikseli/merkez ofseti elde ve uçuşta kullanılır. Elde/uçuşta nesne boyutu aynıdır; açık takip elinde tabanca görünmez. Duraklatma zamanı dondurur; odak/hasar/ölüm harcanmamış eylemi iptal eder. Yeniden deneme geçici bombaları ve bekleme süresini temizler.
- Etkin saldırıdan sonra başlayan toparlanma görünür ve vurulabilir. Mimic ilk karede 73px sıçrıyordu; gerçek süreye bağlı eğriyle 10ms'de yaklaşık 5px yükselir. Burrow hazırlık/hücum/toparlanma bitene kadar yüzeyde kalır. Boss ışın uyarısı sıfırı geçtiğinde bir kez ateşlenir; önce büyük adımda kaybolabiliyordu. Kritik işaretler dumanın üstünde, duman kademeli saydamdır.
- Dar geçidin 55px açıklığı değiştirilmedi. Eski dört kahramanın baş/solungaç/kulak/halesini gerçekten alçaltan ayrı tünel pozları vardır; yeni ikisinin özgün alçak pozları kullanılır. Hasar/ölüm sırasında dar tavanda alçak mevcut çizim uyarlamaları açıkça kaydedilir; bunlar yeni çizilmiş ölüm animasyonu diye sunulmaz.
- Özgün fener korusu açılışı Drive-By Wire'ın sabit referanslarıyla kompozisyon/ışık açısından karşılaştırıldı. Ana menü düzeni korunur. Yeni eldeki tabanca varyantı, 28px'te karmaşık pickup detaylarının renk yığınına dönüşmesini düzeltir; cyan basınç ucu/pirinç çerçeve/kahverengi kabza kimliği, özgün pickup PNG ve diğer on silah korunur. İskele evi mevcut kaliteli piksel ahşap parçalarıyla çizilir; yalnız `draw_pier` değişir, çatı/alt yüzey/rota çarpışmaları aynı kalır.

### Birleşik ilerleme ve kalite tablosu

| Alan | Üretilen / gerekli | Oyuna bağlanan | Gerçek kontrol | Açık kapı |
| --- | --- | --- | --- | --- |
| Neon + GitHub | 28/28 özgün dosya doğrulandı | 0.49 entegrasyon + 0.50 çalışma dalı | Import, tüm kaynak ve export | PR/main/Pages son durumunu aşağıda güncelle |
| Altılı geri yürüme | 6/6, ayrı ileri/geri/alçak çizimler | Gerçek hareket ve nişan seçicisi | 65 paketlik sabit tur 50.462 PASS; son dar düzeltmeler ayrıca | Son normal tarayıcı matrisi sürüyor |
| Armadillo | Kabuk hücumu ve özgün klipler | Seçim, E/Y/dokunma, kayıt/sonuç | 740 yeni kahraman kontrolü; normal görev aşağıda | Son yayın adresinde doğrulama |
| Kurbağa | Ağız/dil/temas/geri çekilme | Seçim, E/Y/dokunma, kayıt/sonuç | 740 kontrol; normal görev sürüyor | Normal boss/sonuç ve canlı doğrulama |
| Altılı kadro | 6/6 | Seçim, yardım, önizleme, tek başlatma, devam | 108 seçim; 1720 sunum; 2739 ölçek/yerleşim | Normal tarayıcı matrisi / fiziksel cihaz |
| El bombası | Hazırlık/bırakma/uçuş/sekme/7 efekt evresi/ses | Tek eylem, gerçek hasar | 346 davranış; 216 kontrollü sahne karesi; tünelde 72 tutuş karesi | Normal tarayıcı ses/girdi son kapısı |
| Diğer animasyonlar | Özgün kaynak envanteri korunur | 13 düşman rolü, 3 boss evresi; mevcut NPC zinciri | 82 döngü; 93 kontrollü rol/evre gözlemi | Kullanıcı okunurluk ve sanat kabulü |
| Başlangıç/seçim | Yeni özgün açılış, 6 kart | Gerçek ekran/olaylar | Native öncesi/sonrası, TR/EN, 200% | Kullanıcı sanat kabulü |
| HUD/akış | Mevcut dar şerit ve onaylı joystick/üç eylem korunur | Gerçek oyun/geri dönüş/yardım | 977 UI; 42 bağlamsal eylem | Fiziksel telefon/gamepad |
| Mission 1 yolları | Üç yaprak ve iki fiziksel ayrım | Su/teras/kökler + röle/büyük boss | 0.49 üçü normal girdilerle tamamlandı | 0.50 yeni ikisi ve son canlı görev |
| Ses/efekt/performans | Yeni özgün bomba sesleri, saydam duman | Gerçek olay/miks | Ayrı normal ses kaydı ve ham motor gözlemleri | Fiziksel referans cihaz bütçesi |
| Main/Pages | Yetkili mevcut zincir korunur | Başarılı main artifact'ı dışında yayın yok | İlk kırmızı CI kayıtları korunur | Son commit/iş/build/canlı sonuç bekliyor |

### Kanıtların sürüm ve yöntem sınırı

- Sabit 0.50 kaynak turu: **65 paket, 50.462 kontrol PASS**, kaynak klasörü `full-65-stable`. Bu turdan sonraki tabanca/tünelde ölüm ve engellenmiş hız düzeltmeleri dar ilgili paketlerle ayrıca kontrol edilir; son CI tam olarak yayımlanan commit'i tekrar sınar.
- Native GL/llvmpipe: altılı ana gövde/rota 961, genişletilmiş kurtarma 308, ritim 21 render kontrolü. Bunlar kurgulanmış sahne örnekleridir, normal görev tamamlama kanıtı değildir. Tünel matrisi 288 kare, özgün fiziksel ayak kökünü ve gerçek 55px tavanı kullanır. Yeni tabanca/eldeki nesne görseli normal oyun ölçeğinde karşılaştırıldı.
- İlk 0.50 yerel web `bec51444a31e3d2b`: Armadillo gerçek S+E ile ilk düşmana vurdu; sıradan tuşlarla su yolu, tüm bölüm geçişleri, boss/zafer/kayıt/ana menü 456,10 saniyede tamamlandı; bir gerçek ölüm/Retry vardı. Bu ilk hash yeni son tabanca/son iskele boyamasını içermez; bu görseller için kanıt diye kullanılmaz.
- Sonraki yerel web `95a71d4766f0fd6e`: yeni tabanca, çizim saati gözlemleri, bütün kahraman/oyun mekanikleri. Kurbağa'nın normal E saldırısı gerçek ilk düşmana temas etti; beş gerçek Pause→Retry 10 kontrolle kimlik ve tek ödülü korudu. Tam kökler görevi 335,57 saniyede bir gerçek ölüm ve checkpoint Retry ile boss/sonuç/kayıt/ana menüye ulaştı. Altılı normal girdi matrisi ayrıca sürüyor. Bu hash son 1px iskele boya dikişi düzeltmesinden öncedir; geometri aynıdır.
- İlk altılı tarayıcı matrisi: bir yardımcının geri sayfa gezinme hatası, ardından farklı kare zamanına ait `data.player` ile `pose.anchor`ı karşılaştırma hatası yakalandı. Örnek farkı tam bir `.05s × 235px/s = 11.75px` adımdı; gövde titreşimi diye sınıflandırılmadı. Hatalı kayıtlar korunur. Yeni test çizim saatini ve o anda zeminde olmayı eşler; normal hızdaki özgün video karelerini doldurmaz/yeniden zamanlamaz.
- Firefox 153 gerçek Linux/Gecko/X11 0.49 son export: 27 normal girdi/offline kontrolü PASS. Önceki iki `Profile Missing` yerel ortam sorunu ve test yardımcısının `browser.version()` hatası korunur; yazılabilir XDG dizinleri ve doğru özellik erişimiyle çözüldü. Chrome/Firefox masaüstü testi fiziksel Poco/iPhone testi değildir.
- Performans ölçümleri SwiftShader ve QA'nın 10Hz durum gözlemi/otomasyon maliyetini içerir. Motor process/physics sayaçları ve süre monitörleri, tarayıcı rAF/uzun görev ve JS heap ayrı sunulur. Yazılım renderer sonuçları üretim telefon FPS'i veya yüzde performans kazanımı diye yorumlanmaz.

### Açık işler / sonraki ilk eylem

1. Normal altılı matrisin ve Kurbağa kökler/boss/sonuç akışının son hash üzerinde sonuçlarını işle. Gerçek bir ürün hatası çıkarsa aynı koşulla giderip ilgili regresyonu çalıştır.
2. 0.49 PR #10'un tarayıcı Forge son aşağı-sağ nişan hazırlığı sorununu gerçek paket izleriyle düzelt; Android aynı son turda PASS. CI gereklilikleri gevşetilmez.
3. 0.50 kaynağını güncel main ile koruyarak birleştir, tam başarılı CI artifact'ını Pages'e taşı ve canlı sürüm/build/karakter/hareket/ateş/yeniden deneme ile son normal Mission 1'i doğrula.
4. Gerçek telefon/tablet, fiziksel Xbox/PS ve Safari/Edge cihaz matrisi erişim bekler; otomasyonu gerçek cihaz veya kullanıcı sanat kabulü gibi sunma.


### Son davranış düzeltmeleri · 0.50 adayının dondurulması

- Gerçek normal tarayıcı girdisi, hareket ederken otomatik yakın yumruğun `idle_fire` seçtiğini gösterdi. Karakter ilerlerken ayaklar sabit kalıyordu. Bu gerçek kusur ölçüm hatası diye elenmedi: altı kahraman × yer/hava kontrollü karşılaştırma önce 12 FAIL, düzeltme sonrası 12 PASS. Her iki gövde sağlayıcısı, hareketli yakın saldırıda gerçek yürüyüş/geri adım/hava evresini korur. Yerinde yumruk ve bıçak kurtarmanın kendi saatleri korunur.
- Kurbağa'nın uzayan dili de hareketli bedeni sabit ayak karesine kilitliyordu. İleri/geri/alçak ileri/alçak geri/hava için 30 özgün açık-ağız karesi bağlandı; hazırlık ve toparlanmada normal yürüyüş kullanılır. Dilin fiziği, süreleri, menzili ve hasarı değişmedi. `frog_tongue_motion` 2873, yeni kahraman 829, sanat 2512 kontrol PASS; normal görevi bitirme kanıtı olarak sunulmadı.
- Gerçek `Game.toggle_pause` sırasında S bırakılması eğik gövdeyi doğrultuyor, bomba ve dilin sunumunu kaybettiriyordu. Geçici duraklama duruşu ve nişanı korunur, devamda girişler bırakılmış olarak kalır; kayda yeni alan eklenmedi. Bomba/duraklatma 566, bağlamsal eylem 42 ve UI 977 kontrol PASS. Odak kaybının mevcut iptal davranışı korunur.
- Son kaynak çalıştırıcısına `frog_tongue_motion` eklendi: tam aday artık 66 test grubu. Tam 66 grubun sonucu tamamlanmadan PASS yazılmaz. CI gerçek altılı render kapıları 961/308/21 ve terrain 40 olarak korunur.
- Normal tarayıcı kanıtı `bc7af24eda63831c`: Armadillo kökler 292,49 saniye / bir gerçek ölüm; teras 370,35 saniye / dört gerçek ölüm. Her iki koşu boss/sonuç/kayıt/ana menüye ulaştı. Bu hash son hareketli yumruk, duraklama sunumu ve Kurbağa dil yürüyüşü düzeltmelerinden öncedir; son animasyon kalitesinin kanıtı değildir.
- Tarayıcı Forge son aşağı-sağ nişan kontrolünde CDP tuş çağrıları yükseliş aralığını tüketiyordu. Zemin durumunu ve yön/eğilmeyi gerçek tuşlarla sıçramadan önce onaylayan hazırlık kullanıldı; havada/yükselişte/gerçek yeni mermi koşulları ve süre sınırı gevşetilmedi. Son 0.49 yerel paket üzerinde 26/26 normal yön/kurtarma kontrolü PASS. Android tutarlı aynı gözlem imleci düzeltmesi son CI'da PASS; fiziksel cihaz testi değildir.


### Son sabit kaynak doğrulaması

`265cdba3b322340642d3f282d7a10748efb8f1c1` ürün ağacı: **66/66 gerçek motor paketi, 53.987 kontrol PASS**. Makinece okunabilir sonuç [source-results-0.50.json](evidence-sol62/source-results-0.50.json). İlk 66 turunun iki kaynak yükleme hatası, bu oturumda birleştirme yapılırken test çalıştırılmasından kaynaklandı; geçici çakışma işaretleri temizlendikten sonra tam tur yeniden çalıştırıldı. İlk günlükler korunur ve o tur başarılı sayılmaz.

Diğer iki ilk-tur hatası bağımsız gerçek nedene sahipti: Armadillo ve Kurbağa'nın alçak elinde aşağı çevrilen yeni tabanca namlusu zeminin yaklaşık 1,02/1,33 piksel altında kalıyordu; mevcut zemin koruması doğru biçimde yatay atış seçiyordu. Sekiz yön testi artık aşağı atışı geçerli hava bağlamında sınar; kesin yön ve 760px/s hız toleransı korunur. Yerdeki altı kahramanın ham namlu/zemin ilişkisi ve gerçek mermi-görünen namlu eşleşmesi ayrıca doğrulanır. Ürün kodu değiştirilmedi. Yön paketi 530/2 FAIL → 560/0; Forge paketi 653/2 → 657/0.

Son yerel web `a9b8f2321cba8a3d` (0.50.0): PCK 199.166.736 bayt, SHA-256 `be604765d93b8d607078f3133a2a6bb84b8d578f4c38d677c40a22391cf20b4f`; 556 ürün girdisinin özeti export öncesi/sonrası aynıdır. Bu hash son hareketli yumruk, duraklatma sunumu ve Kurbağa dil yürüyüşünü içerir. Kurbağa su yolu 303,08 saniye, bir gerçek ölüm/Retry, 16 kontrol ile tüm boss/sonuç/kayıt/ana menü akışını geçti. Normal ilk düşmana gerçek E dili temas etti; hazırlık/uzama/çekilme/toparlanma/bekleme/hazır evreleri kaydedildi. Kalan tarayıcı matrisi ve yayın doğrulaması aşağıdaki sonraki makbuzla kapatılır.


### 0.50 CI giriş denetimleri

PR #10 `265cdba` çalışması `45089990639`: kaynak 66 paket, Windows ve macOS paketleri PASS; Linux gerçek render kapıları 40/961/308/21 PASS. Android menü denetimi eski dört kahramanın tek sayfada bulunmasını beklediğinden FAIL; altılı kadro fiziksel sayfalarla gezilirken test artık tüm altı kimliği tam eşitlikle doğrular ve her sayfada emekli iki kimliği reddeder. Eren/Ayça seçimlerinde aynı gerçek sayfalama kullanılır; 40 Android yardımcı kontrolü PASS. Emülatörün yeni koşusu tamamlanmadan Android PASS sayılmaz.

Aynı CI'nın Linux tarayıcı kontrolü A tuşunu 35px yol alınınca bırakıyordu. Gerçek yerel motor karşılaştırması üç 50ms adımda 35,25px yol alındığını fakat nişanın henüz sağda (`x=+.219`) olduğunu, dördüncü adımda sola (`x=−.227`) geçtiğini gösterdi. Test, aynı 10 saniyelik sınır içinde gerçek yol ve yönü birlikte onayladıktan sonra tuşu bırakır; nihai yön şartı korunur. Yeni bomba denetimi de mühimmat tüketimini `.16s` bıraktıktan sonra `.42s` gövde toparlanmasını bekler; sıradaki gerçek yukarı mermisi gözlenmeden bağımsız açısal geçiş denemesine başlamaz. Başarısız özgün paketler korunur.

Altılı normal tarayıcı matrisinde atışın model anı, bağımsız çizimin gerçek zamanıyla eşlenir. Otomatik atış hareketten sonra oluşturulur ve aynı adımda mermi yaşı ilerler; önceki çizim karesine sabit hızlı geri tahmin uygulamak havada yanlış 21,78px fark üretiyordu. Özgün akışın tam zaman eşliğinde 13 atışı en fazla 0,0000428px farkla doğrulandı. Pasif 10Hz telemetrinin atladığı 11 doğum ayrı NOT_VERIFIED kalır; en yakın görüntü aranmaz, ara kare uydurulmaz, tolerans yükseltilmez. İlk iki kahramanın son normal akışı PASS; kalan dördü hâlâ deneniyor. Özgün video zamanlaması korunur; 60fps istenen yakalama gerçek 60fps başarısı diye sunulmaz.


### Altı kahraman ve tamamlanmış dokunma regresyonu

Son `a9b8f2321cba8a3d` normal klavye/fare matrisi **6/6 kahraman PASS**: 5857 başarılı koşul; 44 hareket grubunda tam atış doğum karesi pasif telemetride bulunmadığından açıkça NOT_VERIFIED (131 tekil doğum). [Altılı matris indeksi](evidence-sol62/six-hero-core-0.50.json) hangi gerçek atış/çizim eşlerinin gözlendiğini ayrı tutar. Altı kahramanın gerçek seçim/başlatma, iki yöne yürüyüş/geri adım/eğilme, duruşa dönüş, havada yeni mermi ve tek bomba akışı geçti. Armadillo'nun tüm hücum evreleri ve Kurbağa'nın gerçek geri yürüyüş sırasında ağız-bağlı dil hareketi de gözlendi. Video özgün zamanlıdır; ölçülen 5,46–10,44 kodlanmış fps, 60fps kabulü değildir.

`a9` tamamlanmış normal Chromium smoke 44, gerçek Linux Firefox 153 akışı 33 ve WebAudio yaşam döngüsü 3 kontrol PASS. Chromium çoklu dokunma/iptal, sanal Xbox ve offline Continue içerir; Firefox Linux Gecko'dur, fiziksel Poco/iPhone/Safari değildir. Bomba probe'u gerçek checkpoint Retry ile bağımsız hazırlanır; `.55s` bekleme süresi bırakma anından başlar. Eski sabit duvar zamanı beklemeleri yeni `.16s` bırakma/`.42s` hareketle geçerli hazırlık oluşturmuyordu. İlk başarısız denemeler korunur.

İlk ek çoklu dokunma denemesi ikinci parmağı bırakmadan sonuç bekledi; sonraki deneme CDP touchEnd listesini yanlış yorumlayıp birinci parmağı bıraktı. Bu iki başlangıç denemesi INVALID test kanıtıdır, ürün hatasını kanıtlamaz; ara sınıflandırma geri çekildi. Son bağımsız `context-fulltap-corrected-baseline` kaydı gerçek olayları doğruladı: ilk pointerdown (110,673), ikinci pointerdown ve pointerup düğme merkezinde (640,537), ilk parmak bırakılmadan tutuluyor. Eski `a9` üzerinde sonraki 1,0 simülasyon saniyesinde can3/eğilme/hazır düğme korunurken yetenek hiç başlamadı; hiçbir ön saldırı, dünya durumu yazımı veya düşman temizleme kullanılmadı. Yalnız bu düzeltilmiş tamamlanmış dokunma kaydı gerçek hata kanıtıdır.

Hedefli düzeltme yalnız `CampaignGame._input` bağlamsal dokunma yolundadır: görünür düğmenin gerçek dikdörtgeni, bağımsız parmak sahibi, tek etkinleşme, GUI öykünmesinden önce tüketme, bırakma/iptal ve odak kaybında temizleme. Beden, sanat, fizik, klavye/fare ve gamepad eşlemeleri değişmedi. Yatay/dikey doğrudan yönlendirme regresyonu önce 60 kontrolde 8 FAIL, sonra ek engelli/sürükleme durumlarıyla **64/64 PASS**; UI 977 ve bomba 566 da PASS. Bunlar motor yönlendirme testleridir; düzeltilmiş yeni web hash'inin gerçek dokunma doğrulaması ayrı kapıdır, henüz başarılı ilan edilmez.

PR `acfa4ad` / CI `45091387046`: kaynak, Windows, macOS ve Android emülatörü PASS. Emülatör altı sayfalı kahraman erişimini, TR/EN yerleşimini, gerçek Aion atış/zıplama, iki tavşanın şarjlı sıçraması, yön değiştirme ve gerçek iki parmak çömel/ateşi doğruladı. Linux aynı turda ikinci dokunmatik bombayı soğuma bitmeden gönderdiğinden FAIL; yeni helper gerçek bırakma saati ve bağımsız normal Retry hazırlığını kullanır. Bu CI başarısızlığı veya sonraki yayın tamamlanmış sayılmaz.

Eski canlı 0.29.0 `56d6256c05dff7a1` üzerinde normal UI ile gerçek test kaydı hazırlandı: Ayça/Rabbit, shore checkpoint, skor25, `taken`/`awarded` içinde tek `shore:fruit:1`, şema3. Gerçek eski service-worker/cache kapalı kalıcı profilde korunur; 0.50 yayımlandığında normal güncelleme ve Continue yoluyla sınanacaktır. Bulut TLS proxy'si için yalnız testte pinlenmiş SPKI taşıması kullanılır; doğrudan üretim sertifikası veya fiziksel cihaz kabulü iddia edilmez.


### Düzeltilmiş dokunma paketi ve son kontrol kapsamı

Yeni yerel paket **0.50.0 / `6cfb02012ffaa168`**: PCK199.167.072 bayt; SHA-256 `8d549684a541346c19fe6750386c567a516e24b726768a9a47a2c408d2f8214e`. Export öncesi/sonrası557 ürün girdisi aynı; `a9` ile karşılaştırınca PCK içindeki tek değişen oyun dosyası `campaign_game.gd` dokunma yönlendirmesidir. Sanat, gövde, fizik, kayıt biçimi ve diğer kontroller aynı kaldı.

- Düzeltilmiş gerçek dokunuşla Armadillo yatay dokunma/Y25, Kurbağa yatay tek dokunma/Y23, Armadillo393×873 dikey iki parmak20 kontrol: **68 PASS**, yakalanan script/tarayıcı hatası yok. Bırakılan noktanın bağlamsal düğme olduğu, ilk çubuk parmağının tutulduğu, tek yetenek/ek silah veya bomba çıkmaması ve temizlik doğrulandı. Önceki yanlış parmak denemeleri bu toplama katılmadı.
- `6cf` yeni profil gerçek normal tarayıcı akışı28 kontrol PASS: hareket/ateş, gerçek G ve tek dokunmatik bomba, iki yön, eşzamanlı hareket/zıplama ve iptal, offline yeniden yükleme ve Continue. Gamepad özel yetenek Y sanal aygıttır; fiziksel Xbox/PS testi değildir.
- GitHub CI `45094356685`, `978f4e2` kaynak işi: **66/66 paket, 54.068 kontrol PASS**, ayrıca40 Python Android yardımcı testi PASS. [CI kaynak sonuçları](evidence-sol62/source-results-0.50-ci.json). Linux font/yerleşim ortamındaki kontrol sayısı yerel53.987'den farklıdır; yeni bağlamsal suite64 kontrol, diğer UI paketleri gerçek ölçülen yerleşim sayısını kullanır. Sayı farkı test eksiltme değildir. Tam platform/yayın zincirinin sonucu henüz bu satırda başarılı ilan edilmez.

Geçerli son test komutu `browser_six_heroes.py --activation-only --inputs touch pad` yalnız gerçek menü girişi ve hedeflenen giriş etkinleşmesini sınar; ana altılı yürüyüş/nişan matrisinin yerine geçmez. `--viewport WIDTH HEIGHT` pozitif boyut doğrulamasıyla eklenmiştir. Baseline, kontrollü sahne, normal yerel oyun, CI, canlı yayın ve kullanıcı sanat kabulü ayrı tutulur. Kullanıcı kabulü bekler; Mission2 geliştirilmez.


### Son arayüz düzeltmesi ve yerel kapıların kapanması

`6cf` üzerinde CI'nın birebir normal komutu `browser_forge.py --scenario all --rescue` TR'de **55 kontrol PASS**: altı gerçek karakter seçimi, ana kart sayfalamasından Aion'a dönüş, açılış/yardım/Attract, iki yön, Sonsuz modu/kol menüsü, sekiz gerçek nişan yönü, çömel/ateş ve ilk kurtarmanın ipten kurtulma/yürüme/çanta/temasla tek ödül zinciri. EN +200% yazı boyutunda ayrı ön yüz34 kontrol PASS. CI978/9f'deki son Linux hatası, testin son Eren sayfasında Aion kartını aramasıydı; gerçek RosterPrevious/Next kullanımı ve yeni kart kimliklerinin motor onayı eklendi. Karakter seçimi kapsamı dörtten altıya çıkarıldı, kör Next döngüleri kaldırıldı. Hiçbir gizli kontrol JS ile açılmadı.

Görsel inceleme, EN200 Main kartında `Kutsanmış` adının son `ş` harfinin ayrı satıra düştüğünü doğruladı. Mevcut fontun tam ad genişliği ölçülür; sığmayan durumda kart/sayfa kapasitesi azalır. Yazı boyutu, ad ve font değiştirilmez. Seçili kart; dil, boyut, yön ve controller seçimi sırasında gerçek kapasiteye göre bulunur. Varsayılan100% işaretçili masaüstünün altılı/iki sütunlu düzeni korunur; dokunmatik dar ekranın mevcut sayfalaması korunur. Eski zorlanmış-dokunma testinin masaüstü altılı grid beklentisi yanlış hazırlıktı ve ilk kırmızı kayıt saklandı; gerçek masaüstü koşulunda koruma testi geçti.

Yerel native kontroller: charge/roll/paged UI **2908**, front presentation **1720**, campaign selection **108** PASS. İki geniş font ailesinde adlar gerçek istenen boyutta kontrol edildi. Yeni en son yerel paket **0.50.0 / `a69aaa019e01382d`**: PCK199.168.144 bayt, SHA-256 `b65c8809a05dde39fbecbc3f7f0b24b2bdebdb2332e35bc04ca0b64921d5139d`.557 ürün girdisi export öncesi/sonrası aynı; `6cf`e göre yalnız `game.gd` ve `pixel_interface.gd` değişti. Beden/sanat, fizik ve düzeltilmiş dokunma kodu aynıdır.

`a69` gerçek EN200 ön yüz34 kontrol PASS; ayrıca normal Settings200→Main gerçek RosterNext→SelectSheep hedefli görüntü4 kontrol PASS: Kutsanmış tek satırda, istenen2.0 yazı boyutu ve font aynıdır; kontroller sığar. Dokunmatik100% mevcut iki kart sayfası ayrı korundu, gerçek işaretçili masaüstü altılı grid native denetimle korundu. Yeni profil startup/offline gerçek Continue7 kontrol PASS. Önceki tam görev/gövde/giriş kanıtları kapsamı değiştirilmeden korunur; arayüz değişikliği için aynı görevler sahte yeni kanıt diye tekrarlanmadı.

Görev sonu kaynak tazelik kontrolü: Drive26 betik+2 testin kimlik/boyut/değiştirilme zamanı yine28/28 aynı, ek dosya yok; iki güncel devir belgesi21 Kasım tarihleriyle aynı. GitHub main hâlâ466492f. AIONIA resmî belge metadata'sı13 Kasım2026T00:29:34.975Z ile okunanv1.7 anlık kopyayla aynı. Bu metadata kontrolü yeni bir içerik okuması veya standart sürümü uydurma değildir. Drive'a yedek/yükleme yapıldığı iddia edilmez.

Sonraki kapı: bu son kaynak ağacının tam CI'sı, main birleştirmesi, başarılı main artifact'ının Pages'e taşınması, gerçek canlı0.50 açılışı, korunmuş0.29 kaydının normal güncellemesi ve canlı Ayça su/Eren teras görevleri. Başarılmayan bu uzak kapılara PASS yazılmaz. Kullanıcı sanat/oynanış kabulü ve fiziksel cihaz matrisi hâlâ ayrıdır; Mission2 yoktur.


### Son kaynak sayfalama regresyonu

CI45097856611 /71c1845 kaynak kapısında yalnız `unslop_quality` testi FAIL: büyük yazıdaki gerçek tek kartlı düzeni dolaşırken test sabit üç sayfa varsayıyordu. Oyun/pager sorunu değildir. Kontrol gerçek önceki/sonraki düğmeleriyle, en çok kahraman sayısı kadar sayfa dolaşır; altı benzersiz ve görünür/erişilebilir kart şartı aynıdır. Aynı eski `/2` varsayımı komşu Arcade roster testinde, üç adımlık sınır seçim akışında da kaldırıldı; üretim dosyası/PCK değişmedi.

Yerel odaklı tekrarlar: Unslop778, charge/roll/paged UI2896, seçim108; komşu Arcade roster893 ve seçim108 PASS. Kontrol sayıları gerçek görünür eylem/font ortamına bağlıdır; sabit toplam değer kalite ölçütü yapılmaz. Test sonu altı karakter kümesi ve bütün görünür kontrol sınırı şartları korunur. Önceki kırmızı günlük ve CI bağlantısı saklıdır. Tam son CI sonucu henüz PASS ilan edilmez.

### 0.51.0 · Aion ve Kutsanmış yeniden çizimi

Kullanıcı iki karakterin T pozuna ve karakter paftasına bağlı yeni oyun çizimleri istedi. Aion için A varyantındaki DNA kuyruğu ve bilim önlüğü, Kutsanmış için v02 paftasındaki hale, krem yün ve iki ayaklı duruş kullanıldı. On özgün atlasın 204 karesi seçim, Mission 1 giriş ve sonuç geçişi, hareket/nişan, dar geçit, bomba, yakın vuruş, ip kesme, hasar ve düşüşe bağlandı. Ayça, Eren, Armadillo ve Kurbağa çizimleri korunur. Güncel kayıt ve kaynaklar [karakter sanat notunda](M1-HERO-ART.md). Farklı piksel estetiğinin kullanıcı kabulü açık kalır.

Armadillo yerle gerçekten temas ederek kabuğunda ilerlediğinde zeminden kısa taş parçaları çıkar. Havada ve ilk kapanışta yeni parça oluşmaz. Azaltılmış hareket seçeneği bu görsel katmanı kapatır. Eski yükleyici kontrolleri artık gerçek StartRun ve PauseRun eylemleri ile gerçek skorun kayıt altına alınmasını bekler.

- [Üç yolun normal giriş kayıtları](evidence-sol62/hero-routes-0.50.json), Armadillo ve Kurbağa ile su, teras ve kök yollarını gerçek boss sonucu ve kayıt dahil ayrı ayrı doğruluyor. Yerel 0.50 yapılarının kimlikleri her satırda belirtilir.
- Önceki canlı 0.50.0 `e51e7e7247abd731` üzerinde Kutsanmış ile kök rotası normal klavye/fare girdileriyle tamamlandı. 16 kontrol, bir gerçek ölüm ve aynı bölümden yeniden deneme, yaklaşık 450 duvar saati saniyesi, gerçek boss sonucu ve ana menü. Böylece 0.50 ailesinde su, teras ve kök rotalarının her biri için canlı tam görev kanıtı var. Kahraman/rota kombinasyonlarının tamamı oynatılmadı.
- Ara 0.51.0 `af1eb6b600424b6c` web paketinde normal klavye/fare Aion 817 ve Kutsanmış 804 kontrol PASS. Gerçek menü seçimi, iki yön ve geri adım, zıplarken ateş, silah namlusu, zemin hizası ve bomba doğrulandı. Hareketsiz oyun durumu enjekte edilmedi. Ağır bulut tarayıcı kaydı 60 kare/s hedefinin altında; ölçülen kayıt kareleri artırılmadı. 393×873 Armadillo dokunma/sanal gamepad 24 kontrol PASS; fiziksel kol testi değildir.
- Temas kareleri eklenmiş 0.51.0 yerel paket `8f39e1813e64181c` üretildi. PCK 200.319.816 bayt, SHA-256 `4acd8a8beb2ef87d664e904446110c915f5d9894476a2e1d29cee238f2e02beb`. Son hedefli motor testleri 4.216 kontrol PASS (gövde 2.798, sunum 504, Mission 1 davranış 66, yeni kahramanlar 848). Yeni yakın vuruş ve ip kesme, gerçek hasar/kurtarma anında kare 3'e ulaşıyor. On kullanılmayan eski hareket kaynağı ve iki eğilme atlası Git geçmişi ve kaynak ağacında korunur, paketlere alınmaz.
- 0.51 yayını bu kayıt yazılırken başlatma aşamasında; en son doğrulanmış Pages 0.50.0. Vercel ayrı olarak `DEPLOYMENT_DISABLED` / Payment required döndürüyor. Sıradaki kapı son yerel tarayıcı sonuçları, PR CI, main CI, Pages ve yeni canlı açılış. Mission 2 kapsam dışında.

Son ürün commit’i `8983722`, tam kaynak kopyasından dışa aktarım `aae78e1c103f6763` (200.319.896 bayt, PCK SHA-256 `ed4fd6fd93c42a1b9449be673f4b051b3023cb8db39bffa9d8586243e05e3372`). Yakın vuruş hareket esnasında adımı korur. Hedefli testlerde 9.244 kontrol PASS. Render denetimindeki 12 ilk yanlış beklenti, iki kahramanın da eski ateş karesini kullandığını varsayıyordu. Aynı kaynak/satır/kare denetimi yeni yakın vuruşa bağlandı. Dağıtım [PR 11](https://github.com/kaansavukduran/aion_endless_run/pull/11) ve mevcut Actions kapısıyla ilerler.

### 0.51.1 · Web güncellemesi ve kurtarma ipucu

- Açık eski sekmedeki düğme ilk ara sürümün adresini koruyabiliyordu. Chromium'da üç gerçek Web paketi ve olağan oyuncu girdileriyle yeniden üretildi. Güncel worker, kasıtlı kurtarma ve yeniden deneme adresleri dışındaki sürümlü girişleri kendi doğrulanmış paketinden açıyor. Yeni düğme, worker ile ağdaki güncel paketin kimliğinin eşleşmesini bekliyor.
- Arcade güncelleme öncesinde aktif koşuyu normal duraklatma yoluyla kaydediyor. Çevrimiçi ve çevrimdışı Continue için aynı tarayıcı profiliyle programatik kayıt yazımı kullanmadan doğrulama komutu: `python3 tests/browser_update_offer.py --exports ESKI ARA ADAY --evidence KANIT`. Önceki güncelleyici yüklüyken de senaryo çalışır. Yeni düğme etiketinin ikinci worker geldiğinde değişmesini de ölçmek için `--modern` kullanılır.
- “Kes” ipucu yalnızca aynı saldırı girdisinin gerçekten kesebildiği en yakın ipte görünüyor. Arena'da üst üste binen iki rehber ayrıldı ve sabit kayıt kimlikleri, hediyeler ve sayıları korundu. Altı kahramanın Mission 1 hareket paftaları gerçek çizicide kontrol edildi. Kullanıcı oynayarak görsel ve oynanış kabulünü verecek.

## 0.57.3 · Ölçümlü yazılım optimizasyonu (25 Kasım 2026)

Ortam: bulut Linux, Godot 4.6.3 headless, yerel CPU (web/WASM için kabaca 2–3 kat yavaş varsayılır, ASSUMED). Ölçüm betiği: 5 tekrar × 600 kare, ortalamaların medyanı.

| Sahne (oyun mantığı/kare) | 0.57.2 | 0.57.3 |
| --- | --- | --- |
| Su rotası sınav karesi | 451 µs | 308–328 µs |
| Kökler orta | 370 µs | 287–302 µs |
| Kıyı başlangıcı | 272 µs | 199–245 µs |
| Kök Motoru | 112 µs | 111–163 µs (gürültü aralığında) |

- `CampaignRescue.hit_rope`/`blast_ropes`: ucuz geometrik test, gizlilik ve kafes aramasından önce. Mermi başına 37,9 → 4,8 µs. Koşullar VE ile bağlı; sonuç aynıdır.
- `CampaignContent.hit_object`: 45 px x-aralığı dışındaki nesneler erken elenir.
- `AionCampaignWorld.gate_closed(gate, alive)`: kapı döngüsü karede bir kez kurulan yaşayan düşman kümesini kullanır (32,5 → 16,3 µs). Tek argümanlı çağrı eski davranıştadır.
- Ödül döngüsü: yatayda 160 px'ten uzak ödüller (en geniş temas: araç dikdörtgeni 92 px) temas kontrolüne girmez; yaş sayacı her ödülde ilerler.
- Regresyon kalkanı: `tests/test_perf_paths.gd` (davranış denkliği + gevşek 2,5 ms kare bütçesi).
- Ertelenen (Katman 2, ayrı tur): sheet ısınması ve çözülmüş sheet bellek sınırı (önceki ölçüm 15 sheet, 94 MB RAM; ilk görünüşte 27–45 ms çözme).
- `browser_forge --rescue` kurtarma yaklaşması rastgele çatışmada can bütçesini (8) aşabiliyor; değişikliksiz 0.57.2'de de 5 denemenin 2'sinde düştü. Oynak test olarak kayıtlı.

## 0.57.4 · Paket boyutu ve bellek (25 Kasım 2026)

| Ölçüt | 0.57.3 | 0.57.4 | Not |
| --- | --- | --- | --- |
| Web PCK | 212,4 MB | 115,1 MB | CONFIRMED, aynı export yöntemi |
| Doku verisi (ctex toplamı) | 216,1 MB | 108,3 MB | CONFIRMED |
| Çözülmüş sheet belleği (kıyı→rıhtım→su→röle→arena akışı) | 17 sheet / 107 MB | 11 sheet / 69 MB | CONFIRMED, Xvfb |
| İkinci ziyarette oyun içi sheet çözme | 0 (hepsi bellekte, sınırsız) | 0 (geçişte ısınır, sınırlı) | CONFIRMED |

- `assets/*.png.import`: 136 doku `compress/mode=1`, `lossy_quality=0.95`. Kayıpsız kalanlar: `m1-selection-portraits`, `campaign-panorama`, `mission-hero-armadillo-low-throw`, `m1-locks-and-traps`, `mission-hero-frog-low-throw`, `keepers-walk` (PSNR < 37 dB). 142 dokuda ortanca PSNR 41,8 dB.
- `RunnerSourcePixels.sheet(path)`: paylaşılan, salt okunur RGBA8 sheet önbelleği (`SHEET_LIMIT` 8, en az kullanılan bırakılır). `enter_section(id)` `load_section` başında, kararmış geçişte bölümün önceden kullandığı sheet'leri çözer. İlk ziyaretteki ilk çözme takılması (27–45 ms yerel) sürer.
- Reddedilen: JSON'u ikili kaynağa çevirmek, yükleme süresini 427 → 1.290 ms'ye çıkarıp boyutu 2,6 katına getirdi. JSON'un %92'si kare silüet aralıkları (`runs`); gerçek çözüm export'ta paketleme ve tembel okuma (büyük değişiklik, öneri).
- Çözülmedi: `browser_forge --rescue` oynaklığı. Bot geri çekilmesi ve can bütçesi 12 denendi, 7 denemenin 3'ünde yine düştü (13 ölüm; yeni 90 s arama zaman aşımı). Değişiklikler geri alındı. Ölüm nedenleri: karga dalışı, yürüyen düşman teması, x≈1756'daki yer nişancısı mermisi. Önerilen çözüm: QA modunda sabit tohum veya daha akıllı bot.


## 0.57.5 · Animasyon, çizim ve doku denetimi

Taban `9ca40b2b228ac58f7c330116aaeda8d4a3e747d4`. Kapsam Mission 1. AIONIA v1.7, AER v1.1 ve referans dizini revizyon 3 incelendi. Motor Godot 4.6.3.

| Bulgu | Onarım ve kabul |
| --- | --- |
| M1-D01 · Orta · Kamera yükseldiğinde fare hedefi kayıyordu | Farenin namlu referansına çizimdeki düşey kamera dönüşümü uygulandı. Sabit hedefe yatay atışta sapma yaklaşık 44° idi. Altı kahramanı iki kamera yüksekliğinde ve iki yönde yatay ve eğik nişanda kapsayan regresyon eklendi. Yerel Chromium’da Kurbağa’nın gerçek şarjlı zıplamasıyla nişan doğrulandı. |
| M1-D02 · Düşük · Yüksek kamerada zeminin üstü boş kalıyordu | Orman ve özgün rota panoramaları görüş alanının tamamına sabit oranla çerçevelendi. Fener Kıyısı ve Su Yolu’nda yüksek kamera anı gerçek OpenGL çiziminden örneklendi. |
| M1-D03 · Düşük · Karga sürüsü aynı anda aynı kareyi çiziyordu | Uçuş fazı her karganın kalıcı doğuş indeksinden kaydırıldı. Uyarı, saldırı ve ölüm kareleri kendi sürelerini kullanıyor. |
| M1-D04 · Düşük · Kayıplı doku sıkıştırması ince piksel çizgilerini yumuşatıyordu | Aion, Kurbağa’nın eğilme ve tükürme paftaları, tabanca, ahşap parçalar ve su kapağı için kayıpsız içe aktarma. Altı dokuda alfa kanalı ve belirgin opaklıktaki pikseller özgün kaynakla eşleşiyor. Yerel Web PCK 115,06 MB’tan 116,13 MB’a çıktı. |
| M1-D05 · Düşük · Durağan duraklatma sahnesi ve atış pozu yinelenen iş oluşturuyordu | Durağan duraklatmada dünya çizim komutları korunuyor, boyut değişimi ve devam çizimi tetikliyor. Görünmez HUD etiketi ve aynı atış pozu için ikinci hesap kaldırıldı. Beş gerçek OpenGL örneğinde 30 motor karesi başına 30 dünya çizimi 0’a indi. Linux Godot mikro ölçümünde izole Kurbağa silah yerleşimi medyanı 129,9 µs’den 95,3 µs’ye düştü. Altı kahramanın altı uçuş evresinde eski ve yeni yerleşim verileri eşleşti. |

73 kaynak paketi ve 51.796 kontrol geçti. 970 gerçek çizim kontrolü kurulu motor sahnelerinde çalıştı. Normal Chromium girdileriyle seçim, yükselen kamerada fareyle atış, eğilmiş pozda duraklatma, dikeye geçiş, çoklu dokunma ve çevrimdışı kayda dönüş doğrulandı. Firefox’ta Ateş et ve Zıpla iki yönde doğru çalıştı. Gamepad kontrolü sanal Gamepad API ile yapıldı. Yerel web paketi `3acf259f3f828065`. Fiziksel Poco ve Xbox kolu test edilmedi. Mikro ölçüm yalnız silah yerleşimine ait.

```text
Denetimde yeniden üretilen M1-D01–D05 yerel adayda giderildi. Tekrar için python3 packaging/run_source_tests.py çalıştır. Gerçek çizim için tests/render_campaign_review.gd dosyasını Godot 4.6.3 ile OpenGL ortamında aç. Fiziksel telefon doğrulaması için yerel adayı yükle ve Fener Kıyısı’nda şarjlı zıplamayı, duraklatmayı ve yön dönüşünü dene.
```

## 0.57.6 · İlk ziyaret ısınması (25 Kasım 2026)

- GPT'nin 0.57.5 değişikliği (mobilde Ateş Zıpla'nın üstünde, Bağlam Bomba'nın üstünde, yerleşim testi) denetlendi: doğru, performans etkisi yok; kare ölçümü 0.57.4 ile aynı aralıkta (su sınavı 368 µs, gürültü ±40 µs).
- `assets/SECTION-SHEETS.json`: bölüm başına kahramandan bağımsız dünya sayfaları. Yeniden üretme: `xvfb-run -a godot --audio-driver Dummy --script tests/gen_section_sheets.gd`. Kahraman sayfaları her kare çizildiği için listede yoktur (`RunnerSourcePixels.hero_sheet`).
- `RunnerSourcePixels.enter_section`: liste ∪ oturum geçmişi, en fazla `SHEET_LIMIT` (12). Ölçüm (Xvfb, kıyı→rıhtım→çatal→su→çatal→kökler→röle→arena, ilk ziyaret): oyun içi sayfa çözme 19 → 2; geçişlerde toplam 515 ms yerel çözme (kararmış ekranda); tepe çözülmüş sayfa belleği 75,5 MB.
- Reddedilen: `browser_forge` oynaklığı için sabit QA tohumu. Ölümler her koşuda aynı x konumlarında; tohum değil, yazılımsal GPU altında duvar saatiyle tepki veren bot zamanlaması belirleyici.

## 0.57.7 · Silüet paketleme ve kurtarma botu (25 Kasım 2026)

- `RunnerSourcePixels.runs(frame)`: kaynak ağaçta `runs` listesini olduğu gibi döndürür; dışa aktarılmış yapıda `"DOSYA.json:ofset:adet"` başvurusunu `res://assets/DOSYA.json.runs` (küçük-endian uint16 üçlüler) bloğundan okur. 14 sanat bankası bunu kullanır.
- `addons/aion_runs_pack` (EditorExportPlugin, `project.godot` içinde etkin, dışa aktarımdan hariç): `assets/*.json` içindeki her `runs` listesini metin düzeyinde keser; dosyanın geri kalan her baytı aynı kalır (yeniden yazmak `full_precision` ile bile iki ondalık sayıyı son basamakta değiştirdiği için reddedildi). Tüm platform dışa aktarımlarına uygulanır.
- `tests/test_runs_pack.gd` (63 kontrol): 30 dosyanın hepsinde paketlenmiş JSON + blok, kaynakla birebir aynı veriyi ve aralıkları verir.
- Ölçüm (yerel, başsız, 3 tekrar): 51 JSON dosyasının yüklenmesi paketsiz PCK'da 449–458 ms, paketli PCK'da 46–70 ms. 832.868 aralığın tamamını açmak 170 ms; yalnızca ilk kesilen karelerde, kare başına ~30 µs ödenir. PCK 115.064.176 → 110.512.896 bayt.
- `tests/browser_forge.py --rescue`: tur süresi 0,57 s → 0,125 s (her turdaki `bounding_box()` ve gerçek fare hareketi bir kare bekliyordu; tuval kutusu 2 s önbellekte, fare yalnızca nişan 36 px'ten fazla değişince hareket eder). Karga hazırlığı ya da süzülme bandının altındaki karga dalış sayılır, bot onun altında durmaz; mermi yolu hız ve yerçekimiyle tahmin edilir; atılmak üzere olan gnom/böcek üstünden zıplanır. Sonuç: eski bot 2/4 (koşu başına 6–9 ölüm), yeni bot 6/6 (en fazla 3 ölüm, bütçe 8). İzleme kaydı (`rescue-attempts.jsonl`) artık yakın düşmanları, mermileri ve basılan tuşları içerir.

## 0.58.7 · Açılış dokuları ve denetim düzeltmeleri (26 Kasım 2026)

- Silinen ölü `preload`'lar: `game.gd` `ACTION_SHEET`, `COMBAT_SHEET`, `ROLL_SHEET` ve `RUNNER_SHEETS` içindeki `wolf`/`sheep`; `adventure_view.gd` `ENEMIES`, `ITEMS`; `evolution_view.gd` `GIRLS`. `campaign_art.gd` ve `landscape_view.gd` `SOURCE` artık doku değil dosya yolu (pikseller zaten `RunnerSourcePixels`'tan geliyordu). PNG dosyaları değişmedi.
- Ölçüm (dışa aktarılmış PCK, yerel başsız, 5 tekrar): `load("res://main.tscn")` medyanı 1.787 → 1.224 ms. Açılışta önbellekte doku 29 → 19. Kalan görev dokularını tembel yüklemek maliyeti oyun içine (takılma) taşıyacağı için yapılmadı.
- `tests/test_boot_preloads.gd`: kullanılmayan doku `preload`'u ve açılışta 19'dan fazla doku yüklenmesi hata sayılır (eski kodda 6 hata verdiği doğrulandı).
- Düzeltme: `CampaignContent.relay_opening_blocked` ortağın `flash` anahtarını `get` ile okur; nişancı ilk kez etkinleşmeden dron kontrol yapınca `step_enemies` her karede betik hatasıyla duruyordu.
- Düzeltme: teknisyenin `relay_part` hediyesi `CampaignRoutes.draw_part` ile çizilir; `ForgeItemBank` karesi olmadığı için `_draw` yarıda kesiliyordu (NPC'lerden sonraki her şey yaklaşık 0,45 s çizilmiyordu). `tests/test_audit_0587.gd` ikisini de kapsar.
- Denendi, reddedildi: ölüm, NPC yürüyüşü ve kahraman temas sayfalarını bölüm ısınma listesine eklemek. İlk ziyaret turunda oyun içi sayfa çözmeyi azaltmadı (12 → 13–15). Bankalar kesilen kareyi önbelleğe aldığı için LRU kahraman sayfalarının kullanıldığını görmüyor; sınırı 16'ya çıkarmak +24 MB bellekle yine takılmayı gidermedi. Kalıcı çözüm için öneri: bir sayfa çözüldüğünde o atlasın bütün karelerini bir kerede kesmek.
- Açık soru (tasarım): ölümden sonra tabanca mermisi sıfırsa sıfır mermiyle doğuluyor; yalnızca Devam 36'ya tamamlıyor.

## 0.58.9 · Bayt bütçeli sayfa önbelleği ve ilk kullanım ön-kesimi (26 Kasım 2026)

- `RunnerSourcePixels`: `SHEET_BUDGET` 72 MB (eski 12 tam sayfa) + `SHEET_LIMIT` 32 tavanı. `sheet_bytes(path)` boyutu `.ctex` başlığından okur (çözmeden). Isınma listesi bütçeye sığan en yeni girdilerle sınırlı.
- `CampaignPrewarm.section(w)` (`load_section` sonunda, dünya sayfaları ısınmadan önce): bölümdeki düşman türlerinin ölüm kareleri, kahramanın `melee`/`rescue_cut` kareleri, NPC'lerin 12 karesi ve `fork_one`'da tünel kareleri. Başlık demosu `prewarm_art=false` ile eski tembel kesimde kalır.
- Ölçüm (Xvfb, `aion`, ilk ziyaret turu kıyı→rıhtım→kanopi→çatal→su→teras→kökler→röle→arena; yalnız bölüm değişmeyen karelerdeki çözmeler sayılır): oyun içi çözme 4–5 → 1–2; tepe çözülmüş sayfa 72,0 → 69,3 MB. Bedel: bölüm yüklemeleri tur boyunca toplam yaklaşık +440 ms (kıyı ~200 ms, arena ~100–170 ms), hepsi kararmış geçişte.
- Ölçüm düzeltmesi: 0.58.7'de "reddedildi" yazılan ısınma denemesinin ölçümü, dünyanın kendi geçtiği bölüm yüklemelerini de oyun içi sayıyordu; bu turdaki prob bunu ayırır.
- Yalnız bayt bütçesi (ön-kesimsiz) 8 oyun içi çözme verdi: ikisi birlikte gerekli.
- `tests/test_perf_paths.gd`: bütçe/tavan, satır şeridi maliyeti, ısınma bütçesi ve ön-kesim sonrası sıfır çözme (ön-kesim olmadan 2 hata verdiği doğrulandı).
- Denetim bulgusu, düzeltilmedi: mermisi kalan özel silah + boş tabancayla ölen kahraman 0 mermiyle doğuyor. Bu kasıtlı: `test_campaign_forge_relay` ("normal loss rule") ve `test_campaign_rhythm` bunu sabitliyor; acil taban yalnız tamamen boş tabancaya verilir.
- Açık öneri (tasarım): rota levhası ipucu, bölüm girişindeki kontrol noktası bildirimi (2 s) sürerken okunursa sessizce kaydediliyor ve metni hiç görünmüyor; kıyıdaki gibi `arc_checkpoint` bildirimini değiştirmesi önerilir.

