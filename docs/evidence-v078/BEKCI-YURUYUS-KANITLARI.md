# Mission 1 bekçi animasyonları

- Pembe saçlı bekçinin v0.77.0 ve v0.78.0 yürüyüşü ve koşusu aynı hızda, aynı zeminde ve oyun pikseliyle yan yana. [Karşılaştırma videosu](./pembe-bekci-once-sonra.mp4)
- Sekiz bekçi, her kimlik için sağa ve sola yürüme ve koşma. [Sekiz bekçinin videosu](./sekiz-bekci-yuruyus-kosu.mp4)
- Fener Kıyısı’nda bağları atışla çözülen bekçinin temastan önce yürümesi, duraklatıp sürdürme, hediye ve koşarak ayrılma. [Normal oynanış videosu](./bekci-normal-oynanis.mp4)

## Oyun içi kontrol

Godot 4.6.3’te yükleme ekranından girildi, Aion seçildi ve atölyeden göreve geçildi. Normal nişan ve ateş girdileri bağı çözdü. Temastan önce bekçi bir yönde 69,4 piksel ilerledi. Duraklatmada konumu ve animasyon karesi sabit kaldı. Temas teşekkürü ve fiziksel hediyeyi başlattı. Ayrılma koşusunda 12 kare gözlendi.

420 × 820 dikey pencere denemesinde menüden azaltılmış hareket açıldı. Bekçi sabit temas karesinde 31,2 piksel yürüdü ve ayrılırken tek karede kaldı. Bu deneme masaüstü Godot penceresinde klavye girdileriyle yapıldı.

Eğim, kenar ve dönüş denemelerinde bekçi Fener Kıyısı’nda 59,93 piksel yatay ilerlerken 25,31 piksel yükseldi. Ayak referansıyla zemin arasında fark ölçülmedi. Bekçi sınırda yerinden sıçramadan döndü. Su Kanalı’nda açık çukurun ve yüksek platformun kenarında geri döndü. Devre dışı kalan platformda sabit temas karesine geçti.

## Kare ve ayak teması

Sabit kameralı oyun içi ölçümde 1.024 örnek alındı. Sekiz bekçinin yürüme ve koşma döngüleri iki yönde de 12 karenin tamamını gösterdi. Yatay hız yürüyüşte 62, koşuda 84 piksel/saniye oldu. Yürüyüş karelerinin 94’ünde taban zeminin ±1 piksel aralığında kaldı. Kalan iki karede sapma 1,07 pikseli aşmadı.

Topuktan parmak ucuna geçiş sırasında aynı anatomik nokta ayrı izlendi. Ardışık karelerde topuk veya parmak ucundaki en büyük yatay yer değişimi yürüyüşte 1,24, koşuda 0,30 piksel oldu. Pembe saçlı bekçinin destek süresindeki en büyük yer değişimi yürüyüşte 0,73, koşuda 0,60 piksel. Diğer bekçiler de hesaba katıldığında tek ayak üzerindeki bir yürüyüş adımında ölçülen en büyük toplam fark 2,88 piksel. Atlasa kayıtlı 168 basış işaretinin tamamı en çok bir kaynak piksel uzaklıkta opak ayak pikseliyle eşleşti. 24 koşu karesi havada geçiyor.
