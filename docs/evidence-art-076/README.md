# 0.76.0 görsel karşılaştırmaları

Görüntüler Godot 4.6.3’te aynı durumlar kurularak alındı. Atölye ve manzara karşılaştırmalarında solda 0.75.0, sağda 0.76.0 yer alıyor. Kök Motoru karşılaştırmasında eski görünüm üstte.

| Görünüm | İncelenen ayrıntı |
| --- | --- |
| [Ölümsüz Dede’nin atölyesi](atolye.jpg) | Kâğıt üzerindeki kurşunkalem, çalışılacak hedef, Dede ve zeminin birbirinden ayrılması |
| [Dikey telefon kadrajları](manzaralar.jpg) | Manzara, kahramanın silüeti ve yatay ilerleyişte ufkun yavaş hareketi |
| [Kıyı kavşağı ve iskele](saha.jpg) | Pompa camı, bekçi ikmali, ahşap alınlıklar ve zemin kesitleri |
| [Dört aracın kapakları](araclar.jpg) | Park, biniş, kapalı şasi ve yukarı nişan sırasında teker ve kabin hizası |
| [Kök Motoru](kok-motoru.jpg) | Gövdenin eğimdeki konumu, omuz bağlantıları ve yerden çıkan kökün kalınlığı |
| [Saldırı pozları](efektler.jpg) | Depar alevinin derinliği, dilin çıkış noktası ve namlu parlamasının yönü |

Bütün kaynak dokuların saydam sınırlarını ve paftalardaki örnek hücreleri ölçmek için proje kökünde aşağıdaki komutu çalıştırın.

```sh
python3 packaging/inspect_visual_assets.py --json build/test-results/visual-assets.json
```
