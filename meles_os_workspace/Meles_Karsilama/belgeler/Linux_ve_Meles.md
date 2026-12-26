# Linux ve Meles

## Linux'u ve Meles OS'u Anlamak İçin Kapsamlı Bir Rehber

Bu belge, bilgisayarını yeni öğrenen bir kullanıcıdan günlük işlerini Meles OS
üzerinde yürüten deneyimli bir kullanıcıya kadar herkese Linux'un ne olduğunu,
nasıl çalıştığını ve Meles OS'un bu büyük ekosistem içindeki yerini anlatmak
amacıyla hazırlanmıştır. Teknik ayrıntılara boğulmadan, ama yüzeysel de
kalmadan; hem kavramları hem de bu kavramların Meles OS'taki karşılıklarını
bulacaksınız. Sonunda Linux'un yalnızca bir "işletim sistemi" değil, aynı
zamanda paylaşıma, şeffaflığa ve kullanıcı özgürlüğüne dayanan bir yaklaşım
olduğunu göreceksiniz.

---

## 1. Linux Nedir?

En kısa tanımıyla Linux, bir bilgisayarın donanımını yöneten çekirdeğin
(kernel) ve bu çekirdeğin çevresinde toplanan özgür yazılımların oluşturduğu
bir işletim sistemi ailesidir. Günlük hayatta "Linux" dediğimizde aslında iki
ayrı şeyi birlikte kastederiz:

1. **Linux çekirdeği:** Bellek, işlemci, disk, ağ ve diğer donanımlarla konuşan
   en alt katmandır. Açılan her uygulama, kaydedilen her dosya, ekrana çizilen
   her pencere sonunda çekirdekten geçer.
2. **Bir Linux dağıtımı:** Çekirdeği; masaüstü ortamı, uygulamalar, paket
   yöneticisi, sürücüler, belgeler ve varsayılan ayarlarla birlikte kullanıma
   hazır bir bütün hâline getiren topluluk ya da şirket çalışmasıdır. Debian,
   Ubuntu, Fedora, Arch Linux ve **Meles OS** birer dağıtımdır.

Bu nedenle "Linux'u kurdum" cümlesi teknik olarak "bir Linux dağıtımı
kurdum" anlamına gelir. Meles OS da Debian tabanlı bir dağıtımdır: sağlam ve
uzun süredir sınanmış Debian altyapısını alır, üzerine kendi masaüstü
deneyimlerini, uygulama merkezlerini, kurtarma sistemini ve görsel dilini
ekler.

### İşletim Sistemi Ne İş Yapar?

Bir işletim sistemi üç temel görevi yerine getirir:

- **Donanımı yönetmek:** İşlemci çekirdeklerini, belleği, ekran kartını, ses
  kartını, diskleri, ağ bağdaştırıcılarını ve çevre birimlerini uygulamalar
  adına kullanmak.
- **Uygulamalar arasında düzen kurmak:** Hangi programın ne kadar bellek ve
  işlemci zamanı alacağını, bir uygulamanın başka bir uygulamanın dosyalarına
  erişip erişemeyeceğini, pencerelerin nasıl çizileceğini belirlemek.
- **Kullanıcıya arayüz sunmak:** Komut satırı, grafik masaüstü, dosya yöneticisi,
  ayarlar ekranı ve bildirimler gibi araçlarla bilgisayarı kullanılabilir
  kılmak.

Linux'un gücü, bu görevlerin her birinin ayrı, iyi tanımlanmış ve
değiştirilebilir parçalardan oluşmasından gelir. İstediğiniz masaüstünü, dosya
yöneticisini, terminali, tarayıcıyı ve hatta açılış ekranını seçebilirsiniz.
Meles OS, bu özgürlüğü bir arada düzenli çalışan hazır deneyimler hâline
getirmeyi amaçlar.

---

## 2. Kısa Bir Tarihçe

Linux'un kökeni 1960'ların sonunda Bell Laboratuvarları'nda geliştirilen Unix
işletim sistemine ve 1980'lerde ortaya çıkan açık kaynak hareketine dayanır.
Aşağıdaki dönüm noktaları bugünkü ekosistemi anlamak için yeterlidir:

- **1969–1970 — Unix doğuyor:** Ken Thompson ve Dennis Ritchie, küçük,
  modüler ve taşınabilir bir işletim sistemi kurdular. "Her şey bir dosyadır"
  yaklaşımı ve küçük araçların boru hatlarıyla birleştirilmesi fikri buradan
  gelir.
- **1983 — GNU Projesi:** Richard Stallman, yazılımın kullanıcılar tarafından
  incelenebilmesi, değiştirilebilmesi ve paylaşılabilmesi için özgür yazılım
  hareketini ve GNU Genel Kamu Lisansı'nı başlattı. Bugün kullandığımız
  kabuk, derleyici, çekirdek kütüphaneleri ve birçok araç temel olarak GNU
  projesinden gelir.
- **1991 — Linux çekirdeği:** Helsinki'de öğrenci olan Linus Torvalds,
  derslerinde kullandığı işletim sisteminden esinlenerek kendi çekirdeğini
  yazmaya başladı. İlk sürüm küçüktü; ancak açık kaynak lisansı sayesinde
  dünyanın her yerinden geliştiriciler katkı verdi.
- **1992 — GPL lisansı:** Linux çekirdeği GNU GPL ile lisanslanarak yazılımın
  özgür kalması güvence altına alındı. "GNU/Linux" ifadesi bu iş birliğine
  saygı gösterir.
- **1993–2000'ler — Dağıtımların yükselişi:** Debian (1993), Red Hat,
  Slackware, SUSE, Ubuntu (2004) gibi dağıtımlar Linux'u kurulabilir ve
  yönetilebilir hâle getirdi. Sunucularda, bilimsel çalışmalarda ve giderek
  masaüstlerinde kullanımı yaygınlaştı.
- **2008 ve sonrası — Mobil ve bulut:** Android telefonlardan bulut
  sunucularına, gömülü cihazlardan süper bilgisayarlara kadar Linux bugün
  dijital altyapının görünmez ama vazgeçilmez omurgasıdır.
- **Günümüz — Masaüstünde olgunluk:** Modern masaüstü ortamları, kolay
  kullanılan paket mağazaları, sürücü yönetimi ve canlı sistemler sayesinde
  Linux masaüstü artık meraklıların laboratuvarından çıkıp günlük kullanıma
  yerleşmiştir. Meles OS bu olgunluğu daha düzenli, görsel ve Türkçe
  kullanıcıya yakın bir deneyime taşıma iddiasındadır.

---

## 3. Linux Çekirdeği ve Sistemin Katmanları

Bir Linux sistemini katmanlara ayırarak düşünmek, sorun gidermeyi ve yeni
şeyler öğrenmeyi kolaylaştırır.

### 3.1 Donanım ve Çekirdek

Donanım en altta yer alır: işlemci, RAM, diskler, ekran kartı, ağ kartı, ses
aygıtları, USB cihazları. Linux çekirdeği bu donanımla doğrudan konuşur.
Sürücü denilen küçük modüller, çekirdeğin belirli bir donanımı tanımasını
sağlar. Bir ekran kartı sürücüsü, bir Wi-Fi yongası sürücüsü ya da bir dosya
sistemi sürücüsü çekirdek içinde çalışır.

Çekirdek ayrıca şu temel hizmetleri sunar:

- **Süreç yönetimi:** Programları süreç (process) olarak başlatmak, zamanlamak
  ve sonlandırmak.
- **Bellek yönetimi:** Her uygulamaya kendi bellek alanını vermek, bellek
  yetersiz kaldığında diskteki takas alanını kullanmak.
- **Dosya sistemleri:** ext4, btrfs, xfs, FAT32, NTFS gibi farklı depolama
  biçimlerini okumak ve yazmak.
- **Ağ yığını:** TCP/IP, Wi-Fi, Bluetooth, VPN ve güvenlik duvarı desteği.
- **Aygıt erişimi:** Uygulamaların donanıma doğrudan değil, çekirdeğin izin
  verdiği güvenli yollarla erişmesini sağlamak.

### 3.2 Sistem Alanı (User Space)

Çekirdeğin dışında kalan her şey "kullanıcı alanı" olarak adlandırılır:
servisler, pencere sistemi, masaüstü ortamı, uygulamalar ve kütüphaneler.
Linux'ta bu parçaların çoğu birbirinden bağımsızdır ve değiştirilebilir. Örneğin
grafik arabirimi sağlayan pencere sistemi yerine başka bir sistem, dosya
yöneticisi yerine başka bir yönetici kullanabilirsiniz.

Meles OS'ta bu katmanlar titizlikle seçilir: temel sistem Debian'dan gelir,
grafik altyapı X11/Xorg'dan, giriş ekranı LightDM/SDDM/GDM3'ten, oturumlar ise
GNOME, XFCE, KDE Plasma tabanlı Meles Aqua ve Flutbox'tan oluşur.

### 3.3 Dosya Sistemi Hiyerarşisi

Linux'ta her şey tek bir ağacın altında toplanır ve sürücüler bu ağaca
bağlanır. En sık göreceğiniz dizinler:

- `/` — Kök dizin; tüm ağacın başlangıcı.
- `/home` — Kullanıcıların kişisel dosyaları, ayarları ve masaüstü öğeleri.
- `/etc` — Sistem yapılandırma dosyaları.
- `/usr` — Kurulu programlar, kütüphaneler ve paylaşılan veriler.
- `/var` — Günlükler, önbellekler ve sürekli değişen sistem verileri.
- `/tmp` — Geçici dosyalar.
- `/dev` — Aygıt dosyaları.
- `/proc` ve `/sys` — Çekirdeğin çalışma anındaki durumunu gösteren sanal
  dizinler.

Meles OS, bu standart düzeni korumanın yanında kendi uygulama ve verilerini
`/usr/local/bin`, `/usr/local/share` ve `/etc/xdg` gibi standart yerlere
yerleştirir. Bu sayede sistem bakımı öngörülebilir olur.

### 3.4 Önyükleme Süreci

Bir bilgisayar açıldığında sırasıyla:

1. Firmware (BIOS veya UEFI) donanımı test eder ve başlatılacak ortamı seçer.
2. Önyükleyici (Meles OS'ta genellikle GRUB) çekirdeği ve başlangıç ram
   diskini (initramfs) yükler.
3. Çekirdek donanımı hazırlar ve ilk kullanıcı alanı sürecini başlatır.
4. `systemd`, sistem servislerini, grafik ekran yöneticisini ve gerekli diğer
   hizmetleri paralel biçimde başlatır.
5. Giriş ekranında kullanıcı oturum açar; masaüstü ortamı, görev çubuğu,
   duvar kağıdı ve otomatik başlangıç uygulamaları yüklenir.

Meles OS'un kurtarma sistemine bu zincirin herhangi bir halkasında sorun
çıktığında devreye girer. Görsel kurtarma menüsü, C++/Qt5 ile yazılmış tam
ekran arayüzüyle; gerektiğinde ise tty1 üzerinde çalışan metin menüsüyle
kullanıcıyı yalnız bırakmaz.

---

## 4. Özgür ve Açık Kaynak Yazılım Felsefesi

Linux'u anlamak için yalnızca teknik mimariyi değil, arkasındaki toplumsal ve
etik yaklaşımı da anlamak gerekir.

**Özgür yazılım** dört temel özgürlüğü savunur:

1. Programı istediğiniz amaç için çalıştırma özgürlüğü.
2. Programın nasıl çalıştığını inceleme ve değiştirme özgürlüğü.
3. Kopyalarını dağıtma özgürlüğü.
4. Değiştirdiğiniz sürümleri yayınlama özgürlüğü.

Bu özgürlükler, kaynak kodun herkese açık olması ve yasal bir lisansla
korunmasıyla mümkün olur. GNU Genel Kamu Lisansı (GPL) türev çalışmaların da
özgür kalmasını şart koşar; MIT veya Apache gibi lisanslar ise daha esnek
kullanım sunar.

### Bu Neden Önemli?

- **Güvenlik ve denetlenebilirlik:** Kod açık olduğunda güvenlik açıkları daha
  hızlı bulunur ve düzeltilir. Bağımsız araştırmacılar sistemin gerçekten ne
  yaptığını inceleyebilir.
- **Süreklilik:** Bir şirket ürününü bıraksa bile topluluk kodu devralabilir,
  düzeltebilir ve geliştirmeye devam edebilir.
- **Tasarruf ve erişilebilirlik:** Lisans ücreti yoktur; eski donanımlar yeni
  hayat bulabilir. Okullar, kamu kurumları ve bireyler aynı araçlardan
  yararlanabilir.
- **Yerelleştirme:** Topluluklar kendi dillerine çeviri yapabilir. Meles OS'un
  Türkçe deneyime önem vermesi bu yaklaşımın doğal bir sonucudur.

### Meles OS'un Katkı Yaklaşımı

Meles OS, Debian'ın sağlam temelini ve dünya çapında geliştirilen özgür
yazılımları kullanır; üzerine kendi araçlarını, görsel tasarımını ve kullanıcı
deneyimini ekler. Bu araçların büyük bölümü de açık biçimde geliştirilir.
Kullanıcılar hata bildirebilir, belge yazabilir, çeviri yapabilir veya kod
katkısında bulunabilir. Katkı vermek için uzman olmak gerekmez; iyi yazılmış bir
hata raporu bile geliştirme sürecini doğrudan iyileştirir.

---

## 5. Masaüstü Ortamları ve Pencere Yöneticileri

Linux'un en görünür zenginliği masaüstü seçenekleridir. Bir masaüstü ortamı,
genellikle şu parçaları bir araya getirir: pencere yöneticisi, görev çubuğu
(panel), başlat menüsü, bildirim sistemi, ayarlar uygulaması ve dosya
yöneticisi.

### 5.1 GNOME

Modern, sade ve dokunmatik dostu bir masaüstüdür. Çalışma alanları, üst çubuk
ve "Etkinlikler" görünümü ile tanınır. Meles OS'un varsayılan oturumudur.
Eklentilerle genişletilebilir; Meles OS'ta görev çubuğu ve başlat menüsü
deneyimini zenginleştiren eklentiler hazır olarak gelir.

### 5.2 XFCE

Hafif, klasik ve düşük kaynak tüketen bir masaüstüdür. XFCE oturumunda Meles OS;
tek, tam genişlikli ve koyu renkli bir alt panel kullanır. Panelde solda Meles
başlat menüsü, ortada iki şeffaf ayırıcı arasında görev listesi, sağda sistem
tepsisi ve saat bulunur. Bu düzen, pencerelerin düğmelerini dağınık biçimde
sıralamak yerine dengeli ve ortalanmış bir görünüm sunar.

### 5.3 Meles Aqua (KDE Plasma Tabanlı Oturum)

Meles Aqua, KDE Plasma tabanlı ayrı bir oturumdur. Üstte Meles menü çubuğu,
altta ortalanmış Plank dock ve KWin kompozitörünün yumuşak efektleriyle daha
gösterişli bir deneyim hedefler. GNOME'dan bağımsızdır; giriş ekranında kendi
oturum girdisiyle seçilir.

### 5.4 Flutbox (Ultra Hafif Görünüm)

Flutbox, düşük donanımlı bilgisayarlar ve en yüksek hızı isteyen kullanıcılar
için tasarlanmış yeni bir Meles OS oturumudur. Fluxbox pencere yöneticisi
üzerine kuruludur; yanında hafif bir görev çubuğu (tint2), uygulama başlatıcı
(rofi), terminal (xterm) ve masaüstü arka planı aracı (feh) gelir. Meles renk
paletiyle temalanmış bu oturum, görsel tutarlılığı korurken kaynak kullanımını
en aza indirir.

### 5.5 Farklı Oturumları Ne Zaman Seçmeli?

- **GNOME:** Modern görünüm, geniş uygulama uyumu ve varsayılan deneyim.
- **XFCE:** Klasik düzen, dengeli kaynak kullanımı.
- **Meles Aqua:** Gösterişli efektler ve dock tabanlı çalışma.
- **Flutbox:** Eski veya zayıf donanım, düşük bellek, maksimum hız.

Aynı sistemde birden fazla oturum kurulu olabilir; giriş ekranında seçim
yaparak istediğiniz zaman geçiş yapabilirsiniz.

---

## 6. Meles OS: Amaç, Tasarım ve Kimlik

Meles OS, Debian GNU/Linux tabanlı, Türkçe kullanıcı deneyimini merkeze alan
bir masaüstü dağıtımıdır. Hedefi yalnızca Linux'u kurmak değil; kurulumdan ilk
açılışa, uygulama güncellemelerinden kurtarma işlemlerine kadar uçtan uca
anlaşılır, güvenilir ve şık bir deneyim sunmaktır.

### 6.1 Temel Tasarım İlkeleri

- **Sağlam temel:** Debian'ın sınanmış paket altyapısı, güvenlik güncelleme
  mekanizması ve geniş paket deposu.
- **Türkçe önceliği:** Kurulumdan karşılama ekranına, hata mesajlarından
  kurtarma menüsüne kadar tüm metinlerin doğal ve anlaşılır Türkçe olması.
- **Görsel bütünlük:** Koyu, mor-mavi vurgulu "Titanium" paleti; tüm
  uygulamalarda tutarlı ikon, rozet ve tipografi kullanımı.
- **Hafiflik ve performans:** Gereksiz servislerden kaçınmak; düşük donanım
  için Flutbox gibi alternatifler sunmak.
- **Kullanıcı kontrolü:** Uygulamaları istediğiniz gibi ekleyip çıkarabilmek;
  ayarları anlaşılır arayüzlerle değiştirebilmek.
- **Güvenli kurtarma:** Hata durumunda sistemi çalışır tutan, veri kaybını
  önlemeye odaklanan yerleşik kurtarma araçları.

### 6.2 Meles OS'un Yapı Taşları

- **Meles Kurulum:** Canlı ISO üzerinden gerçek diske kurulum yapabilen,
  adım adım ilerleyen grafik kurulum aracı. Dil, saat dilimi, klavye, disk,
  kullanıcı, masaüstü seçimi, sürücüler ve ek uygulamalar gibi adımları
  içerir.
- **Meles Karşılama:** İlk açılışta kullanıcıyı karşılayan; belgeler, sistem
  turu, ince ayar, araçlar ve topluluk bağlantılarını tek yerde toplayan
  merkez. PyQt5 tabanlı modern arayüzü ve gerektiğinde YAD tabanlı yedek
  arayüzü vardır.
- **Meles Merkez:** Kurulu Meles uygulamalarını ve diğer uygulamaları arayıp
  başlatmayı sağlayan uygulama başlatıcı. Her uygulama için tutarlı renkli
  rozetler kullanır; tema ikonları eksik olsa bile arayüz bozulmaz.
- **Meles Güncelleme Merkezi:** Yalnızca Meles uygulama dosyalarını GitHub
  üzerinden denetler ve günceller. Çekirdek değişiklikleri bu araç kapsamında
  değildir; çekirdek güncellemeleri için baştan kurulum gerekir. Bu ayrım,
  güncellemenin güvenli ve öngörülebilir kalmasını sağlar.
- **Meles İnce Ayar:** Panel, tema, simge, yazı tipi, pencere düğmeleri, saat,
  güç ve diğer masaüstü ayarlarını tek arayüzden yönetir. Ayarları
  uygulamadan önce yedek almanıza imkân verir.
- **Meles Sistem Turu:** Yeni kullanıcılara masaüstünü, kısayolları ve Meles
  uygulamalarını adım adım tanıtan görsel tur.
- **Meles Sürücü Kurucu:** Ekran kartı ve diğer donanım sürücülerini kurmak
  için kolay bir arayüz sunar.
- **Meles Görev Yöneticisi:** Çalışan süreçleri ve kaynak kullanımını izler;
  sistemdeki tek görev yöneticisi girdisi olarak düzenlenmiştir.
- **Meles Kurtarma:** Hata ekranı (BSOD benzeri), görsel kurtarma menüsü ve
  metin tabanlı kurtarma menüsünden oluşan yerleşik kurtarma sistemi.

---

## 7. Uygulama Ekosistemi ve Günlük Kullanım

Meles OS'ta günlük işler için gereken temel araçlar hazır gelir. Dosya
yönetimi için Thunar veya Nautilus, metin yazmak için Mousepad, ofis işleri
için LibreOffice ya da OnlyOffice, tarayıcı için Firefox, görüntü ve ekran
alıntısı için Ristretto ve Meles Ekran Alıntısı gibi seçenekler bulunur.
Ek yazılımlar kurulum sırasında ya da sonradan paket araçlarıyla eklenebilir.

### 7.1 Paket Yönetimi Mantığı

Dağıtımlarda yazılım kurmak, kaynak koddan derleme karmaşasına girmeden
"paket" denilen hazır dosyalarla yapılır. Meles OS'ta başlıca iki yol vardır:

1. **APT / Synaptic / Meles Hızlı Yükleyici:** Debian depolarından klasik
   paket kurulumu. Sistem kütüphaneleriyle uyumlu, otomatik bağımlılık
   çözümü sunar.
2. **Flatpak:** Uygulamayı sistemden daha bağımsız, kendi çalışma zamanıyla
   çalıştırır. Özellikle güncel sürümü Debian deposunda olmayan uygulamalar
   için uygundur.

Kurulum aracındaki "Ek Yazılım" adımında 10 kategoride 39'dan fazla seçenek
sunulur; bunların hiçbiri varsayılan olarak işaretli değildir. Buna karşılık
Meles'e özgü 20 uygulama varsayılan olarak işaretlidir ve kurulum sonrası
sistemde hazır hâlde bekler. Meles Güncelleme Merkezi ise zorunlu uygulama
olarak her zaman kurulur ve kaldırılamaz; böylece sistem güncellemeleri
unutulmaz.

### 7.2 Meles Güncelleme Merkezi'nin Felsefesi

Meles OS'ta çekirdek (kernel) güncellemeleri ile uygulama güncellemeleri
bilinçli biçimde ayrılmıştır. Uygulama güncellemeleri Meles Güncelleme Merkezi
tarafından GitHub deposundan güvenli bir dosya eşlemesiyle alınır; sürüm
numarası mevcut kurulu sürümden daha yeni ise uygulama dosyaları indirilip
yerine konur ve derleme adımları gerektiğinde yeniden uygulanır. Çekirdek
değişiklikleri, donanım uyumluluğu ve önyükleme bütünlüğü nedeniyle bu
merkezin dışında tutulur ve yeni bir temiz kurulum gerektirir.

Bu tasarımın yararı şudur: güncelleme sırasında sisteminizin açılışını riske
atacak alt seviye değişiklikler yapılmaz; uygulamalar ise hızlı ve güvenli
biçimde güncel tutulur. Güncelleme Merkezi ayrıca masaüstünde kısayol olarak
bulunur ve Meles Merkez'den de açılabilir.

---

## 8. Kurulum ve Kişiselleştirme

Meles OS kurulumu, canlı ISO'dan başlatılan grafik bir sihirbazla yürütülür.
Kurulum öncesinde sistem yalnızca geçici olarak bellekten çalışır; diske hiçbir
şey yazılmaz. Kurulum adımlarının temel başlıkları şöyledir:

1. **Dil ve bölge:** 20 farklı dil; buna uygun yerel ayarlar.
2. **Klavye:** 26 klavye düzeni seçeneği.
3. **Saat dilimi:** 37 şehir arasından seçim.
4. **Disk ve bölümleme:** Hedef disk, bölümler, dosya sistemi biçimi.
5. **Kullanıcı:** Kullanıcı adı, parola ve bilgisayar adı.
6. **Masaüstü ortamı:** GNOME (varsayılan), XFCE, Meles Aqua ve Flutbox.
7. **Sürücüler:** Ekran kartı ve ağ sürücülerinin otomatik kurulumu.
8. **Ek yazılımlar:** 10 kategoride isteğe bağlı paketler ve Meles uygulamaları.
9. **Özet ve onay:** Seçimlerin gözden geçirilmesi.
10. **Kurulum:** İlerleme ekranı ve gerçek diske yazma işlemi.

Kurulum sonrasında gereksiz eski kısayollar temizlenir; Meles Merkez ve
kurtarma testi gibi yararlı kısayollar masaüstünde kalır. Meles Güncelleme
Merkezi kısayolu da masaüstünde hazır bulunur.

### 8.1 İlk Açılış ve Meles Karşılama

Kurulumdan sonraki ilk oturumda Meles Karşılama ekranı açılır. Bu ekranda:

- Meles OS'un ne olduğunu anlatan belge,
- Linux ve Meles'i anlatan bu kapsamlı belge,
- Kullanım kılavuzu ve katkı rehberi,
- Sistem turu, ince ayar ve araçlar merkezi,
- Topluluk ve güncelleme bağlantıları

yer alır. Karşılama ekranı yalnızca ilk oturumda kendiliğinden açılır; daha
sonra istediğiniz zaman uygulama menüsünden "Meles Karşılama" ile
açabilirsiniz.

---

## 9. Güvenlik, Gizlilik ve Doğru Kullanım Alışkanlıkları

Linux'un güvenli olması sihirli bir özellik değil, tasarım ve kullanım
alışkanlıklarının birleşimidir.

- **Yetki ayrımı:** Günlük işlerinizi normal kullanıcı hesabıyla yapın. Yönetici
  yetkisi gerektiren işlemler için `sudo` yalnızca o komut süresince genişletilmiş
  yetki verir. Tarayıcı veya ofis uygulaması gibi programları root olarak
  çalıştırmayın.
- **Güncellemeleri takip edin:** Meles Güncelleme Merkezi'ni düzenli açın;
  güvenlik açıkları kapatıldığında uygulamalarınız güncel kalsın. Çekirdek
  gerektiren değişiklikler için sürüm notlarını okuyun.
- **Güvenilir kaynaklar:** Paketleri dağıtımın depolarından veya resmî
  kaynaklardan kurun; bilinmeyen kaynaklardan indirilen betikleri çalıştırmayın.
- **Güçlü parolalar:** Kullanıcı parolanız en az 12 karakter uzunluğunda, tahmin
  edilmesi güç ve başka hesaplarda kullanılmamış olmalıdır.
- **Yedekleme:** Her sistemde donanım arızası veya kullanıcı hatası olabilir.
  Meles Yedekleme veya benzeri bir araçla kişisel dosyalarınızı düzenli yedekleyin.
- **Gizlilik:** Mümkünse tarayıcı izleyicilerini engelleyin, gereksiz konum ve
  mikrofon izinlerini kapatın. Açık kaynak araçlar, verinizin nereye gittiğini
  denetlemenizi kolaylaştırır.

---

## 10. Meles Kurtarma Sistemi

Bir işletim sisteminde hata her zaman beklenmedik biçimde gelir. Meles OS bu
duruma hazırlıklıdır. Kurtarma sistemi birkaç katmandan oluşur:

1. **Hata algılama:** Önyükleme sırasında kritik bir sorun saptanırsa sistem,
   hata mesajı ve kod içeren mor-mavi bir BSOD benzeri ekran gösterir.
2. **Görsel kurtarma menüsü:** C++/Qt5 ile yazılmış, tam ekran, mor temalı ve
   fareyle kullanılabilen menü. Ana kartlar:
   - Sistem Onarımı: paket, initramfs ve GRUB onarımı.
   - Veri Yedekleme: kullanıcı dosyalarını güvenli bir konuma kopyalama.
   - Diskler ve Bölümler: disk, bölüm ve bağlama noktası inceleme.
   - Hata Tespiti: günlükler, servisler ve disk sağlığı.
   - GRUB Ayarları: açılış süresi, varsayılan girdi, önyükleyici onarımı.
   - Kurtarma Ayarları: hata mesajı, görsel/metin menü tercihi ve otomatik
     yönlendirme.
   - Terminal: kök yetkili komut satırı açma.
3. **Metin kurtarma menüsü:** Grafik ortam başlatılamadığında tty1 üzerinde
   çalışan menü. Aynı işlemleri klavyeyle yürütür; root terminale geçme, GRUB
   ayarları, kapatma ve yeniden başlatma gibi seçenekleri sunar.

Kurtarma ortamında yapılan her işlem kullanıcıya açık biçimde raporlanır ve
mümkün olan her yerde önce güvenli, salt okunur inceleme yapılır. Sistem
onarımı veya veri yedekleme gibi önemli adımlar kullanıcı onayı olmadan
başlatılmaz.

### 10.1 Kurtarma Menüsüne Nasıl Girilir?

- Açılışta belirli bir tuşa basarak veya GRUB menüsündeki kurtarma girdisini
  seçerek.
- Kritik bir hata algılandığında sistem otomatik olarak.
- Kurulu sistemde `meles-kurtarma-test` aracını çalıştırarak (kaydedilmemiş
  işlerinizi kapatın).

**Önemli uyarı:** Kurtarma işlemi sırasında diskinize yazma yapılabilir.
Mümkünse önemli dosyalarınızı önce başka bir ortama yedekleyin ve işlemleri
dikkatle takip edin.

---

## 11. Düşük Donanımda Linux ve Flutbox

Linux, eski bilgisayarları yeniden kullanılabilir hâle getirme konusunda çok
güçlüdür. Bunun nedeni yalnızca çekirdeğin hafifliği değil, istediğiniz kadar
az bileşenli bir masaüstü seçebilmenizdir. Ağır bir masaüstü ortamı bol RAM ve
güçlü bir ekran kartı isterken, hafif bir pencere yöneticisi çok daha az
kaynakla akıcı bir deneyim sunabilir.

Flutbox bu fikrin Meles OS'taki somut karşılığıdır:

- **Fluxbox:** Çok hafif bir X11 pencere yöneticisi. Pencereleri çerçeveler,
  klavyeyle hızlı çalışma ve düşük bellek kullanımı sağlar.
- **tint2:** Alt kenarda ince, şık ve Meles renkleriyle uyumlu bir görev
  çubuğu. Açık pencereleri, çalışma alanlarını ve saati gösterir.
- **rofi:** Klavyeyle açılan hızlı uygulama başlatıcı. Uygulamaları yazmaya
  başladığınız anda süzer.
- **xterm:** Klasik, hızlı ve güvenilir terminal.
- **feh:** Masaüstü arka planını görüntüler ve ayarlar.

Bu bileşenler, Meles'in koyu arka plan, mor-mavi vurgu ve sade tipografi
diline göre temalanır. Flutbox oturumu giriş ekranında ayrı bir seçenek olarak
görünür ve kurulum sırasında da seçilebilir. Özellikle 2 GB veya daha az
belleğe sahip sistemlerde, ya da yalnızca okuma, yazma ve internet gibi temel
işler için eski bir dizüstü bilgisayarı canlandırmak istiyorsanız iyi bir
tercihtir.

---

## 12. Yeni Başlayanlar İçin Linux Alıştırmaları

Meles OS'ta terminal ilk başta korkutucu görünebilir; ancak birkaç temel
komut, günlük sorunların çoğunu anlamanızı sağlar. Terminali açmak için
uygulama menüsünden "Terminal"i seçin veya `Ctrl+Alt+T` kısayolunu kullanın.

Güvenle deneyebileceğiniz komutlar:

```bash
# Nerede olduğunuzu ve ev dizinindekileri gösterir
pwd
ls -la

# Sistem bilgisi
uname -a
cat /etc/os-release

# Disk kullanımı
df -h
lsblk

# Bellek kullanımı
free -h

# Paket güncelleme (yalnızca güncellemeleri listeler / kurar)
sudo apt update
sudo apt upgrade

# Meles uygulama güncelleme merkezini açma
meles-os-guncelleme

# Yardım
man ls
```

Komutların ne yaptığını bilmiyorsanız önce `man` sayfasını okumak veya
komutun sonuna `--help` eklemek iyi bir alışkanlıktır. `sudo` gerektiren
işlemlerde parolanızı yazarken ekranda karakter görünmez; bu normaldir.

### 12.1 Dosya Sistemi ve İzinler

Linux'ta her dosyanın sahibi, grubu ve izinleri vardır. `ls -l` çıktısındaki
`rwx` harfleri okuma (r), yazma (w) ve çalıştırma (x) izinlerini gösterir.
Ev dizininizdeki dosyalar için genellikle ek yetki gerekmez; sistem genelindeki
alanlar için `sudo` kullanılır. Bu ayrım, yanlışlıkla sistem dosyalarını
bozmanızı engeller.

### 12.2 Paket Kurma ve Kaldırma

```bash
# Tek bir paket kurma
sudo apt install paket_adi

# Paket kaldırma
sudo apt remove paket_adi

# Flatpak uygulamaları
flatpak install flathub org.ornek.Uygulama
flatpak list
```

Meles OS'un kendi uygulamalarını Meles Merkez'den veya Meles Karşılama
ekranından açabilir; Meles Güncelleme Merkezi ile güncelleyebilirsiniz.

---

## 13. Sık Sorulan Sorular

**Linux virüs bulaştırmaz mı?**
Linux'ta zararlı yazılımların yayılması diğer sistemlere göre çok daha
zordur; ancak imkânsız değildir. Yetki ayrımı, güncel yazılım ve güvenilir
kaynaklardan kurulum en etkili savunmadır. Tarayıcı eklentileri veya bilinmeyen
betikler de risk oluşturabilir.

**Komut satırı kullanmak zorunda mıyım?**
Hayır. Meles OS'ta günlük işlerin neredeyse tamamı grafik arayüzden
yapılabilir. Ancak sorun giderme ve daha derin kontrol için birkaç temel komut
öğrenmek faydalıdır.

**Güncelleme Merkezi neden çekirdeği güncellemiyor?**
Çekirdek, önyükleme ve donanım uyumluluğunu doğrudan etkilediği için daha
kapsamlı test ve kurulum süreci gerektirir. Meles Güncelleme Merkezi yalnızca
uygulama dosyalarını günceller; çekirdek değişiklikleri için baştan kurulum
gerekir.

**Kurulumdan sonra verilerim nerede?**
Kişisel dosyalarınız `/home/kullanici_adiniz` altında bulunur. Masaüstü
klasörü, Belgeler, İndirilenler gibi standart dizinler buradadır.

**Bir şeyi bozarsam ne yapmalıyım?**
Önce sakin olun. Meles Kurtarma menüsünden Hata Tespiti ve Sistem Onarımı
araçlarını kullanabilir; verilerinizi Veri Yedekleme kartıyla güvenli bir
konuma kopyalayabilirsiniz. Görsel arayüz açılmıyorsa metin menüsü tty1
üzerinden aynı araçlara erişir.

---

## 14. Kısa Sözlük

- **Çekirdek (kernel):** Donanımı yöneten en alt seviye yazılım.
- **Dağıtım:** Çekirdek + masaüstü + uygulamalar + ayarlardan oluşan hazır
  işletim sistemi paketi.
- **Paket yöneticisi:** Yazılımları indiren, kuran, güncelleyen ve kaldıran
  araç.
- **Depo (repository):** Paketlerin barındırıldığı güvenilir sunucu.
- **Masaüstü ortamı:** Pencere yöneticisi, panel, ayarlar ve uygulamalardan
  oluşan grafik çalışma alanı.
- **Pencere yöneticisi:** Pencerelerin konumunu, kenarlıklarını ve odak
  davranışını yöneten bileşen.
- **Oturum:** Kullanıcının giriş yaptıktan sonra çalışan masaüstü süreci.
- **Flatpak:** Uygulamaları sistem kütüphanelerinden bağımsız çalıştıran paket
  biçimi.
- **GRUB:** Önyükleyici; işletim sistemini başlatan menü.
- **initramfs:** Çekirdeğin kök dosya sistemini bağlamadan önce kullandığı
  geçici bellek içi dosya sistemi.
- **systemd:** Sistem servislerini ve açılış sırasını yöneten servis yöneticisi.
- **UTF-8:** Türkçe karakterler dâhil dünya dillerinin çoğunu destekleyen
  karakter kodlaması.

---

## 15. Kapanış

Linux, otuz yılı aşkın süredir dünyanın dört bir yanındaki geliştiricilerin
ve kullanıcıların ortak emeğiyle büyüyen canlı bir ekosistemdir. Meles OS bu
ekosistemi daha anlaşılır, daha düzenli ve daha erişilebilir kılmayı hedefler.
İster güçlü bir masaüstünde modern GNOME deneyimini yaşayın, ister XFCE'nin
dingin düzenini seçin, ister Meles Aqua'nın gösterişine geçin, isterse eski bir
bilgisayarda Flutbox'ın hafifliğine sığının: hepsinin altında aynı sağlam
temel, aynı topluluk ruhu ve aynı merak vardır.

Bu belgeyi okuduktan sonra en iyi öğrenme yöntemi denemektir. Meles Karşılama
ekranındaki sistem turunu izleyin, Meles Merkez'i keşfedin, terminalde birkaç
komut deneyin ve bir sorunla karşılaştığınızda kurtarma araçlarına güvenmeyi
öğrenin. Özgür yazılımın güzelliği budur: sistem sizin, onu anlayabilir,
değiştirebilir ve geliştirebilirsiniz.

Meles OS topluluğuna hoş geldiniz.

---

*Meles OS — 26S03*
