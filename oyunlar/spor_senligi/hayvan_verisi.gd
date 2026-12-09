class_name SportAnimalData
extends Resource
# Hayvan Spor Şenliği: bir sporcu (hayvanlar/<ad>.tres; Hayvan Postacısı hayvan_verisi.gd kopyası). Hayvan parçalı
# çizilir: gövde ve kafa aynı 256'lık tuvalde iki SVG'dir (Hayvanları Besle'deki çizimler); gözleri, ağzı ve yanakları
# hayvan_yuzu.gd kodla çizer. Yüz yerleri Hayvanları Besle'nin gorseller/svg_uret.py içindeki FACES ile aynıdır.
# Yeni hayvan: gorseller/svg_uret.py çizimi üretir (Besle'nin ANIMALS listesinden), sesini sesler/ses_uret.py
# kopyalar; bu kaynaktan bir .tres yaz ve ayarlar.gd ANIMALS listesine ekle.

## Kısa ad (dosya adıyla aynı)
@export var id: StringName = &""
@export var body_texture: Texture2D
@export var head_texture: Texture2D
## Hayvanın sesi (madalyasını alınca çalar)
@export var voice: AudioStream

@export_group("Yüz (256'lık tuvalde)")
## Gözlerin yüksekliği ve merkezden yana uzaklığı
@export var eye_y: float = 124.0
@export var eye_dx: float = 26.0
## Gözün yarıçapları (yatay, dikey)
@export var eye_size: Vector2 = Vector2(14, 17)
## Göz arkasında beyaz halka (panda gibi koyu göz lekeli hayvanlar için)
@export var eye_white: bool = false
@export var mouth_y: float = 156.0
@export var mouth_width: float = 12.0
@export var cheek_y: float = 150.0
@export var cheek_dx: float = 48.0
## Yanakların rengi (yüz çizimi kullanır)
@export var skin_color: Color = Color.WHITE
## Ağzın altında iki ön diş (tavşan, fare, sincap)
@export var teeth: bool = false
## Ağız yerine gaga (kuş)
@export var beak: bool = false

@export_group("Forma ve aksesuar (256'lık tuvalde)")
## Kafa elipsinin merkezi (y; x hep 128) ve yarıçapları: ter bandı, şapka, fiyonk buna göre oturur
@export var head_center_y: float = 132.0
@export var head_size: Vector2 = Vector2(70, 60)
## Formanın yarı genişliği (gövde elipsi 54; kuşta kanatlar görünsün diye dar)
@export var torso_width: float = 52.0
