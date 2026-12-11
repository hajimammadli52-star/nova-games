# Duman limanı

Android üçün üfüqi ekranda oynanan növbəli taktiki fantaziya RPG-si. Oyun Godot 4.7.2 və GDScript ilə hazırlanıb.

## Telefonda oynamaq

Android 7.0 və daha yeni sistemdə `Duman-Limani.apk` faylını quraşdır və **Duman Limanı** tətbiqini aç. Bu, ARM64 və x86-64 cihazlar üçün imzalanmış debug quruluşudur. USB ilə quraşdırmaq üçün:

```sh
adb install -r Duman-Limani.apk
adb shell am start -n games.nova.dumanlimani/com.godot.game.GodotAppLauncher
```

1. Qəhrəmanına ad ver. Ordu ekranında dəstəni seçib göstəricilərinə bax. **Yuxarı** və **Aşağı** ilə dəstənin başlanğıc mövqeyini dəyiş, sonra ordunu təsdiqlə.
2. Xəritədə **Köhnə keçid** seç. Brifinqdə hər iki ordunu, dəstə sayını, ümumi HP-ni və atış sayını yoxla. Mini xəritə başlanğıc mövqelərini, maneələri və barrikadaları göstərir. Yerləşdirmədə siyahıdan və ya meydandan dəstəni seç. Nöqtəli xanaya toxunmaq dəstəni ora aparır. İki oxla işarələnmiş xanaya toxunmaq müttəfiq dəstələrin yerini dəyişir.
3. Döyüşdə sağ paneldəki növbə zolağı cari dəstəni və ondan sonra gözlənilən iki gedişi göstərir. Qızılı çərçivə cari dəstəni işarələyir. İlk toxunuş hərəkət yolunu nömrələyir və ya hücumun zərər proqnozunu göstərir. İkinci toxunuş əmri icra edir. Nişangah hücumu, romb sehri, çarpaz nişan isə dağıdıla bilən barrikadanı göstərir. Dəstədə **M** müdafiəni, **Z** zəhəri bildirir. Oxçu qonşuluqdakı düşmən aradan qalxanadək uzağa ata bilmir.
4. Qələbədən sonra mükafat avtomatik saxlanır. Qamış yayını nəticə ekranından və ya **Qəhrəman** bölməsindən təchiz et. Nəticədə növbəti görüşü seç və ya xəritəyə qayıt. Meşə və sahil qollarını istənilən sırada tamamla. Qala azad olunandan sonra **Mayak keşikçiliyi** qalibiyyətlə bitərsə üçüncü səviyyə və gildiya sınağı açılır. Xəritədə **Kampaniya yolu** açıq nöqtəni `→`, bitirilmiş nöqtəni `✓` və bağlı nöqtəni `○` ilə göstərir. Bağlı nöqtəyə toxunanda tələbi oxuya bilərsən.
5. **Pauza** və Android-in geri düyməsi döyüş zamanı fasilə verir. **Saxla və çıx** seçəndə oyun növbəti açılışda son saxlanmış vəziyyətdən davam edir. **Geri çəkil** seçimi təsdiqdən sonra döyüşü mükafatsız bitirir. Görüş açıqdırsa, nəticə ekranından yenidən başlada bilərsən.
6. Döyüşdə **Son hücum** paneli vurulan zərəri və itkiləri göstərir. Cavab zərbəsi olduqda onun nəticəsi eyni paneldə ayrıca görünür. Döyüş hesabatında növbə sayı, rəqibin itkisi və ordunun hər vahid növü üzrə sağ qalanlar görünür. Köhnə döyüşü tapmaq üçün **Jurnal** bölməsində nəticə filtrindən istifadə et. Qeydi seçib tarixə, mükafata və itkilərə bax, sonra **Döyüşü izlə** düyməsini bas. Təkrarda ilk və son kadra keç, addım-addım bax və ya ×1 və ×2 sürətlə oynat. Meydan kadrları olmayan köhnə qeydlər hadisə jurnalı kimi açılır.
7. Xəritədən və ya qaladan **Liman gildiyası**na keç. Üçüncü səviyyədə qəbul döyüşü açılır. Qəbuldan sonra **Gündəlik keşik** və **Bərə müşayiəti** arasından seç. Gündə bir qələbə mükafatı var. Seçimlər saat 00:00 UTC-də yenilənir.
8. Qala dükanından yay, zireh və nişan al. **Qəhrəman** ekranında hər yuvaya ayrıca əşya tax. Zireh döyüşdə müdafiəni, nişan başlanğıc mananı artırır.
9. İkinci səviyyədə **Fraksiya və istedadlar** bölməsindən qarnizon və aktiv istedad seç. Qüllədə çağırıla bilən dəstə fraksiyaya görə dəyişir. **Liman poçtu** kampaniya və kubok mərhələlərində yeni məktublar göstərir.
10. Xəritədə **Mayak kuboku** üç ardıcıl AI döyüşü açır. Liman qalasına hücumda kvadrat nişana iki dəfə toxunub mancanaqla uzaq barrikadanı vur. Qalada iki mancanaq atışı var.
11. Yerli döyüşdə **Avtomatik döyüş** seçəndə oyun ordunun növbələrini özü oynayır. **Əl ilə idarə et** düyməsi idarəni geri verir. Pauza hər iki tərəfin növbəsini saxlayır.
12. Döyüşdə istifadə olunan təchizat nəticə yazılanda bir xal aşınır. **Qəhrəman** bölməsində qalan dözümlülüyə bax və **Təmir et** düyməsini seç. Dözümlülüyü sıfır olan əşya təmir olunanadək bonus vermir.
13. Qalada **İş və resurslar** bölməsində körpü növbəsi götür, ağac yığ və ya filiz çıxar. Hər dəfə bir iş açıq olur. Göstərilən vaxt bitəndə **Qazancı al** düyməsini bas. Oyun bağlı olanda da vaxt keçir.
14. **Liman bazarı**nda ağac və filizi 1, 5 və ya 10 ədədlik partiyalarla alıb sata bilərsən. Sifariş qiymətini təsdiqdən əvvəl görürsən. **Liman anbarı** üçün 15 qızıl, 3 ağac və 2 filiz sərf olunur. Anbar yeni toplama işlərinə bir əlavə resurs verir.

## Mənbəni işə salmaq

```sh
godot --headless --editor --import --quit
godot --path .
```

Android SDK və JDK 17 və ya uyğun JDK-nı Godot-un **Editor Settings → Export → Android** bölməsində göstər. Godot 4.7.2 Android ixrac şablonlarını quraşdır. Eyni kataloqdan APK yığ:

```sh
mkdir -p ../nova-games-output
godot --headless --path . --export-debug Android ../nova-games-output/Duman-Limani.apk
```

## Yerli şəbəkə

```sh
godot --headless --path . -s net/server.gd
```

Eyni Wi-Fi şəbəkəsində olan cihazlarda **Şəbəkə lobbisi** aç və serverin IP ünvanına TCP 28472 portu ilə qoşul. Server uyğunlaşdırmanı, əmrlərin qəbulunu, otağın bərpasını və reytinqi idarə edir. Bu quruluş etibarlı yerli şəbəkə üçün nəzərdə tutulub və TCP trafiki şifrələnmir.

- **Duel** iki oyunçu, **2v2** dörd oyunçu gözləyir. 2v2-də hər oyunçu öz dəstələrinə əmr verir. Otaq açıqdırsa tamaşaçı kimi qoşula bilərsən.
- Şəbəkə döyüşündə öz növbəndə işarələnmiş xanaya toxun. Sağ panel hərəkət məsafəsini, zərəri, sursatı və mümkün cavab zərbəsini göstərir. Əmri həmin paneldə təsdiqlə. Vaxt bitəndə server müdafiə əmrini icra edir.
- **Fənər gecəsi · Mövsüm reytinqi** gündə üç reytinq döyüşü verir. Qələbə 12 xal qazandırır. Cari sıralamaya və əvvəlki mövsümün yekununa eyni ekrandan baxa bilərsən. Qala xəritəsindəki yerli Fənər gecəsinin öz irəliləyişi var.
- **Oyunçulararası bazar** satıcı və alıcını eyni yerli serverdə birləşdirir. Bu bölməni qaladakı liman bazarından və ya şəbəkə lobbisindən aç. Şəbəkə anbarı ilk girişdə 100 qızıl, 5 ağac və 5 filizlə açılır. Bu anbarın yerli kampaniyadan ayrı balansı var.
- Elan vermək üçün 25 qızıla bazar köşkü tik. Ağac və ya filizi sabit qiymətlə satışa çıxar və ya başlanğıc qiyməti ilə auksion aç. Elan 5, 30 və ya 60 dəqiqə açıq qalır. Qiymət bütün partiya üçündür. **Yenilə** düyməsi serverdəki son elanları və balansı göstərir.
- Auksionda ən yüksək təklifin qızılı serverdə tutulur. Başqa oyunçu səni keçərsə qızıl geri qayıdır. Müddət bitəndə resurs qalibə, qızıl satıcıya keçir. Təklifi olmayan elan bitəndə resurs sahibinə qayıdır. Elanın müddəti və hesablaşma server yenidən başladıqda saxlanmış vəziyyətdən davam edir.
- Əlaqə itəndə eyni serverə qoşul. Server işlədiyi müddətdə açıq otaq və son döyüş vəziyyəti bərpa olunur. Hesab və sıralama server yenidən başladıqdan sonra da saxlanır.

Emulyatoru və ya USB ilə qoşulmuş telefonu eyni kompüterdəki serverlə sınaqdan keçirmək üçün server işləyərkən `adb reverse tcp:28472 tcp:28472` əmrini icra et. Oyunda server ünvanı kimi `127.0.0.1` yaz. Sınaq bitəndə `adb reverse --remove tcp:28472` əmrini icra et.

## Personaj modelləri

Oyunda nizəçi, oxçu, quldur, izçi, duman kölgəsi və qala mühafizinin Blender-də hazırlanmış modellərindən render olunan 2D animasiyalar göstərilir. Redaktə edilə bilən səhnə `art/characters/source/harbor-units.blend` faylındadır. Blender 4.3 ilə animasiya şəkillərini yenidən yığmaq üçün layihə kökündə bu əmri icra et.

```sh
blender -b -t 4 -P art/characters/source/build.py
```

Hər animasiya şəklində səkkiz ardıcıl kadr var. Sətirlər sakit duruş, hərəkət, hücum, zədə və məğlubiyyət sırası ilə düzülüb. Nizə, qılınc, yay və duman kölgəsinin hücum pozaları ayrıdır. Godot bu şəkilləri oyunla ixrac edir. Blender səhnəsi mənbə arxivindədir.

Dəstə hərəkətdə nişanlanmış marşrutla gedir. Yaxın döyüş üçün rəqibin qonşu xanasına çatmaq mümkündürsə, ilk toxunuş marşrutu və zərər proqnozunu göstərir. Təsdiqdən sonra dəstə bir növbədə yaxınlaşır və ilk zərbəni vurur. Oxçunun uzaq atışı qanunidirsə, atış seçilir. Cavab zərbəsi sağ qalan hədəfin buna hüququ olduqda gəlir.

Oxun uçuşu və zərbə effekti ayrı göstərilir. Cavab zərbəsinin animasiyası ilk zərbədən sonra başlayır.

Ordu ekranındakı iri planları yenidən yığmaq üçün `blender -b -t 4 -P art/characters/source/build_showcase.py` əmrini icra et.

Kampaniya brifinqləri və Liman poçtu Rəna, Tural, Leyla, Murad və Aylinin portretini göstərir. Liman bazarında tacir Nigar görünür. Redaktə edilə bilən səhnə `art/characters/source/harbor-story.blend` faylındadır. Portretləri yenidən yığmaq üçün `blender -b -t 4 -P art/characters/source/build_story.py` əmrini icra et.

Giriş ekranı geniş liman mənzərəsini göstərir. Sahil və şəhər ekranlarında dalğa səsi fon kimi çalır. Meşə pusqusunun brifinqində Turalın iri portreti və meşə mənzərəsi görünür. Külək və yarpaq səsi meşə döyüşündə daha alçaq səslə davam edir. **Səs** düyməsi fonu və döyüş səslərini söndürür.

Qələbə hesabatında personaj döyüşün nəticəsini danışır. Meşə və sahil qollarında hesabat qalan açarı və ya bileti göstərir. Hər ikisi toplananda qala yolu açılır. Liman qalasının nəticə ekranında kampaniya epiloqu, Mayak keşikçiliyinin və gildiya sınağının nəticələrində isə növbəti addım görünür.

## Sınaqları təkrarlamaq

```sh
sh tests/run_ui.sh
sh tests/run_network_ui.sh
godot --headless --path . -s tests/battle_test.gd
godot --headless --path . -s tests/character_atlas_test.gd
godot --headless --path . -s tests/motion_test.gd
godot --headless --path . -s tests/profile_test.gd
godot --headless --path . -s tests/room_timeout.gd
godot --headless --path . -s tests/season_test.gd
godot --headless --path . -s tests/auction_test.gd
python3 tests/auction_network_test.py
python3 tests/network_test.py
python3 tests/season_network_test.py
python3 tests/pairs_network_test.py
```

Ekran görüntüsü almaq üçün qrafik sessiyada `NOVA_SCREENSHOTS=/mütləq/qovluq sh tests/run_ui.sh` işlət. Kampaniyanı sahil qolu ilə başlamaq üçün həmin əmrə `NOVA_COAST_FIRST=1` əlavə et. Nəticələr [TEST-RESULTS.md](TEST-RESULTS.md) faylındadır.

## Render-də brauzer versiyası

Render-də **New → Blueprint** seç. Bu repozitoriyanı və `main` qolunu seç. **Blueprint Path** boş qala bilər, çünki `render.yaml` faylı repozitoriyanın kökündədir. Konfiqurasiya `render-web` qolundakı `web/` qovluğunu statik sayt kimi yayımlayır.

Brauzerdə kampaniya və yerli döyüşlər işləyir. Oyun profili həmin brauzerdə saxlanılır. TCP şəbəkə lobbisi və oyunçulararası bazar Android və masaüstü versiyalarındadır.

Web paketi Godot 4.7.2 və həmin versiyanın export şablonları ilə yenilənir. Layihənin kökündən aşağıdakı əmrləri icra et, sonra nəticəni `render-web` qolunun `web/` qovluğuna commit et.

```sh
build_dir=$(mktemp -d)
sh web-account/build.sh "$build_dir"
python3 -m http.server 3000 --directory "$build_dir"
```

## Şəkilli oyun kitabı

[0.29.0 üçün PDF bələdçi](docs/Duman-Limani-Oyun-Kitabi-0.29.0.pdf) döyüş qaydalarını, kampaniyanı, personaj modellərini və oyun rejimlərini göstərir.


### Google hesabı ilə bulud yaddaşı

Firestore üçün qaydalar `web-account/firestore.rules` faylındadır. Firebase layihəsində **Authentication → Sign-in method → Google** seç və **Authorized domains** siyahısına `duman-limani.onrender.com` domenini əlavə et. Standart Firestore bazası yarat, Web app qeydiyyatdan keçir və tətbiqin açıq parametrlərini `web-account/firebase-config.example.json` nümunəsindəki kimi ayrıca JSON faylında saxla.

```sh
# Firebase CLI qoşulduqdan sonra, Firebase layihə ID-si ilə:
cd web-account
firebase deploy --only firestore:rules --project PROJECT_ID
cd ..
build_dir=$(mktemp -d)
FIREBASE_WEB_CONFIG=/absolute/path/firebase-web-config.json sh web-account/build.sh "$build_dir"
```

Yığımı `render-web` qolunun `web/` qovluğuna köçür. Google düyməsi yalnız Web app parametrləri əlavə edildikdə açılır. İlk dəfə Gmail ilə daxil olanda bulud qeydi yoxdursa, brauzerdəki əvvəlki oyunu qoşmaq təklif olunur. Əks halda hesab üzrə qeyd açılır. Paralel istifadə olunan iki cihaz fərqli gedişlər saxlayanda əvvəlki qeyd avtomatik əvəz edilmir. Bulud qeydi və yerli qonaq yaddaşı ayrı fayllardadır.

```sh
node tests/cloud_save_test.mjs
```
