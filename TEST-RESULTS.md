# Duman limanı sınaqları

Sınaq mühiti Godot 4.7.2, Linux və 960×540 ekran ölçüsüdür. Ekran sınağı layihənin əsas səhnəsindən başlayır və düymələrə koordinatla toxunuş göndərir.

| Mərhələ | Nəticə | Əhatə |
| --- | --- | --- |
| A · Profil və xəritə | Keçdi | Təmiz profil, qəhrəman adı, başlanğıc ordusu, xəritədə ilk ov |
| B · Ordu və döyüş | Keçdi | 3+5 bölünmə, birləşmə, yerləşdirmə, iki toxunuşla əmrlər, səssiz döyüş, ilk qələbə |
| C · Saxlanma və təkrar | Keçdi | Tətbiqi nəticədə bağlayıb açmaq, 40 XP və 30 qızılın bir dəfə köçürülməsi, yayı təchiz etmək, təkrar hadisələr və sürət seçimi |
| D · Kampaniya və gildiya | Keçdi | Meşə və sahil, final və epiloq, səviyyə 2-də bina və çağırış, səviyyə 3-də gildiya və gündəlik keşik. Profil testi hər iki kampaniya sırasını yoxladı. |
| E · Əlavə rejimlər | Keçdi | Təlim dueli, dörd komandanlı 2v2, üç dalğa, Fənər gecəsi. Döyüş sınağında barrikada dağıtma və sağ müttəfiqlə davam ayrıca yoxlandı. |
| F · Şəbəkə | Keçdi | İki müştəri, bir tamaşaçı, eyni növbədə göndərilən iki əmr, vaxtı bitən növbə, atışdan sonra əlaqə itkisi, yenidən qoşulma, təkrar əmr, köhnə reviziya, nəticə və reytinq |
| Android APK | İmzalanıb | İxrac ARM64 və x86-64 üçün yoxlandı. Emulyator nəticəsi aşağıdadır. |

Döyüş mühərrikinin 37 yoxlamasına sursat, əks zərbə, zəhərlə ölüm, təşəbbüs, BFS marşrutu, 100 aktivləşmə həddi və hər növbədə yenidən yükləmə daxildir. Profil sınağı pozulmuş saxlamadan ehtiyat nüsxəyə qayıdışı, yeddi yuva həddini, eyni alış ID-sini, qalib və məğlub gildiya cəhdlərini və mövsüm xallarının dondurulmasını əhatə edir.

## Əhatə sərhədləri

- Yeni döyüşlərin təkrarında meydan hadisələr üzrə bərpa olunur. Əvvəlki versiyadan qalan döyüş qeydləri hadisə jurnalı kimi açılır.
- Vahidlər orijinal fiş və nişanlarla göstərilir. Meydanda hərəkət keçidi, zərbə, zərər və dəstənin məğlubiyyət göstəricisi var. Hərəkət, atış və zərbə səsi qoşulub.
- Fənər gecəsi yerli oyunda şəxsi irəliləyişi saxlayır. Şəbəkəli quruluşda server cari mövsümü və əvvəlki mövsümün yekun sıralamasını saxlayır.
- Şəbəkə serveri yerli TCP sınağından keçib. Açıq internetdə yerləşdirmə və iki fiziki telefon arasında sınaq aparılmayıb.

## Android ixracı

İlkin 0.1.0 emulyator yoxlaması aşağıda, son təhvilin nəticəsi isə [0.13.0 buraxılışının](#0130--döyüş-jurnalı) altında göstərilib.

Godot 4.7.2 Android debug APK-nı uğurla ixrac etdi. `apksigner verify --verbose` v2 və v3 imzalarını təsdiqlədi. APK-nın minimum SDK-sı 24, hədəf SDK-sı 36-dır. Paketdə ARM64 və x86-64 kitabxanaları və əsas oyun səhnəsi var.

Cloud kompüterində KVM mövcud deyil. Android 11 x86-64 emulyatoru proqram rejimində açıldı. Quraşdırma əmri vaxt həddinə çatsa da, Android paket meneceri `games.nova.dumanlimani` paketinin quraşdırıldığını təsdiqlədi. Tətbiqin ilk ekranına qədər açılışı təsdiqlənmədi. Oyun ekranları və təmiz profildən saxlanmış nəticəyə qayıdış Linux-dakı Godot icrasında yoxlanıldı.

### Emulyatorda təkrar açılış

İlk qrafika rejimində Android oyun prosesini və ön plandakı pəncərəni göstərdi. Godot jurnalı SwiftShader-də fragment shader üçün uniform həddinin aşıldığını bildirdi və açılış ekranı boz qaldı. ANGLE ilə təkrar başladılan Android 11 emulyatoru APK-nı və giriş fəaliyyətini tanıdı. Android System UI cavab vermədiyi üçün həmin rejimdə də oyunun ilk səhnəsi təsdiqlənmədi. Daha aşağı OpenGL işıq limiti ilə ayrıca diaqnostik APK yığıldı. Təhvil APK-sı həmin variantla əvəz edilməyib.

## 0.2.0 · Meydanda döyüş təkrarı

- Qrafik Godot sınağı təmiz profildən ilk qələbəyə, tətbiqi yenidən açmağa və kampaniyanın sonrakı rejimlərinə qədər keçdi.
- Saxlanmış qələbədən açılan təkrar başlanğıc düzülüşünü və ilk zərbədən sonrakı canı göstərdi. Əvvəlki addıma qayıdış, ×2 avtomatik oynatma və nəticə ekranına qayıdış keçdi. Saxlanmış mükafat və profil dəyişmədi.
- Əvvəlki versiyadan qalan, meydan kadrı olmayan qeyd hadisə jurnalı kimi açıldı.
- Döyüş mühərriki, profil, növbə vaxtı və şəbəkə sınaqları keçdi.
- 0.2.0 debug APK-nın v2 və v3 imzaları yoxlandı. Android 11 x86-64 emulyatoru yeniləməni uğurla quraşdırdı.
- Yeniləmədən sonra Android paket meneceri `versionName=0.2.0` göstərdi. Açılış cəhdində Android System UI dialoqu ön planda qaldı. Oyunun ilk səhnəsi emulyatorda yenə təsdiqlənmədi.

## 0.3.0 · Kampaniya döyüşləri

Meşə, sahil, liman qalası və gildiya görüşləri fərqli dəstələr və meydan quruluşları aldı. Mayak keşikçiliyi finaldan sonra açılır. Normal kampaniya marşrutu 255 XP ilə üçüncü səviyyəyə çatır.

- Döyüş mühərriki 28 yoxlamadan keçdi. Yeni yoxlamalara fərqli relyef, sahil oxçuları və barrikadalarla toqquşmayan başlanğıc xanaları daxildir.
- Profil sınağı hər iki kampaniya sırasını, məğlubiyyətdə mükafatın verilməməsini və Mayak keşikçiliyinin final şərtini təsdiqlədi.
- Başlanğıc ordusu və təchiz edilmiş yayla hər dəyişdirilən əsas görüşdə 64 toxumla avtomatik döyüş aparıldı. Beş görüş üzrə 320 sınaq qələbə ilə bitdi. Bu sınaqda hər iki tərəf oyunun AI qərarlarından istifadə etdi.
- Şəbəkə reqressiya sınağı keçdi. Android 0.3.0 APK imzası, paket versiyası və ARM64/x86-64 kitabxanaları yoxlandı. Bu mərhələdə Android icrası yenidən sınaqdan keçirilmədi.
- Qrafik Godot sınağı ilk qələbəni, saxlanmış nəticədən davamı, hər iki kampaniya qolunu, finalı, mayakı və gildiya qəbulunu əsas oyun ekranlarından tamamladı. Sonrakı yerli rejimlər və təkrar baxış da keçdi.

## 0.4.0 · Döyüş taktikası

- Döyüş mühərrikinin 34 yoxlaması keçdi. Yeni yoxlamalar məsafə cəriməsini, faktiki cavab zərbəsinin proqnoza uyğunluğunu, oxçunun geri çəkilməsini və ardıcıl geri çəkilmənin qarşısının alınmasını əhatə edir. AI-nin zəhər sehrinə mana sərf etməsi və artıq zəhərlənmiş hədəfə təkrar sehr atmaması da yoxlandı.
- Beş kampaniya və gildiya görüşü hər biri 64 təsadüfi toxumla yenidən simulyasiya edildi. Bütün 320 simulyasiya başlanğıc ordusu və təchiz edilmiş yayla qələbə ilə bitdi. Hər iki tərəfi AI idarə edirdi.
- Profil, növbə vaxtı və şəbəkə sınaqları keçdi.
- Qrafik Godot sınağında uzun məsafəli atışın proqnozu hücumdan əvvəl göstərildi. Təmiz profil, ilk qələbə, saxlanmış oyuna qayıdış, kampaniya və digər yerli rejimlər keçdi. Sınaq sehr seçimini və iki toxunuşla hədəfin təsdiqini də icra etdi.
- Android 0.4.0 debug APK-nın imzası, versiyası və hər iki prosessor arxitekturası yoxlandı. Android-də icra bu mərhələnin sınağına daxil edilmədi.

## 0.5.0 · Kampaniya, 2v2 və mövsüm sıralaması

| Sınaq | Yoxlanan nəticə |
| --- | --- |
| Təmiz profil və iki yenidən açılış | Hər iki dəstə yerləşdirmədə köçürüldü, qanunsuz hədəf rədd edildi, səssiz döyüş bitdi. Pauzadan sonra nizəçinin mövqeyi və qalan sursat bərpa olundu. Qələbə 40 XP və 30 qızılı yalnız bir dəfə verdi. |
| Kampaniyanın hər iki sırası | Meşə və sahil ilk qol kimi ayrı icralarda oynandı. Liman qalası, Mayak keşikçiliyi, üçüncü səviyyə və gildiyaya qəbul keçdi. Qala tikintisi, qoşa alış təsdiqi və hər iki gündəlik gildiya görüşü yoxlandı. |
| Döyüş və profil | 34 mühərrik yoxlaması, hər iki profil marşrutu, pozulmuş fayldan bərpa və vaxtı bitən növbədə bir dəfə avtomatik müdafiə keçdi. |
| Şəbəkə dueli | Eyni növbəyə iki əmr, aktiv oyunçu yoxlaması, serverin zərər nəticəsi, əlaqə kəsilməsi və bərpası, köhnə reviziya üzrə hadisələr, təkrar əmr, tamaşaçı və reytinq keçdi. |
| Şəbəkə 2v2 | Dörd müştəri uyğunlaşdırıldı. Müttəfiqin dəstəsinə əmr rədd edildi. Hər oyunçu öz növbəsini oynadı. Komandan düşəndə müttəfiq davam etdi. Hər iki komandanın reytinqi yeniləndi. |
| Fənər gecəsi | Serverdə AI döyüşü, gündəlik cəhdin qoşa sorğuda qorunması, bərpa, ayrıca inkişaf, xalın bir dəfə yazılması, sıralama və vaxtı bitən mövsümün dondurulması keçdi. |

Yerli ekran görüntüləri 720×405 ölçüdə Godot-dan götürülüb. Şəbəkə ekranları 960×540 ölçüdə işləyən real TCP serverinə qoşulmuş Godot müştərilərindən götürülüb. Ekran görüntüləri ayrıca ZIP faylındadır.

Mənbə arxivi ayrıca qovluğa açıldı. Godot faylları ilk dəfə uğurla import etdi və əsas səhnəni yüklədi.

İmzalanmış Android APK-nın paket adı `games.nova.dumanlimani`, versiyası `0.5.0` və versiya kodu `5`-dir. `apksigner` v2 və v3 imzalarını təsdiqləyib. Paket ARM64 və x86-64 kitabxanalarını daşıyır.

Android 11 x86-64 emulyatorunda təhvil APK-sının SHA-256 dəyəri quruluş faylı ilə tutuşduruldu. Paket meneceri quraşdırmanı və `0.5.0` versiyasını təsdiqlədi. KVM-siz emulyator Mesa llvmpipe ilə işlədi. Açılışda Android System UI dialoqu bağlandıqdan sonra Duman Limanının qəhrəman yaratma ekranı üfüqi 960×540 ölçüdə göründü. Android toxunuşları ilə qəhrəman yaradıldı, ordu 3+5 bölündü, yenidən birləşdirildi və xəritə açıldı. Android görüntüləri `android-` ilə başlayır. Fiziki telefon sınağı aparılmayıb.

## 0.5.1 · Android geri düyməsi

0.5.0 emulyator sınağında geri düyməsi aktiv döyüşdə Android-in ana ekranına çıxırdı. 0.5.1-də Godot-un avtomatik çıxış ayarı söndürüldü. UI sınağı geri bildirişindən sonra pauzanın açılmasını və sonrakı prosesdə döyüşün bərpasını yoxladı. İmzalanmış `0.5.1` APK-sı, versiya kodu `6`, Android 11 emulyatoruna quraşdırıldı. Oyun dördüncü növbədə açıldı. İrəli çəkilmiş nizəçi, oxçunun qalan beş atışı və rəqibin mövqeyi bərpa olundu.

Android-in geri düyməsi yenidən sınaqdan keçirildi. Bu dəfə tətbiq ön planda qaldı və döyüşdə **Pauza** açıldı. Ekran görüntüsü `android-back-pause.png` faylındadır.

Pauzadan sonra Köhnə keçid döyüşü Android toxunuşları ilə qələbə ilə tamamlandı. Nəticə ekranında 40 XP, 30 qızıl və itkisiz döyüş göstərildi. Tətbiq bağlanıb yenidən açıldıqdan sonra həmin nəticə ekranı açıldı. Saxlanmış profildə 40 XP, 30 qızıl, bir yay, 8 nizəçi, 4 oxçu və bir döyüş qeydi vardı. Görüntülər `android-victory.png` və `android-restored-result.png` fayllarındadır.

## 0.6.0 · Şəbəkə döyüşünün idarəetməsi

- Yerli serverlə duel, dörd müştərili 2v2 və reytinqli Fənər gecəsinin yeni ekranları açıldı. Aktiv dəstə, say, HP, komanda rəngi və icazəli xanalar görünür. Növbə vaxtı paneldə azalır.
- Duel sınağında hədəf seçimi zərəri, məsafəni və sursat xərcini göstərdi. Təsdiq düyməsinin iki dəfə çağırılması serverdə yalnız bir atış və bir yeni reviziya yaratdı. Gözləyən müştərinin xanaları deaktiv qaldı və hər iki müştəri eyni vəziyyəti aldı.
- 34 mühərrik yoxlaması, profil, növbə vaxtı, mövsüm, şəbəkə protokolu və yerli UI sınaqları təkrar keçdi. Şəbəkə UI sınağını `sh tests/run_network_ui.sh` əmri ilə təkrarlamaq olar.
- ARM64 və x86-64 üçün imzalanmış `0.6.0` APK-sı Android 11 emulyatoruna quraşdırıldı. Android-də əvvəlki nəticə 40 XP və 30 qızılla açıldı. Xəritəyə qayıdış və şəbəkə lobbisinə giriş toxunuşla yoxlandı.
- Emulyatorun sınaq şəbəkəsində yerli serverə müvəqqəti marşrut quruldu. Android müştərisi serverə qoşuldu, mövsüm məlumatını aldı və Fənər gecəsi döyüşünə girdi. Hədəf və təsdiq toxunuşlarından sonra oyun irəlilədi və rəqibin sehri jurnalda göründü. Görüntülər `android-online-season.png`, `android-online-battle.png` və `android-online-turn.png` fayllarındadır.

## 0.7.0 · Kampaniyanın davamı

- İlk qələbədən sonra nəticə ekranı Qamış yayını təchiz etməyə və meşə ya da sahil qoluna birbaşa keçməyə imkan verir. Kampaniya tövsiyəsi hər tamamlanan görüşdən sonra yenilənir. Xəritə tamamlanan görüşləri işarələyir, qəhrəman ekranı növbəti səviyyəyə qalan XP-ni göstərir və jurnal döyüş tarixini qeyd edir.
- Hər iki qol nəticə ekranından seçilərək ayrı sınaq icralarında oynandı. Yay təchiz ediləndə 40 XP və 30 qızıl qorundu. Seçilmiş görüş fayla yazıldı və profil yenidən açıldıqda bərpa olundu. Kilidli görüşə keçid rədd ediləndə nəticə saxlanıldı.
- Profil, 34 döyüş mühərriki yoxlaması, növbə vaxtı, reytinqli mövsüm, şəbəkə protokolu və şəbəkə UI sınaqları təkrar keçdi. Nəticədən keçidin görüntüsü `campaign-next.png` faylındadır.
- İmzalanmış `0.7.0` APK-sı Android 11 emulyatoruna yeniləmə kimi quraşdırıldı. Əvvəlki profilin 40 XP və 30 qızılı saxlanıldı. Xəritədə Köhnə keçid tamamlanmış göründü və hər iki açıq qol göstərildi. Görüntü `android-campaign-map.png` faylındadır.

## 0.8.0 · Döyüş hesabatı və təkrar baxış

- Yeni döyüş hesabatında növbə sayı, rəqibin itkisi və hər müttəfiq vahid növü üzrə sağ qalanlar göstərilir. Bölünmüş dəstələrin yekunu birləşdirilir. Heç-heçə sınağında hər iki tərəfin itkiləri hesablandı və mükafat verilmədi.
- İlk PvE qələbəsindən sonra hesabatın 40 XP və 30 qızılla birlikdə saxlanması və növbəti prosesdə yenidən açılması yoxlandı. Təkrarda ilk və son kadra keçid, addımlama və sürət dəyişməsi sınaqdan keçirildi.
- 34 döyüş mühərriki yoxlaması, profil, növbə vaxtı, mövsüm, duel, 2v2 və şəbəkə ekranı sınaqları keçdi. Hesabat görüntüsü `battle-report.png` faylındadır.
- İmzalanmış `0.8.0` APK-sı Android 11 emulyatoruna quraşdırıldı. Əvvəlki profildə 40 XP və 30 qızıl saxlanıldı. Jurnaldakı köhnə döyüş açıldı və **Son kadr** düyməsi toxunuşla təkrarı `1 / 7`-dən `7 / 7`-yə apardı. Görüntü `android-replay-last.png` faylındadır.

## 0.9.0 · Döyüş meydanında yol və hədəflər

- Hərəkət seçimi ən qısa yolu sıra ilə göstərir. Mühərrik sınağında marşrut maneəni dolandı, dolu və maneəli xanalar isə hədəf kimi rədd edildi.
- Hücum, sehr və barrikadanın öz nişanı var. Fənər gecəsi sınağında sehr rejimi hərəkət işarələrini gizlətdi və təsdiqdən sonra düşmən dəstəsində zəhər nişanı göründü. Təkrar kadrları vəziyyət məlumatını saxlayır. Qələbə, məğlubiyyət və heç-heçə qeydləri Azərbaycan dilində göstərilir.
- 37 mühərrik yoxlaması keçdi. Profil, növbə vaxtı, şəbəkə dueli, 2v2, mövsüm və şəbəkə UI sınaqları təkrar keçdi. Dörd xanalıq yolun görüntüsü `movement-route.png` faylındadır.
- İmzalanmış `0.9.0` APK-sı Android 11 emulyatoruna quraşdırıldı. Əvvəlki profil açıldı. Köhnə keçiddə oxçu atışından sonra nizəçi üçün dörd xanalıq yol toxunuşla seçildi və `1–4` işarələri meydanda göründü. Görüntü `android-movement-route.png` faylındadır.

## 0.10.0 · Liman gildiyası

- Gildiya xəritədə və qalada açılır. İkinci səviyyədə qəbul düyməsi kilidli qalır. Üçüncü səviyyədə qəbul döyüşü açılır və qələbədən sonra nəticədən gildiyaya birbaşa qayıtmaq olur.
- Hər iki kampaniya sırası, qəbul döyüşü, Gündəlik keşik və Bərə müşayiəti avtomatlaşdırılmış oyun sınağında keçildi. Bir tapşırıqda qələbə həmin gün hər iki seçimi bağladı. Profil sınağında məğlubiyyətdən sonra təkrar cəhd, oyun yenidən açılanda gündəlik nəticənin bərpası və UTC tarixi dəyişəndə hər iki seçimin açılması yoxlandı.
- 37 mühərrik yoxlaması, şəbəkə dueli, 2v2, mövsüm və şəbəkə UI sınaqları keçdi. Gildiya mərhələlərinin görüntüləri `guild-locked.png`, `guild-contracts.png` və `guild-completed.png` fayllarındadır.
- İmzalanmış `0.10.0` APK-sı Android 11 emulyatoruna quraşdırıldı. Əvvəlki döyüş saxlanmış növbədən davam etdi, qələbədən sonra xəritə və gildiya ekranı toxunuşla açıldı. Qəhrəmanın səviyyəsi 1 olduğundan qəbul düyməsi bağlı idi. Görüntü `android-guild-entry.png` faylındadır.

## 0.11.0 · Döyüşdən geri çəkilmə

- Pauzada geri çəkilmə təsdiq tələb edir. Ləğvdən sonra döyüşün saxlanmış vəziyyəti eyni qaldı. Təsdiqdən sonra ordu, XP və qızıl qorundu. Nəticə mükafatsız geri çəkilmə kimi açıldı və duel yenidən oynandı.
- Profil sınağı köhnə döyüş identifikatorunu rədd etdi. Təkrar təsdiq ikinci qeyd yaratmadı. Proses yenidən açıldıqda yeganə geri çəkilmə qeydi və onun təkrar kadrı bərpa olundu.
- Profil, 37 mühərrik yoxlaması və şəbəkə sınaqları keçdi. Təsdiq və nəticə ekranları `retreat-confirmation.png` və `retreat-result.png` fayllarındadır.
- İmzalanmış `0.11.0` APK-sı Android 11 emulyatorunda açıldı. Köhnə keçidin yerləşdirmə ekranında geri çəkilmə toxunuşla təsdiqləndi. Saxlanmış nəticə `+0 XP` və `+0 qızıl` göstərdi. Əvvəlki 80 XP, 60 qızıl və başlanğıc ordusu qorundu. Görüntü `android-retreat-result.png` faylındadır.

## 0.12.0 · Ordu sırası və dəstə göstəriciləri

- Ordu ekranı seçilmiş dəstənin portretini, ümumi canını, hücum və müdafiəsini, zərər aralığını, hərəkətini, təşəbbüsünü, atış sayını və başlanğıc mövqeyini göstərir. Sıralama düymələri siyahının sərhədlərində bağlanır.
- Oxçu birinci yuvaya köçürüldü və profil yenidən açıldıqda həmin yuvada qaldı. Döyüş qurulanda oxçu 3-cü sıraya, nizəçi 6-cı sıraya yerləşdi. Sıralama döyüşçülərin sayını dəyişdirmədi.
- Profil, 37 mühərrik yoxlaması, şəbəkə dueli, 2v2, mövsüm və şəbəkə UI sınaqları keçdi. Yeni ordu ekranı `army-order.png` faylındadır.
- Android 11 emulyatorunda `0.12.0` APK-sı quraşdırıldı. Nizəçi toxunuşla ikinci yuvaya köçürüldü. Köhnə keçid açıldıqda oxçu 3-cü sırada, nizəçi 6-cı sırada göründü və profil eyni düzülüşü saxladı. Görüntülər `android-army-order.png` və `android-army-deployment.png` fayllarındadır.

## 0.13.0 · Döyüş jurnalı

- Jurnal hər səhifədə altı döyüş göstərir. Nəticə filtri qələbə, məğlubiyyət, heç-heçə və geri çəkilməni seçməyə imkan verir. Seçilmiş qeyddə tarix, mükafat, itki və təkrar düyməsi görünür.
- Hər iki kampaniya sınağında köhnə qeydlərə səhifə ilə keçid, boş filtr, geri çəkilmənin ayrıca göstərilməsi və təkrardan sonra eyni seçimin bərpası yoxlandı. Profil, 37 mühərrik yoxlaması və şəbəkə sınaqları da keçdi.
- ARM64 və x86-64 kitabxanaları olan `0.13.0` təhvil APK-sının imzası yoxlandı. Emulyatorda yaddaş çatmadığına görə eyni mənbədən ayrıca x86-64 sınaq APK-sı yığılıb quraşdırıldı. Əvvəlki profil və döyüş qeydləri açıldı. Geri çəkilmə qeydi toxunuşla seçildi və sıfır mükafat göründü. Görüntü `android-journal-detail.png` faylındadır.

### PDF üzrə yekun təkrar sınaq

| PDF səhifələri | Yoxlanan qəbul axını | Nəticə |
| --- | --- | --- |
| 3–4 | Təmiz qəhrəman, başlanğıc ordu, iki dəstənin yerləşdirilməsi, qanunsuz hədəf, Android geri bildirişi, ilk ov və mükafat | Keçdi |
| 5–6 | Növbənin bərpası, pozulmuş yazıdan bərpa, ordu həddi, bölmə və birləşmə, yay bonusu və qala xərci | Keçdi |
| 7–9 | Təşəbbüs, məsafə və yol, sursat və cavab zərbəsi, zəhərlə ölüm, sabit nəticə, heç-heçə və dəyişən təkrar sürəti | 37 mühərrik yoxlaması və UI sınağı keçdi |
| 10–11 | Meşə və sahil ilk qol kimi ayrı icralarda, hər iki final, qala, üçüncü səviyyə, gildiya, gündəlik görüşlər və qoşa alış | Keçdi |
| 12 | Duel, 2v2, dalğa müdafiəsi, Fənər gecəsi və mövsümün dondurulması | Yerli və şəbəkə sınaqları keçdi |
| 13 | Eyni növbədə iki müştəri, qoşa əmr, köhnə reviziya, yenidən qoşulma, tamaşaçı, vaxtı bitən növbə və reytinq | TCP inteqrasiyası və iki müştərili şəbəkə UI sınağı keçdi |
| 14 | Səssiz döyüş, hədəf formaları, dəstə sayı, can zolağı, növbə və təkrar göstəriciləri | Keçdi |

Hər iki təmiz UI icrası ilk ovdan sonra tətbiqi nəticə ekranında yenidən açdı. 40 XP və 30 qızıl bir dəfə yazıldı və növbəti oyun nöqtələri açıq qaldı. Tam APK üçün `apksigner` v2 və v3 imzalarını təsdiqlədi.

Mənbə ZIP-i təmiz qovluqda açıldı. Godot 4.7.2 resursları import etdi və əsas səhnəni işə saldı. Köhnə Android emulyatorunda uğursuz paket yeniləməsindən sonra saxlanmış profil 80 XP, 60 qızıl, 4 oxçu və 8 nizəçi ilə oxundu. Dörd jurnal qeydi yerində idi.

Sonrakı quraşdırmada köhnə emulyatordakı oyun məlumatının ayrıca surəti yoxlanıldı və əvvəlki APK saxlanmış məlumat qorunmaqla çıxarıldı. Android 11 qablaşdırma xidməti ARM64 və x86-64 kitabxanalarını daşıyan təhvil APK-sını quraşdırdı və `0.13.0` versiyasını təsdiqlədi. Quraşdırmadan sonra profilin məzmunu ehtiyat surətlə eynidir. Eyni təhvil faylı ayrıca, oyun profili olmayan Android 11 emulyatoruna da uğurla quraşdırıldı. Hər iki cihazda ötürülən faylın SHA-256 dəyəri təhvil APK-sı ilə tutuşduruldu.

Əsas Android 11 emulyatorunda quraşdırılmış `base.apk` faylının SHA-256 dəyəri təhvil faylı ilə eyni idi. Oyun üfüqi 960×540 ekranda açıldı və saxlanmış jurnalı göstərdi. Qələbə qeydi toxunuşla açıldı. Detal 40 XP, 30 qızıl, altı növbə və sıfır müttəfiq itkisi göstərdi. Kadrlar `android-published-0130-journal.png` və `android-published-0130-victory.png` fayllarındadır. Ayrıca təmiz emulyatorda Android System UI cavab vermədiyi üçün ilk qələbəyədək yol həmin cihazda təsdiqlənmədi. Bu yol 0.13.0 səhnəsinin hər iki avtomatlaşdırılmış təmiz sınağında keçdi. Fiziki Android cihazı və açıq internetdə yerləşdirilmiş server bu təkrar sınaqda istifadə olunmayıb.

### İmzalı APK-da boş profildən ilk PvE qələbəsi

Əsas Android 11 emulyatorunda əvvəlki profil və ehtiyat nüsxə müvəqqəti olaraq ayrıca qovluğa köçürüldü. Eyni imzalı APK boş profillə qəhrəman yaratma ekranına açıldı. Yeni qəhrəman 0 XP, 0 qızıl, 8 nizəçi və 4 oxçu ilə başladı. Ordu təsdiqləndi, Köhnə keçid seçildi, hər iki dəstə toxunuşla yerləşdirildi və döyüş beş növbədə itkisiz bitdi. Qələbə 40 XP, 30 qızıl və bir tarixçə qeydi verdi. Meşə və sahil seçimləri nəticə ekranında açıldı.

Oyun prosesi bağlanıb yenidən başladıldı. Saxlanmış qələbə ekranda açıldı, xəzinədə 30 qızıl, qəhrəmanda 40 XP və tarixçədə bir döyüş qaldı. Yenidən açılışdan əvvəl və sonra saxlanmış JSON və onun daxili SHA-256 dəyəri eyni idi. Quraşdırılmış APK-nın SHA-256 dəyəri təhvil faylı ilə də tutuşduruldu. Sınaq bitəndə emulyatorun əvvəlki profili və ehtiyat nüsxəsi yerinə qaytarılıb yoxlanıldı.

Ekran arxivində `android-first-pve-welcome.png`, `android-first-pve-army.png`, `android-first-pve-deployment.png`, `android-first-pve-victory.png` və `android-first-pve-reopened.png` var.

### Təmiz APK quraşdırması ilə son qəbul sınağı

İşlək Android 11 emulyatorunda əvvəlki tətbiq fayllarının ehtiyat surəti yoxlanıldı və fayllar ayrıca qovluğa köçürüldü. Köhnə paket məlumat qorunmaqla çıxarıldı, paket menecerində artıq görünmədiyi təsdiqləndi. İmzalı təhvil APK-sı yenidən quraşdırıldı. Quraşdırılmış faylın SHA-256 dəyəri təhvil faylı ilə eyni idi və oyun əvvəlki profilə giriş olmadan qəhrəman yaratma ekranını açdı.

Bu sınaqla yanaşı hər iki kampaniya sırası, 37 döyüş mühərriki yoxlaması, profil və ehtiyat nüsxədən bərpa, növbə vaxtı, mövsüm, duel və 2v2 şəbəkə inteqrasiyası və şəbəkə interfeysi təkrar sınaqdan keçdi.

Yeni qəhrəmanla Köhnə keçid döyüşü beş növbədə və itkisiz qazanıldı. Tətbiq bağlanıb yenidən açıldıqda qələbə ekranı bərpa olundu. Saxlanmış nəticə faylı bayt səviyyəsində eyni qaldı, tarixçəyə ikinci qeyd əlavə olunmadı və mükafat 40 XP və 30 qızıl olaraq qaldı. Testdən sonra əvvəlki profil və ehtiyat nüsxə bərpa olunub yoxlanıldı.

Bu quruluşun sübut görüntüləri ekran arxivində `android-clean-install-` adı ilə başlayır. Qələbəni bərpadan sonra göstərən kadr `android-clean-install-reopened.png` faylıdır.

## 0.14.0 · PDF auditi üzrə düzəlişlər

- Dalğa müdafiəsində limitə çatanda qalan dalğalar varsa nəticə heç-heçədir. AI əvvəl məğlub edə biləcəyi hədəfi, sonra mümkün ən böyük zərəri seçir. Mayak keşikçiliyi 60 XP və 45 qızıl verir.
- Əl, zireh və nişan yuvaları ayrı işləyir. Köhnə profilin silahı oxunur, yeni yuvalar isə yenidən açılışdan sonra bərpa olunur. Geyilmiş zirehi satanda yalnız zireh yuvası boşalır.
- Altı vahidin sakit, hərəkət, hücum, zədə və məğlubiyyət animasiyası tipə görə dəyişir. Ox səsi ilə dəymə səsi ayrı çalınır. Cavab zərbəsi öz səsini yaradır. Təkrar baxışın sürəti animasiyaya da tətbiq olunur.
- Mayak kubokunun üç AI döyüşü, çağırışları fərqli iki fraksiya, iki istedad, mərhələlər üzrə gələn kampaniya məktubları və iki atışlı mancanaq əlavə edildi.
- 40 mühərrik yoxlaması, profilin bərpası, hər iki kampaniya sırası, kubokun üç döyüşü, şəbəkə dueli, 2v2, mövsüm və şəbəkə interfeysi keçdi. 720×405 ölçüdə də bütün qrafik oyun sınağı keçdi. Sübut kadrları `equipment-slots.png`, `faction-talents.png`, `harbor-mail.png` və `beacon-cup-complete.png` fayllarındadır.
- APK v2 və v3 imza yoxlamalarından keçdi. Android 11 x86-64 emulyatorunda quraşdırılmış APK-nın SHA-256 dəyəri təhvil faylı ilə eyni idi. Əvvəlki 0.13.0 profili açıldı. Qəhrəman ekranında üç yuva göründü və Liman poçtu toxunuşla açıldı. Kadrlar `android-014-hero.png` və `android-014-mail.png` fayllarındadır. Fiziki ARM64 telefon və iki fiziki telefon arasında şəbəkə sınağı aparılmayıb.

## 0.15.0 · Döyüş idarəsi və təchizatın dözümlülüyü

Göndərilən XAPK iş mühitinin 32 MiB ötürmə həddini aşdı. Müqayisədə PDF-in S3 səhifəsindəki təchizat aşınması və S45 səhifəsindəki avtomatik idarədən əl ilə idarəyə keçid istifadə olundu.

- Yerli döyüşdə avtomatik idarə qoşulub söndürülə bilir. Pauza gözləyən avtomatik əmri dayandırır. Tətbiq yenidən açılanda oyunçu idarəsi əl ilə başlayır.
- Döyüşdən sonra istifadə edilmiş hər əşyadan bir dözümlülük xalı çıxılır. Eyni döyüş nəticəsi yenidən yazılanda aşınma təkrarlanmır. Eyni tipli əşyaların vəziyyəti ayrıca saxlanılır. Sıfır dözümlülük bonusu söndürür, çantadan təmir isə qızıl qarşılığında dözümlülüyü bərpa edir. Köhnə profil əşyaları üçün ilkin vəziyyət tam dözümlülükdür.
- PDF-in S5 və auksion bölməsində iş, resurslar və bazar daha böyük ayrıca iqtisadiyyat hissəsi kimi göstərilir. Bu mexanikalar hazırkı hissənin əhatəsindən kənardadır.
- 40 mühərrik yoxlaması, hər iki kampaniya sırası, profil, şəbəkə dueli, 2v2, mövsüm və şəbəkə interfeysi keçdi. UI sınağında pauza zamanı oyunçu AI-sının əmr vermədiyi, sonra avtomatik növbənin davam etdiyi və əl ilə idarənin qayıtdığı təsdiqləndi. Kubokun üç döyüşündən sonra iki əşya üç xal aşındı. Zirehin təmiri altı qızıl tutdu. Profil sınağı sıradan çıxmış əşyanın bonus vermədiyini və iki eyni nüsxənin ayrıca saxlandığını yoxladı.
- 720×405 ölçüdə qrafik kampaniya sınağı keçdi. Android 11 x86-64 emulyatorunda quraşdırılan 0.15.0 APK təhvil faylı ilə eyni SHA-256 dəyərini verdi. Əvvəlki profil açıldı və köhnə yay 12/12 dözümlülüklə çantada göründü.

## 0.16.0 · Liman iqtisadiyyatı

PDF-in S5 bölməsi üzrə qaladan iş və resurs ekranı ilə liman bazarına giriş əlavə edildi. Körpüdə növbə 75 saniyədə 12 qızıl verir. Ağac işi 45 saniyə, filiz işi 60 saniyə çəkir və hər biri 2 resurs verir. Anbar tikildikdən sonra yeni toplama işlərinin qazancı bir vahid artır. Yerli bazarda ağac 8 qızıla alınır və 4 qızıla satılır, filiz üçün qiymətlər 10 və 6 qızıldır. Bu müddətlər, qiymətlər və anbar xərci Duman Limanının balansına uyğun seçilib. Oyunçulararası auksion ayrıca mərhələdir.

- Profil sınaqları müddətin saxlanmasını, oyun bağlı ikən vaxtın keçməsini, qazancın yalnız bir dəfə yazılmasını, ağac və filiz balansını, bazar əməliyyatının təkrar icrasının qarşısını və anbar bonusunu yoxladı. Köhnə profildən davam və yenidən açılış keçdi.
- Hər iki təmiz kampaniya sırası ilk PvE qələbəsi, mükafat, davam və qaladan iqtisadiyyata keçid daxil olmaqla keçdi. 720×405 ölçüdə qrafik sınaqda iş növbəsi başladıldı, taymer göründü, bazarda alış və satış yoxlandı. Ekranlar `harbor-work.png`, `active-shift.png` və `harbor-market.png` fayllarındadır.
- 40 döyüş mühərriki yoxlaması, növbə vaxtı, mövsüm, duel və 2v2 şəbəkə sınaqları keçdi.
- İmzalı ARM64 və x86-64 APK v2 və v3 yoxlamalarından keçdi. Android 11 x86-64 emulyatorunda 0.15.0 profil faylı quraşdırmadan sonra ehtiyat surətlə bayt səviyyəsində eyni idi. Oyun əvvəlki qəhrəmanı göstərdi. Fiziki telefonda sınaq aparılmayıb.

- Android 11 emulyatorunda körpü növbəsi toxunuşla başladıldı. Tətbiq bağlanıb yenidən açıldıqda eyni növbə və **Qazancı al** düyməsi bərpa olundu. Düymə basıldıqdan sonra 60 qızıl 72 oldu, aktiv növbə bağlandı və jurnala bir ödəniş yazıldı. Həmin sessiyada bazar açıldı. APK-nın quraşdırılmış SHA-256 dəyəri təhvil faylı ilə eyni idi. Sınaqdan əvvəlki profil və ehtiyat nüsxəsi bərpa edildi.

## 0.17.0 · Oyunçulararası liman bazarı

PDF-in bazar bölməsi əsasında oyunçular ağac və filiz üçün sabit qiymətli elan və ya vaxtlı auksion aça bilirlər. Elanın resursu və ən yüksək təklifin qızılı hesablaşanadək serverdə saxlanır. Hər hesabın kampaniyadan ayrı başlanğıc balansı 100 qızıl, 5 ağac və 5 filizdir. Elan vermək üçün 25 qızıla bazar köşkü tikilir. Elanlar 5, 30 və 60 dəqiqəlikdir. Bu qiymətlər, müddətlər və şəbəkə balansı Duman Limanı üçün seçilib.

- Üç TCP hesabı ilə iki alıcının eyni elana göndərdiyi sifarişdən yalnız biri keçdi. Satıcının və alıcının balansı bir dəfə dəyişdi. Təkrar əmr, yanlış miqdar və müddət, öz elanını alma və başqa oyunçunun elanını ləğv etmə yoxlandı. Server yenidən başladıqdan sonra balanslar və əmrin qəbzi bərpa olundu.
- Auksion sınağında eyni oyunçu təklifini artıranda yalnız fərq tutuldu, üstələnən oyunçu qızılını geri aldı və vaxt bitəndə mal qalibə keçdi. Təklif gəlməmiş elanın resursu satıcıya qayıtdı. Server iki dəfə açıldıqdan sonra hesablaşma təkrarlanmadı. Yazma xətasında balans dəyişmədi və eyni əmr diskə yazmaq mümkün olduqda bir dəfə keçdi.
- 720×405 qrafik sınağında biri satıcı, digəri alıcı olan iki müştəri ilə köşk tikildi, elan verildi, sabit qiymətlə alış və auksion təklifi təsdiqləndi. Nəticə hər iki hesabda yoxlandı. Sübut kadrları `online-market-seller.png`, `online-market-confirm.png` və `online-market-bid.png` fayllarındadır.
- 40 döyüş mühərriki yoxlaması, profil, vaxt həddi, mövsüm, canlı duel və dörd müştərili 2v2 sınaqları keçdi. Android APK v2 və v3 imza yoxlamasından keçdi. Şəbəkə sınaqları yerli serverdə aparılıb.
- Hər iki təmiz kampaniya sırası ilk PvE qələbəsi, mükafat, yenidən açılış və yerli bazardan onlayn əlaqə ekranına keçid daxil olmaqla keçdi. Android 11 x86-64 emulyatoruna imzalı 0.17.0 quraşdırıldı və 0.16.0 profilinin dəyişmədiyi təsdiqləndi. Quraşdırılmış APK-nın SHA-256 dəyəri təhvil faylı ilə eynidir.
- Android-in ilk şəbəkə sınağında emulyatorun şlüzü `Network is unreachable` qaytardı. Təkrar sınaqda ADB üzərindən TCP 28472 portu yönləndirildi. Təhvil APK-sı yerli serverə qoşuldu və toxunuşla 11 qızıla 2 ağac aldı. Alıcının balansı 89, satıcının balansı 86 qızıl oldu. Alıcı filiz üçün 17 qızıl təklif edəndə balansı 72 qızıla düşdü və ekranda təklifin öndə olduğu göründü. Hər iki əməliyyat serverdə təsdiqləndi. Fiziki cihazlarda Wi-Fi sınağı aparılmayıb.
- Mənbə arxivi təmiz qovluğa açıldı. Godot 4.7.2 resursları import etdi və əsas səhnəni işə saldı.
- PDF-in 5-ci və 9-cu səhifələri üzrə profil sınağında döyüş hər aktivləşmədən əvvəl diskdən yenidən açıldı. Seçilən əmrlər, dəstələrin vəziyyəti, təsadüfi generator və hadisə ardıcıllığı fasiləsiz döyüşlə eyni qaldı. Son müttəfiq dəstənin öldüyü ayrıca döyüşdə məğlubiyyət yenidən açıldı, qızıl və XP verilmədi, ilk ova təkrar giriş açıq qaldı.
- Təhvil APK-sı Android 11-də boş profillə açıldı. Yeni qəhrəman 8 nizəçi və 4 oxçu ilə başladı. Hər iki dəstə toxunuşla yerləşdirildi. Köhnə keçid beş növbədə itkisiz qazanıldı və 40 XP, 30 qızıl və bir döyüş qeydi yazıldı. Tətbiq bağlanıb yenidən açıldıqda nəticə ekranı bərpa olundu. Profil faylı bayt səviyyəsində eyni idi, mükafat bir dəfə qaldı və əvvəlki profil ilə ehtiyat nüsxə sınaqdan sonra bərpa olundu. Ekran arxivində bu sınağın kadrları `android-017-clean-` adı ilə başlayır.
- Android tətbiqi yerli serverdə ikinci müştəri ilə duel açdı. Toxunuşla təsdiqlənən uzaq atış bir zərər verdi, Android oyunçusunun ox sayı altıdan beşə düşdü və serverdə bir hücum hadisəsi yazıldı. ADB yönləndirilməsini kəsib yenidən açdıqdan sonra tətbiqdən eyni serverə qoşulduq. Otaq, meydan və hücum jurnalı bərpa olundu. Serverdə reviziya 1, beş ox və bir hücum hadisəsi qaldı.
- Həmin imzalı APK ilə canlı sınağın kadrları `android-017-live-market.png`, `android-017-live-purchase.png`, `android-017-live-bid.png`, `android-017-live-duel-shot.png` və `android-017-live-duel-reconnected.png` fayllarındadır.

## 0.18.0 · Personaj modelləri

- Nizəçi, oxçu, quldur, izçi, duman kölgəsi və qala mühafizi üçün Duman Limanına məxsus orijinal Blender modelləri hazırlandı. Hər modelin sakit duruş, hərəkət, hücum, zədə və məğlubiyyət animasiyası dörd kadrdan ibarətdir. Mobil versiya 2D renderləri işlədir. Blender səhnəsi və şəkilləri yenidən yaradan skript mənbə arxivinə daxildir.
- Altı portret və 120 animasiya kadrı sınaqdan keçdi. Kadrların şəffaf haşiyəsi modellərin qonşu kadra daşmadığını təsdiqlədi. Şəkil arxivində `character-roster-018.png`, `characters-018-army.png`, `characters-018-battle.png` və `characters-018-ranged.png` var.
- Hər iki kampaniya sırası başdan sona keçdi. 720×405 qrafik sınağında ordu portreti, döyüşdə dəstə sayı, HP zolağı və ox hücumu göstəricisi yoxlandı. 40 döyüş mühərriki yoxlaması, profil, şəbəkə dueli, 2v2 və bazar sınaqları da keçdi.
- Android APK-nın v2 və v3 imzaları təsdiqləndi. Paketdə ARM64 və x86-64 kitabxanaları və altı animasiya şəkli yoxlandı.
- Emulyatorun disk sahəsi çatışmazlığı müvəqqəti yaddaşdan istifadə etməklə aradan qaldırıldı. Boş Android cihazında System UI cavab vermədiyi üçün sınaq işlək Android 11 x86-64 emulyatorunun müvəqqəti surətində davam etdi. Quraşdırılmış 0.18.0 APK-nın SHA-256 dəyəri təhvil faylı ilə eyni idi.
- Oyun boş profillə açıldı. 960×540 ekranda nizəçi portreti, nizəçi və oxçu dəstələri, quldur modeli, dəstə sayı və HP zolaqları göründü. Köhnə keçiddə ilk PvE döyüşü beş növbədə, itkisiz bitdi. Mükafat 40 XP və 30 qızıl oldu. Tətbiq yenidən açıldıqda qələbə ekranı bərpa olundu, profil faylı bayt səviyyəsində eyni qaldı və tarixçədə bir döyüş qeydi saxlandı. Kadrlar ekran arxivində `android-018-clean-` adı ilə başlayır.

## 0.19.0 · Kampaniya personajları

- Rəna, Tural, Leyla, Murad və Aylin üçün orijinal Blender modelləri və portretlər hazırlandı. 15 qarşılaşma və dörd məktubun danışan personajını yoxladıq. Əvvəlki qarşılaşma mətnləri, mükafatları və keçid şərtləri məzmun müqayisəsində eyni çıxdı.
- Hər iki kampaniya ardıcıllığı keçdi. 720×405 qrafik sınağında ilk qarşılaşma, hər iki qol, qala, mayak, gildiya və Liman poçtu yoxlandı. Profil, 120 animasiya kadrı, şəbəkə dueli və bazar sınaqları da keçdi.
- İmzalı 0.19.0 APK Android 11 x86-64 emulyatoruna quraşdırıldı. Quraşdırılmış APK-nın SHA-256 dəyəri təhvil faylı ilə eyni idi. 0.18.0 profilinin və ehtiyat nüsxəsinin SHA-256 dəyərləri yeniləmə zamanı saxlandı. Əvvəlki qələbə ekrandan açıldı. Meşə qoluna toxunduqda Turalın portreti, adı və rolu göründü, 40 XP və 30 qızıl profildə qaldı. Android kadrları `android-019-saved-victory.png` və `android-019-story-forest.png` fayllarındadır.

## 0.20.0 · Kampaniya qələbələri və epiloq

- Altı kampaniya qarşılaşmasının qələbə hesabatına portretli dialoq əlavə olundu. Meşə və sahil qolları ilk bitəndə dialoq qalan əşyanı bildirir. İkinci qol bitəndə qala yolunun açıldığı görünür. Liman qalasında epiloq, mayak və gildiya nəticələrində növbəti addım göstərilir.
- Hər iki kampaniya sırası keçdi. Sınaq ilk qələbə dialoqunun yenidən açıldıqda görünməsini, qolların hər iki sırada düzgün mətni, qala epiloqunu və gildiya nəticəsini yoxladı. 720×405 qrafik sınağı, 40 mühərrik yoxlaması və profil sınağı keçdi.
- APK-nın v2 və v3 imzaları, ARM64 və x86-64 kitabxanaları və kampaniya dialoqu resursu yoxlandı.
- Android 11 x86-64 emulyatorunda 0.19.0-dan 0.20.0-a yeniləmə uğurlu oldu. Quraşdırılmış APK təhvil faylı ilə eyni SHA-256 dəyərini verdi. Profil və ehtiyat nüsxə yeniləmə zamanı bayt səviyyəsində qorundu. Oyunun saxlanmış Meşə pusqusundan davam etdik. Səkkiz növbəlik itkisiz qələbədən sonra Tural bitki açarını və sahildə qalan gəmi biletini göstərdi. Balans 100 XP və 75 qızıl oldu. Tətbiqi bağlayıb açdıqda dialoq və nəticə bərpa olundu, saxlanmış fayl eyni qaldı. Kadrlar `android-020-forest-victory.png` və `android-020-forest-reopened.png` fayllarındadır.

## 0.21.0 · Kampaniya yolu

- Kampaniya xəritəsi Köhnə keçiddən meşə və sahilə ayrılan, sonra Liman qalasında birləşən yolu göstərir. Əldə olunan açar və bilet, bağlı və bitirilmiş nöqtələr, növbəti görüş və mayakdan sonra gildiya tövsiyəsi mövcud profil məlumatından oxunur.
- Meşə və sahil başlanğıclı tam kampaniya sınaqları keçdi. Müstəqil sınaqlar ilk bağlı yolları, bir qol bitəndə qalan əşyanı, qala brifinqindəki tələbi, iki qol bitəndə qalanın açılmasını və mayakdan sonra gildiya seçimini yoxladı. Profil sınağı və 40 döyüş mühərriki yoxlaması keçdi. Meşə başlanğıcı 720×405 ölçüdə qrafik olaraq yoxlandı.
- İmzalı Android paketi v2 və v3 yoxlamasından keçdi. APK ARM64 və x86-64 kitabxanalarını daşıyır.
- Android 11 x86-64 emulyatorunda 0.20.0-dan 0.21.0-a yeniləmə keçdi. APK SHA-256 dəyəri təhvil faylı ilə eyni idi. Yeniləmədə profil və ehtiyat nüsxə bayt səviyyəsində qorundu. Meşə qələbəsindən xəritəyə qayıdanda bitki açarı işarələnmişdi və Sahil gözətçisi növbəti yol idi. Bağlı qalaya toxunanda gəmi bileti tələbi göründü. Android-in geri düyməsi ilə xəritəyə qayıdıb Sahil gözətçisini açdıq. Profil 100 XP, 75 qızıl və iki döyüş qeydi ilə davam etdi. Kadrlar `android-021-campaign-map.png`, `android-021-locked-castle.png` və `android-021-open-coast.png` fayllarındadır.

## 0.22.0 · Döyüş brifinqi

- Qarşılaşmaya başlamazdan əvvəl hər iki ordunun portreti, dəstə sayı, ümumi HP-si və uzaq atışı görünür. Mini xəritə başlanğıc mövqelərini, ilk iki yerləşdirmə sütununu, daimi maneələri və dağıdıla bilən barrikadaları göstərir.
- Hər iki kampaniya sırası keçdi. Sınaq brifinqin profilə döyüş yazmadığını və sonrakı yerləşdirmənin dəstələr, mövqelər, maneələr, mana və mancanaq üzrə brifinqlə eyni olduğunu yoxladı. 2v2 müttəfiqi, mövsüm ordusu, qala və dalğa müdafiəsinin barrikadaları ayrıca yoxlandı. 720×405 qrafik sınağı, 42 mühərrik yoxlaması, profil, 120 animasiya kadrı, TCP dueli və bazar sınaqları keçdi.
- Fayldan oxunan xana nömrələrinin ədəd tipi fərqinə görə bəzi maneələrin görünməməsi və yol hesablamasında keçilə bilməsi düzəldildi. JSON saxlanmasından sonra maneənin kənarından keçid və maneə üzərində yerləşdirmənin rədd edilməsi ayrıca yoxlandı.
- İmzalı APK-nın v2 və v3 imzaları, ARM64 və x86-64 kitabxanaları və brifinq xəritəsinin yığıldığı yoxlandı.
- Android 11 x86-64 emulyatorunda 0.21.0-dan yeniləmə və son APK-nın quraşdırılması keçdi. APK-nın SHA-256 dəyəri təhvil faylı ilə eyni idi. Saxlanmış Sahil gözətçisi qarşılaşması açıldı, 100 XP və 75 qızıl qaldı. Brifinqdə altı maneə göründü. **Dəstələri yerləşdir** düyməsinə toxunandan sonra hər iki ordunun dəstələri və maneələri brifinqlə eyni idi. Kadrlar `android-022-coast-briefing.png` və `android-022-coast-deployment.png` fayllarındadır.

## 0.23.0 · Döyüşdən əvvəl yerləşdirmə

- PDF-in 3–5-ci səhifələrindəki yerləşdirmə axınında dəstə həm siyahıdan, həm də meydandan seçilir. Yan panel seçilmiş dəstənin sayını, ümumi HP-sini və koordinatını göstərir. Boş xanalarla müttəfiqlərin yerini dəyişmək mümkün olan xanaların işarəsi ayrıdır.
- Göstərilən xanaları və yerləşdirmə əmrini eyni qayda yoxlayır. Qanunsuz düşmən xanasına toxunmaq seçimi və saxlanmış oyunu qoruyur. İki müttəfiq dəstənin yerini dəyişmək və onları geri qaytarmaq hər iki kampaniya sınağında yoxlandı. Qrafik sınağın kadrları `deployment-023-targets.png` və `deployment-023-swap.png` fayllarındadır.
- 44 döyüş mühərriki yoxlaması, profil, kampaniya və bərpa, 120 animasiya kadrı, TCP dueli və dörd müştərili 2v2 sınaqları keçdi. APK-da ARM64 və x86-64 kitabxanaları, v2 və v3 imzaları təsdiqləndi.
- Android 11 x86-64 emulyatorunda 0.22.0-dan 0.23.0-a yeniləmə zamanı profilin və ehtiyat nüsxənin SHA-256 dəyəri eyni qaldı. Quraşdırılmış APK-nın SHA-256 dəyəri təhvil faylı ilə eyni idi. Saxlanmış Sahil gözətçisi döyüşü yerləşdirmədə açıldı. Toxunuşla nizəçi və oxçu yerlərini dəyişdi, sonra nizəçi boş xanaya keçdi. Tətbiq bağlanıb açıldıqda düzülüş, 100 XP, 75 qızıl və iki tarixçə qeydi saxlandı. Yenidən açılışdan əvvəl və sonra profil faylları bayt səviyyəsində eyni idi. Kadrlar `android-023-` ilə başlayır.

## 0.24.0 · Döyüşdə növbə zolağı

- PDF-in 7-ci səhifəsindəki növbə zolağı cari dəstəni və mühərrikin proqnozlaşdırdığı növbəti iki gedişi göstərir. Hər xanada portret, dəstənin adı və tərəfi görünür. Cari dəstənin qızılı çərçivəsi var.
- İlk ovda oxçu nizəçidən əvvəl görünür. Atışdan sonra zolaq yeni sıraya keçir, yarımçıq döyüş açıldıqda yenidən hesablanır. Mühərrik sınağı məğlub dəstənin siyahıdan çıxmasını və növbə proqnozunun döyüş vəziyyətini dəyişməməsini təsdiqlədi.
- Hər iki kampaniya marşrutu, 46 mühərrik yoxlaması, profil və bərpa, 120 animasiya kadrı, şəbəkə interfeysi, TCP dueli və dörd müştərili 2v2 sınaqları keçdi. Meşə marşrutu 720×405 ölçüdə sınaqdan keçirildi. APK-da ARM64 və x86-64 kitabxanaları, v2 və v3 imzaları təsdiqləndi.
- Android 11 x86-64 emulyatorunda yeniləmə profilin və ehtiyat nüsxənin SHA-256 dəyərlərini qorudu. Sahil gözətçisində müttəfiq oxçu ilk oynadı. Hədəfə ilk toxunuş profilə əmr yazmadı, ikinci toxunuş bir ox sərf etdi. Rəqib gedişindən sonra zolaqda nizəçi önə keçdi. Tətbiq bağlanıb açıldıqda növbə və profil bərpa olundu. Profil faylı bayt səviyyəsində eyni idi. Android kadrları `android-024-initiative.png`, `android-024-next-initiative.png` və `android-024-reopened-initiative.png` fayllarındadır.

## 0.25.0 · Yerli Android sınaq yığımı

- **Son hücum** paneli PDF-in 8-ci səhifəsinə uyğun olaraq hücumçunu, hədəfi, zərəri və itkini göstərir. Cavab zərbəsi varsa eyni paneldə ayrıca sətirdə verilir. Panel saxlanmış döyüş hadisələrindən bərpa olunur.
- Hər iki kampaniya marşrutu və 46 mühərrik yoxlaması keçdi. İlk uzaq atışın cavab zərbəsi yaratmadığı və son hücumun yarımçıq döyüşdən bərpa olunduğu yoxlandı. 720×405 sınağında nizəçinin hücumu və duman kölgəsinin cavab zərbəsi eyni paneldə göstərildi. Kadr `combat-025-exchange.png` faylındadır.
- 0.25.0 APK-nın v2 və v3 imzaları təsdiqləndi. Paket ARM64 və x86-64 kitabxanalarını daşıyır. Android 11 emulyatorunda yeniləmə profilin və ehtiyat nüsxənin SHA-256 dəyərlərini qorudu. Sahil gözətçisi üçün saxlanmış üçüncü növbə açıldı və son ox zərbəsi paneldə göründü. Profil əvvəlki versiyanın saxlanmış faylı ilə bayt səviyyəsində eyni idi. Kadr `android-025-damage-report.png` faylındadır.

## 0.26.0 · Limanın görünüşü və personajlar

- Giriş ekranında geniş liman mənzərəsi və yığcam forma yoxlandı. 720×405 ölçüdə ordu ekranı altı Blender modelinin yeni iri planlarından istifadə edir. Bazarda Nigarın modeli və alış düymələri görünür.
- Meşə və sahil sıralı kampaniya yoxlamaları keçdi. 120 döyüş animasiyası kadrı, 46 mühərrik yoxlaması, fon səsinin dövr etməsi və ilk döyüş başlamazdan əvvəl dayanması yoxlandı. Android paketinin imzası və yeni media faylları təsdiqləndi.

## 0.27.0 · Meşə pusqusu

- Meşə brifinqində panorama və Turalın yenilənmiş portreti görünür. Dəstələri yerləşdirmək üçün düymə və mini xəritə sağ paneldədir. Döyüşdə xananın əsas rəngi meşəyə uyğun dəyişir. Brifinq, meydan və qələbə ekranı 720×405 ölçüdə çəkildi.
- Meşə küləyi brifinqdən döyüşə və nəticəyə keçir. Döyüş zamanı səsin səviyyəsi aşağı düşür. Xəritəyə qayıdanda liman səsi bərpa olunur. Sahil brifinqində liman səsi yoxlandı.
- Hər iki kampaniya sırası, 46 mühərrik yoxlaması və 120 animasiya kadrı keçdi. 0.27.0 APK-nın v2 və v3 imzaları, ARM64 və x86-64 kitabxanaları, yeni panorama, səs və portret resursları təsdiqləndi.

## 0.28.0 · Modellər və döyüş animasiyası

- Altı Blender vahidi üçün səkkiz kadrdan ibarət beş animasiya sətri ixrac edildi. 240 kadrın hər birinin dolu olduğu, eyni poza içində fərqli olduğu və şəkil sərhədlərinə daşmadığı yoxlandı.
- 960×540 döyüş sınağında ox aşağı istiqamətdə digər xanaların üstündən uçdu və zərbə yalnız hədəfə çatdıqda göründü. Yaxın hücum və cavab zərbəsi ayrı vaxtda göründü. Dəstə maneəni nişanlanmış yol üzrə dolandı. Marşrutu olmayan köhnə hərəkət qeydi də animasiya ilə açıldı.
- Hər iki kampaniya marşrutu, 46 mühərrik yoxlaması və yerli şəbəkə interfeysi sınağı keçdi. Godot 0.27.0-da da görünən sınaqdan çıxış resurs xəbərdarlığını yazdı. Android paketinin v2 və v3 imzası, ARM64 və x86-64 kitabxanaları yoxlandı. Bu yığımın döyüş animasiyaları Godot-da sınaqdan keçirildi.

## 0.29.0 · Yaxınlaş və vur

- Toxunuş sınağında ilk seçim maneənin ətrafındakı dörd xananı nömrələdi və mümkün zərəri göstərdi. Təsdiq dəstəni seçilmiş boş xanaya apardı və ilk zərbəni eyni növbədə vurdu. Cavab zərbəsi sonra göstərildi. Nəticə bir reviziya ilə saxlandı və təkrar baxışda hərəkət və hücum ayrı hadisələrdir.
- Hər iki kampaniya marşrutu və 54 mühərrik yoxlaması keçdi. Sınaqlar hərəkət həddinin sərhədini, bağlı qonşu xanaları, AI-nın eyni əmri seçməsini və oxçunun uzaq atış qaydasını yoxladı.
- Yerli TCP duelində server yaxınlaşma marşrutunu və zərbəni bir əmrdə qəbul etdi. Müştərilər və tamaşaçı eyni vəziyyəti aldı. Dörd müştərili 2v2 və şəbəkə interfeysi sınaqları keçdi. 0.29.0 APK-nın v2 və v3 imzaları və hər iki Android arxitekturası təsdiqləndi.

## Google girişi və bulud yaddaşı · yerli hazırlıq

- Mövcud profil və kampaniya sınaqları keçdi. Brauzer yığımı saxlanmış bir döyüşü hesabın ayrıca faylına tam məzmunla köçürdü. Digər hesabın və qonaq profilinin faylları ayrı qaldı. Səhifəni yeniləyəndə hesab qeydi oxundu.
- İki ayrı Chromium sessiyası ilə Firebase-in sınaq əvəzedicisində qonaq profilinin hesaba köçürülməsi, buludda yazılması və eyni hesabla yarımçıq döyüşün açılması yoxlandı. Sıxılma, böyük qeydin hissələrə bölünməsi, təkrar sorğu və köhnə reviziyanın rədd edilməsi ayrıca sınaqdan keçdi.
- Canlı Firebase layihəsi Render domenini icazəli domen kimi qaytardı və Google OAuth giriş ünvanını verdi. Firestore autentifikasiyasız yaddaş sorğusunu rədd etdi. Real Google hesabı ilə giriş və cihazlararası bulud yaddaşı ayrıca təsdiqlənməlidir.
