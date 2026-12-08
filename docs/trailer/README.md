# Fragman çekimi

Oyunun kendi görüntüsünden ve sesinden fragman üretir. Bu klasör `.gdignore` ile Godot dışında tutulur; oyuna paketlenmez.

1. 1920×1080 için proje köküne geçici bir `override.cfg` yaz ve çekimden sonra sil (depoya eklenmez):

   ```ini
   [display]
   window/size/window_width_override=1920
   window/size/window_height_override=1080
   ```

2. Çekim (yaklaşık 50 saniye, 60 fps, yazılım çizimiyle birkaç dakika):

   ```sh
   TRAILER_SHOTS=docs/trailer/shots.json xvfb-run -a --server-args='-screen 0 1920x1080x24' \
     godot --audio-driver Dummy --write-movie build/trailer-raw.avi --fixed-fps 60 --script docs/trailer/capture.gd
   ```

3. Kurgu: `ffmpeg` ile `assets/fonts/Jersey10-Regular.ttf` altyazıları (zemin bandında, `y=h-112`), açılış ve kapanış kartları, `libx264 -crf 24`, ses `loudnorm=I=-16`. Boss sahnesindeki "Atla" düğmeli giriş kesilir.

`shots.json` her sahne için kahramanı, bölümü, kare sayısını, başlangıç konumunu (`x` 1'den küçükse bölüm uzunluğunun oranı), bomba karelerini (`grenades`) ve deparı (`sprint`) verir. Sürücü her sahnenin sonunda yerde yürüme ve havada kalma oranını yazar: ilk sürümde bot sürekli zıpladığı için yürüyüş animasyonu görünmüyordu. Sürücü kahramanı hasar almaz yapar; görüntü tanıtımdır, oynanış kanıtı değildir.

## Reduced motion pitfall

Saved settings on the capture machine can have reduced motion switched on
(the test suites leave it that way). With it on, every hero stays on the first
frame of its animation and appears to slide. `capture.gd` therefore forces full
motion and effects before recording, and each shot prints
`body frames seen N`; a value of 1 means the animation is frozen and the take
must be discarded.
