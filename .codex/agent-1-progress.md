# Agent nömrə 1 · Davam qeydi

- Vəziyyət · 0.24.0-da yerli döyüşdə cari dəstə və növbəti iki gediş üçün portretli növbə zolağı əlavə edildi.
- Android sınağı · Sahil gözətçisində hədəfə ilk toxunuş yalnız proqnozu açdı. Təsdiq bir ox sərf etdi. Rəqibin gedişindən sonra sıra nizəçiyə keçdi. Ekran və profil tətbiq yenidən başladıldıqda eyni vəziyyətə qayıtdı.
- Son təhvil · Duman Limanı 0.24.0. İmzalı APK, mənbə arxivi və Android kadrları hazırdır. Hər iki kampaniya sırası və 46 mühərrik yoxlaması keçdi.
- İş qaydası · Android sınaq paketlərini yerli hazırla. GitHub-a və Render üçün veb yığıma istifadəçinin ayrıca “push elə” göstərişi ilə keç.
- Yerli 0.25.0 · PDF-in 8-ci səhifəsinə uyğun **Son hücum** paneli zərəri, itkini və varsa cavab zərbəsini eyni yerdə göstərir. Məlumat saxlanmış hadisələrdən oxunur.
- Cari prioritet · Personaj modelləri və oyunun ab-havası. Fiziki telefon və onlayn server mərhələləri gözləyir.
- Yerli 0.26.0 · Girişdə geniş liman mənzərəsi və qısa forma, sahil ekranlarında dalğa səsi, orduda altı iri plan və bazarda tacir Nigarın orijinal Blender portreti.
- Yerli 0.27.0 · Meşə pusqusu öz panoraması, külək səsi və meydan palitrası ilə açılır. Turalın Blender portretinə səfər çantası və yol nişanları əlavə edildi. Qələbədən sonra limana qayıdanda sahil səsi bərpa olunur.
- Yerli 0.28.0 · Altı döyüş modelinin zireh və aksesuarları zənginləşdirildi. Beş poza üzrə 240 kadr, oxun qövs üzrə uçuşu, zərbə hissəcikləri, sıra ilə cavab zərbəsi və maneədən yayınan hərəkət əlavə olundu.
- Yerli 0.29.0 · Yaxın döyüş hədəfi hərəkət məsafəsindəki boş qonşu xanadan vurula bilir. Sınaqda marşrut, hücum və varsa cavab zərbəsi bir növbə kimi saxlanıldı. Qaydanı yerli döyüş, AI və şəbəkə serveri ortaq işlədir.
- Sübut · `TEST-RESULTS.md` və `/workspace/nova-games-output/Duman-Limani.apk`. ARM64 və x86-64 kitabxanalarını daşıyan təhvil APK-sı Android 11 emulyatoruna quraşdırıldı. Quraşdırılmış faylın SHA-256 dəyəri tutuşduruldu, oyun açıldı və jurnaldakı dörd qeyd bərpa olundu.
- Bu icra · PDF-in A–F mərhələləri üzrə hər iki UI marşrutu, 37 mühərrik yoxlaması, profil, vaxt həddi və mövsüm sınaqları, TCP və şəbəkə UI sınaqları keçdi. Mənbə arxivi ayrıca qovluqda açıldı və Godot-da işə düşdü.
- Android sınağı · Əsas Android 11 emulyatorunda imzalı APK boş profildən Köhnə keçid qələbəsinə qədər oynandı. 40 XP, 30 qızıl və bir tarixçə qeydi yazıldı. Tətbiq yenidən başladıldıqda qələbə ekranı və saxlanmış fayl bərpa olundu. Mükafat ikinci dəfə yazılmadı. Sübut görüntüləri `android-first-pve-` adı ilə ekran arxivindədir.
- Mühit qeydi · Ayrıca təmiz Android 11 emulyatoru eyni APK-nı quraşdırdı. Android System UI həmin cihazda cavab vermədi. İlk PvE sınağı əsas emulyatorda əvvəlki profil kənara çəkildikdən sonra aparıldı.
- Son qəbul sınağı · Əsas Android 11 emulyatorunda əvvəlki profil ayrı saxlanıldı, paket çıxarıldı və eyni imzalı APK yenidən quraşdırıldı. Boş profildən ilk qələbə və tətbiq yenidən açıldıqda saxlanmış nəticənin bərpası keçdi. Əvvəlki profil və ehtiyat nüsxəsi yerinə qaytarıldı. Hər iki kampaniya sırası, mühərrik, profil və şəbəkə sınaqları yenidən keçdi. Yeni sübut görüntüləri `android-clean-install-` adı ilə ekran arxivindədir.
- Audit təhvili · İmzalı 0.14.0 APK Android 11-də açıldı. Əvvəlki profil saxlanıldı. Yeni ekranlar və sınaq nəticələri təhvil arxivlərindədir. Fiziki telefonda sınaq aparılmayıb.
- 0.15.0 təhvili · Avtomatik döyüş və əl ilə idarəyə qayıdış, təchizat aşınması və qızılla təmir hər iki kampaniya sınağında keçdi. İmzalı APK Android 11 emulyatorunda əvvəlki profillə açıldı. Böyük XAPK-nın ötürülməsi mümkün olduqda paketə əsaslanan ayrıca müqayisə davam edə bilər.
- İstinad XAPK · `LordsWM+Mobile_v.+1.9.4_APKPure.xapk` ötürmə vasitəsinin 32 MiB həddini aşır və Cloud layihə qovluğunda yoxdur.
- İdarəetmə · `Agent nömrə 1 işə başla` davam edir. `Agent nömrə 1 dayan` pauza verir.

## Limitdən sonra davam

Yerli Codex App Server həmin söhbəti idarə edirsə və işlək qalırsa, layihənin kökündən aşağıdakı əmr nəzarətçini başladır. `SÖHBƏT_ID` yerinə Codex söhbətinin identifikatorunu yaz. Standart soketdən fərqli ünvan üçün `--socket` istifadə olunur.

```sh
python3 .codex/agent-1-watch.py --thread SÖHBƏT_ID --watch
```

Nəzarətçi hesabı dəqiqədə bir dəfə yoxlayır. Codex adi istifadəyə icazəni təsdiqlədikdə və söhbət boş olduqda limitə görə dayanmış eyni hədəfi aktivləşdirir. Dayandırılmış, tamamlanmış, bloklanmış və ya hədəfin öz büdcəsini bitirmiş iş öz-özünə yenidən başlamır. `Ctrl+C` nəzarətçini dayandırır. `--watch` olmadan əmr yalnız bağlantını və hazırkı vəziyyəti yoxlayır.

Hazırkı idarə olunan Cloud mühitində həmin söhbəti idarə edən yerli soket tapılmadı. Avtomatik davam qaydaları sınaq serveri ilə yoxlanıb.
