# THE LAST NIGHT — OXIRGI TUN

**To‘liq o‘yin ssenariysi | 2.0-versiya | Diplom loyihasi**  
**Tanlangan konsepsiya:** avtohalokat → tashlandiq uy → kalit → maxluqdan qochish → boshqa mashinada chiqib ketish.  
**Holati:** TASDIQLANGAN HIKOYA YO‘NALISHI. Texnik implementatsiya emas; mavjud va rejalashtirilgan funksiyalarni aralashtirmang.  
**Ish jarayoni:** Godot 4.x + GDScript, Antigravity agenti orqali, bitta bosqichdan.

## 1. O‘yin konsepsiyasi

**Janr:** 3D low-poly, first-person survival horror; qidiruv, yashirinish, oddiy jumboqlar va qisqa mashina haydash sahnalari.  
**Platforma:** Windows 11.  
**Taxminiy o‘yin davomiyligi:** 30–45 daqiqa.  
**Asosiy vazifa:** avtohalokatdan omon qolgan qahramon tashlandiq uy yonidagi ishlaydigan mashinaning kalitini topib, maxluqdan qochishi kerak.  
**Asosiy joylar:** tor o‘rmon yo‘li, halokat joyi, eski uy hovlisi, bir qavatli uy xonalari, hovlidagi ikkinchi mashina, chiqish yo‘li.  
**Dizayn tamoyili:** qahramon qurolsiz; vahimani atmosfera, cheklangan ko‘rish, tovush, ta’qib va vaqt bosimi yaratadi.

**Bir jumlalik mazmun:** Tunda o‘rmon yo‘lida g‘ayritabiiy siluetdan qochaman deb mashinasini urib olgan yigit, yaqinidagi tashlandiq uydan boshqa mashina kalitini qidiradi. Ammo uy ichida nimadir uning har bir qadamini eshitadi.

## 2. Hikoya olami va qahramonlar

### Kamol — bosh qahramon (ishchi ism)

26 yoshli oddiy haydovchi. Qorong‘i o‘rmondan uyiga qaytayotganida halokatga uchraydi. U jangchi emas, shu sababli dushmanga qarshi kurashmaydi: izlaydi, qo‘lga kiritadi, yashirinadi va qochadi. Hikoya birinchi shaxs kamerasi, qisqa ichki monolog va topilgan yozuvlar bilan beriladi. Ism loyihada keyin almashtirilishi mumkin.

### «Soya» — asosiy maxluq (ishchi nom)

Qorong‘ida odam qomatiga o‘xshaydigan, harakatda esa g‘ayritabiiy ko‘rinadigan bitta asosiy dushman. U baland tovushga va yaqin ko‘rinishga javob beradi. Dastlab uzoqdan seziladi, uy ichida patrul qiladi, o‘yinchini payqasa quvadi; yashirin joyda izni yo‘qotsa qidiradi va yana patrulga qaytadi. Uni o‘ldirish mexanikasi bo‘lmaydi.

### Rahim — uy egasi (yozuvlarda)

Uy va hovlidagi eski mashina egasi. U ko‘p yillar oldin o‘rmonda odamlarning g‘oyib bo‘lishi haqida daftar tutgan. Nimadir uyga yaqinlashayotganini bilgach, kalitni qulflangan qutiga yashirgan. Rahimni tirik NPC sifatida ko‘rsatish shart emas: fotosurat, qaydlar va xatlar yetarli. Uning taqdiri to‘liq ochilmasligi sirli muhitni saqlaydi.

## 3. Asosiy hikoya qoidalari

- O‘yinda **ikkita turli mashina** bor: **A-mashina** — qahramonniki, halokatdan keyin yaroqsiz; **B-mashina** — uyning hovlisidagi eski, lekin ishlaydigan mashina. Ularning vazifasini almashtirmang.
- O‘yin A-mashinadagi qisqa haydash bilan boshlanadi; B-mashinadagi qochish bilan tugaydi. Boshlanish va final uchun qisqa boshqariladigan yo‘l bo‘lagi yetarli.
- Uy **bir qavatli** bo‘lishi mumkin. Ssenariy uchun yerto‘la, ombor yoki ikkinchi qavat shart emas; mavjud loyiha geometriyasini asossiz kengaytirmang.
- Bitta asosiy maxluq, ikkita sodda jumboq, bitta asosiy qochish yakuni — diplomning boshqariladigan ko‘lami.
- Maxluq ilk daqiqalarda o‘yinchini o‘ldirmaydi; avval noaniq ishoralar orqali xavotir uyg‘otadi.
- Har bir majburiy buyumga kamida bitta aniq vizual yoki matnli ishora bo‘ladi. Tasodifiy topish yoki maxsus ko‘rsatma talab qilinmaydi.
- Kalit olinmaguncha B-mashina ishga tushmaydi; halokatdagi A-mashina esa o‘yin oxirigacha yaroqsiz qoladi.

## 4. To‘liq sahna-sahna ssenariy

### PROLOG — «O‘rmon yo‘li» (2–4 daqiqa)

**Joy:** tungi o‘rmon yo‘li, A-mashina saloni.  
**Maqsad:** haydashni qisqa tanishtirish, halokatni keltirib chiqarish.  
**Kayfiyat:** shovqinli radio, yo‘lning ikki tomonidagi zich daraxtlar, uzoqdagi noma’lum shivir.

**Voqealar:** Qora ekran asta ochiladi. Kamol rulda. Mashina faralari tor yo‘lni yoritadi. O‘yinchi 40–90 soniya ehtiyotkorlik bilan oldinga haydaydi. Radio shovqin orasidan uzilgan xabar eshitiladi: «...eski o‘rmon yo‘lidan o‘tmang...». Kamol ovozni tushunmay, radioga qaraydi. Faralar oldida bir lahzaga baland, odamga o‘xshash siluet paydo bo‘ladi. Tormoz ovozi. Rul keskin buriladi. Daraxtga urilish, oyna sinishi; ekran qorayadi. Halokatni to‘liq fizik simulyatsiya qilish shart emas — boshqaruvni vaqtincha olib, kamera, tovush va qisqa sahna almashinuvi orqali berish mumkin.

**Dialog:** Kamol: «Nima?.. Yo‘lning o‘rtasida kim turibdi?!»  
**O‘yinchi amali:** W/S/A/D bilan qisqa haydash; hodisa oldindan belgilangan nuqtada ishga tushadi.  
**Sahna yakuni:** sukut, nafas ovozi va qorayish.

### 1-SAHNA — «Halokatdan keyin» (3–5 daqiqa)

**Joy:** halokat joyi, A-mashina, o‘rmon cheti.  
**Maqsad:** mashina yaroqsizligini tushunish va yordam izlash.

**Voqealar:** Kamol rulga suyanib hushiga keladi. Old oyna yorilgan, dvigatel tutamaydi. O‘yinchi atrofga qarashi, eshikni ochib tushishi mumkin. Mashinani ishga tushirishga urinish muvaffaqiyatsiz bo‘ladi. Telefon tarmog‘i yo‘q. Yo‘lning narigi tomonida daraxtlar orasidan ayvon chirog‘i xira ko‘rinadi. O‘yinchi yura boshlaganida orqadan shox qirsillaydi, ammo hech kim ko‘rinmaydi.

**Dialog:** Kamol: «Mashina tamom... Telefon ham ishlamayapti. O‘sha uyga borishim kerak».  
**O‘yinchi amali:** E bilan mashinadan tushish, mashinani tekshirish, uy tomon yurish.  
**Sahna yakuni:** uy va uning oldidagi B-mashina ko‘rinadi.

### 2-SAHNA — «Ikkinchi mashina» (3–4 daqiqa)

**Joy:** eski uy hovlisi, ayvon va B-mashina.  
**Maqsad:** qochishning aniq vazifasini olish — B-mashina kalitini topish.

**Voqealar:** Hovlida chang bosgan, ammo deyarli butun eski mashina turibdi. O‘yinchi haydovchi eshigini tekshiradi: salon bo‘sh, kalit yo‘q. Panelga yozuv chiqadi: «Kalit kerak». Ayvondagi stol ustida changli xat bor: «Agar qaytib kelmasam, mashina kaliti ish xonasidagi metall qutida. Uni begonalardan yashirdim». Uy eshigi eski, lekin ochiladi. Ichkarida sokinlik. Deraza ortida xira harakat seziladi.

**Dialog:** Kamol: «Mashina ishlasa kerak... Faqat kalitini topishim kerak».  
**O‘yinchi amali:** B-mashinani tekshirish, xatni o‘qish, uyga kirish.  
**Sahna yakuni:** uyga ilk qadam va eshikning sekin g‘ichirlashi.

### 3-SAHNA — «Jim uy» (5–7 daqiqa)

**Joy:** mehmonxona, koridor, oshxona.  
**Maqsad:** ish xonasiga yo‘l topish va birinchi jumboqni bajarish.

**Voqealar:** Uy chang va eski buyumlarga to‘la. Ish xonasi eshigi qorong‘u koridor oxirida; uning yonidagi oddiy elektr qulf yoki yoritgich ishlamaydi. Koridordagi taqsimlagich qutisida bir dona sug‘urta yo‘qligi ko‘rinadi. Oshxonadagi tortmada ehtiyot sug‘urta topiladi; yonida «Tokni ehtiyotkorlik bilan yoq» degan yozuv bor. O‘yinchi sug‘urtani joyiga qo‘yadi. Bir necha chiroq lipillaydi. Uyning narigi tomonidan og‘ir qadam tovushi keladi. Koridor endi ochiq, lekin xavfsiz emas.

**Dialog:** Kamol: «Kim bor u yerda?.. Men faqat yordam izlayapman!»  
**O‘yinchi amali:** oshxonani qidirish, sug‘urtani olish, panelga o‘rnatish.  
**Jumboq 1:** bitta sug‘urtani topish va elektrni tiklash (kalit qidirish bilan bog‘liq birinchi oddiy vazifa).  
**Sahna yakuni:** oynada qora siluet aks etadi va darhol yo‘qoladi.

### 4-SAHNA — «Soya uyg‘ondi» (4–6 daqiqa)

**Joy:** koridor, mehmonxona, shkaf yonidagi yashirin joy.  
**Maqsad:** birinchi xavfli uchrashuvdan omon qolish.

**Voqealar:** Elektr yoqilgandan so‘ng maxluq koridorning uzoq chetida ko‘rinadi. U asta o‘yinchi tomon buriladi. Chiroq o‘chib-yonadi; Soya g‘ayritabiiy tezlik bilan yaqinlashadi. O‘yinchiga yaqin shkaf ortiga yoki katta stol yoniga yashirinish imkoniyati beriladi. Qisqa o‘rgatuvchi ishora chiqadi: «Ko‘rinmaydigan joyga yashirin. Shovqin qilma». Maxluq joyni qidiradi, so‘ng boshqa xonaga ketadi. O‘yinchi qurolsiz ekanini tushunadi.

**Dialog:** Kamol (pichirlab): «Bu odam emas... Meni ko‘rmasin».  
**O‘yinchi amali:** yugurish, yashirinish, xavf o‘tishini kutish.  
**Sahna yakuni:** ish xonasiga yo‘l ochiladi; xavf endi doimiy.

### 5-SAHNA — «Metall quti siri» (6–8 daqiqa)

**Joy:** ish xonasi va unga tutash xonalar.  
**Maqsad:** B-mashina kaliti yashirilgan qutini ochish.

**Voqealar:** Ish xonasida Rahimning daftari va uch belgili qulfli metall quti bor. Daftarda yozilgan: «Uch tasvirni esla: daraxt, oy va ko‘z. Ularni aynan shu tartibda qo‘y». Belgilar uchun sonlar uy ichidagi uchta surat/yorliq orqali topiladi: **daraxt = 2**, **oy = 7**, **ko‘z = 4**. Bu izlar quti joylashgan xonadan uzoq bo‘lmagan, avval o‘rganilgan joylarda mavjud. O‘yinchi kodni 274 qilib teradi. Quti ochiladi. Ichida B-mashinaning kaliti va Rahimning so‘nggi qaydi bor: «U ovozni eshitadi. Darhol ket». Kalit olingan zahoti koridor tomondan keskin tovush va tezlashgan qadamlar eshitiladi.

**Dialog:** Kamol: «Topdim! Endi bu yerdan chiqishim kerak».  
**O‘yinchi amali:** uch ishorani topish, kodni kiritish, kalitni olish.  
**Jumboq 2:** uch belgili qulflangan quti. Belgilar va javob o‘yin ichida tushuntiriladi; o‘yinchi taxmin qilishi shart emas.  
**Sahna yakuni:** Soya qahramonning joyini sezadi.

### 6-SAHNA — «Uy ichidan qochish» (3–5 daqiqa)

**Joy:** ish xonasi → koridor → mehmonxona → ayvon.  
**Maqsad:** kalit bilan tirik holda hovliga chiqish.

**Voqealar:** Uy ichidagi chiroqlar tez-tez o‘chib-yonadi. Soya ish xonasi tomon kiradi. O‘yinchi ilgari tekshirgan xonalar orqali qaytishi kerak. Qochish yo‘li oldindan ochiq; maxluq eshikni mutlaqo berkitib, o‘yinni yutib bo‘lmas holatga keltirmaydi. Agar u quvib yetsa, so‘nggi checkpointdan qayta urinish mumkin. Ayvon eshigi ochilganda tungi havo va mashina silueti ko‘rinadi.

**Dialog:** Kamol: «Faqat mashinaga yetib olay...».  
**O‘yinchi amali:** tanish marshrut bo‘ylab yugurish, kerak bo‘lsa qisqa yashirinish, eshikni ochish.  
**Sahna yakuni:** hovlida yakuniy quvish boshlanadi.

### 7-SAHNA — «So‘nggi imkoniyat» (3–5 daqiqa)

**Joy:** B-mashina atrofidagi hovli va o‘rmon yo‘li.  
**Maqsad:** B-mashinaga o‘tirib, o‘rmondan qochish.

**Voqealar:** O‘yinchi kalit bilan B-mashina eshigini ochadi. Eshik ruchkasiga qo‘l uzatadi, o‘tiradi va kalitni buradi. Dvigatel birinchi urinishda bir lahza xirillaydi, ikkinchisida ishga tushadi. Orqa oynada Soya hovlidan yugurib yaqinlashayotgani ko‘rinadi. O‘yinchi gazni bosadi; mashina tor yo‘lga chiqadi. Qisqa boshqariladigan final haydash yoki oldindan sozlangan xavfsiz kinosekvensiya o‘rmondan uzoqlashishni ko‘rsatadi. Maxluq faralar nurida bir zum turadi, keyin qorong‘ida qoladi.

**Dialog:** Kamol: «Ishla... iltimos, ishla! ... Ha! Ketdik!»  
**O‘yinchi amali:** kalit bilan mashinani ishga tushirish, gaz bosib xavf hududidan chiqish.  
**Sahna yakuni:** uy uzoqlashadi va yo‘l ochiladi.

### EPILOG — «Tongga qadar» (1–2 daqiqa)

**Joy:** o‘rmon yo‘li, B-mashina saloni.  
**Voqealar:** Radio shovqini susayadi. Kamol chuqur nafas oladi. Orqa ko‘zguda faqat qora o‘rmon va uzoqlashayotgan uy ko‘rinadi. Bir zumga ko‘zguda Soya aks etadigandek bo‘ladi, lekin qayta qaralsa hech narsa yo‘q. Birinchi tong yorug‘i ko‘rina boshlaydi. Ekran qorayadi: «THE LAST NIGHT». Keyin titrlar. Hikoya qochish bilan yakunlanadi, sirning hammasi ochilmaydi.

**So‘nggi dialog:** Kamol: «Men bu yo‘lga endi qaytmayman».  
**Yakun:** bitta asosiy muvaffaqiyatli qochish. Maxluq ushlasa — game over va checkpointdan qayta urinish; bu alohida hikoya yakuni hisoblanmaydi.

## 5. O‘yinchining aniq maqsadlar zanjiri

1. Mashinani o‘rmon yo‘lida haydash; avtohalokatga guvoh bo‘lish.
2. A-mashinadan chiqib, boshqa yordam yo‘qligini bilish.
3. Uy hovlisidagi B-mashinani topish va kalit yo‘qligini aniqlash.
4. Uyga kirib, ish xonasi va qulfli quti haqida ma’lumot olish.
5. Oshxonadan sug‘urta topish va elektrni tiklash.
6. Soyadan birinchi marta yashirinib omon qolish.
7. Uchta belgining ma’nosini topib, qutining 274 kodini kiritish.
8. B-mashina kalitini olish va uy ichidan qochish.
9. Hovlida B-mashinaga o‘tirib, o‘rmon yo‘liga chiqish.
10. Yakuniy qochish sahnasi va titrlar.

## 6. O‘yin mexanikalari

### Harakat va kamera

First-person WASD, Shift bilan yugurish, mouse-look. Oyoqda kamera erkin aylanadi. Mashinada haydovchi o‘rindig‘iga bog‘langan ko‘rinish; chap/o‘ng cheklangan qarash. Hozirgi ishlaydigan kamera, tana, qo‘l va kirish-chiqish tizimlari saqlanadi.

### Interaksiya va inventar

E tugmasi yaqinlashgan obyektni tekshiradi, kalit oladi, eshik yoki qutini ochadi. HUD minimal: «E — tekshirish», «Kalit topildi», «Eshik qulflangan». Inventarda faqat zarur vazifa buyumlari: **sug‘urta** va **B-mashina kaliti**. Katta inventar tizimi shart emas.

### Jumboqlar

**Jumboq 1:** oshxonadan bir sug‘urta topish → koridor paneliga o‘rnatish → ish xonasiga kirish.  
**Jumboq 2:** «Daraxt → Oy → Ko‘z» tartibidagi belgilar qiymatini uyda topish → **274** kodni kiritish → B-mashina kalitini olish.

### Maxluq xulqi

Bitta Soya: `patrol → investigate → chase → search → return`. Ilk uchrashuvda xavfsiz yashirinish joyi ko‘rsatiladi. Shovqin foydali, ammo adolatli indikator bo‘lsin: oddiy yurish har safar jazolamasin; yugurish, tushgan buyum yoki keskin eshik ovozi xavfni oshirishi mumkin. Yo‘ldan uzilib qolish yoki doimiy bloklash bo‘lmasin.

### Saqlash va mag‘lubiyat

Minimal checkpointlar: (1) halokatdan keyin; (2) sug‘urta o‘rnatilgandan keyin; (3) metall quti ochilgandan keyin. Maxluq ushlaganda ekran qorayadi va oxirgi checkpointdan davom etish taklif qilinadi. Vaqtli qochishda o‘yinchiga yetarli imkon beriladi.

### Audio va atmosfera

Minimal zarur audio: tungi o‘rmon, mashina dvigateli, radio xalaqiti, avtohalokat, pol g‘ichirlashi, eshik, elektr shovqini, Soyaning qadami/nafas ovozi, yakuniy haydash. Haddan ziyod baland jumpscare o‘rniga tovushning qayerdan kelayotganiga urg‘u beriladi.

## 7. Sahnalar va obyektlar ro‘yxati

- O‘rmon yo‘li va halokat maydoni: boshlanish nuqtasi, A-mashina, halokat effektlari.
- Uy hovlisi: B-mashina, ayvon, xat, yo‘lga qaytish nuqtasi.
- Uy ichki hududi: mehmonxona, koridor, oshxona, ish xonasi, 1–2 yashirinadigan joy.
- Interaktivlar: uy eshigi, tekshiruv matnlari, sug‘urta, elektr paneli, quti va kombinatsiya paneli, mashina kaliti.
- Dushman: bitta Soya modeli, patrul/ta’qib yo‘li, ko‘rish/eshitish mantiqi.
- Kinematikalar: avtohalokat va final yo‘l bo‘lagi; quvish vaqtida kamera boshqaruvini asossiz tortib olmaslik.

**Eslatma:** bu obyektlar yangi mantiqiy ro‘yxat. Haqiqiy Godot sahna va fayl nomlarini Antigravity mavjud loyiha ichidan aniqlashi shart; ular bor deb faraz qilinmaydi.

## 8. Diplom uchun rejalashtirilgan ishlab chiqish bosqichlari

**0 — Hozirgi kodni tekshirish:** Godot sahnalari, mashina haydash holati, mavjud uy modeli, qo‘l va interaksiya tizimlarini audit qilish.  
**1 — Ssenariy bilan moslashtirish:** ikkita mashina rolini ajratish va boshlanish/final joylarini belgilash; mavjud mashinani buzmaslik.  
**2 — Prolog:** qisqa haydash va skriptli avtohalokat.  
**3 — Hovli va uy kirishi:** B-mashina va xat, uyga xavfsiz kirish.  
**4 — Uy ichki hududi:** xonalar, collision, yoritish, qaytish yo‘li.  
**5 — Interaksiya va buyumlar:** sug‘urta, kalit, vazifa bildirishnomalari.  
**6 — Jumboqlar:** elektr paneli va 274 kodli quti.  
**7 — Maxluq:** Soya AI, yashirinish, ta’qib, game over.  
**8 — Final:** kalit bilan B-mashinani ishga tushirish, qochish, titrlar.  
**9 — Sifat nazorati:** audio, muvozanat, performans, Windows build, diplom hujjatlari va himoya materiali.

**Muhim:** bu roadmap — tartib taklifi. Antigravity bir promptda hamma bosqichni bajarmaydi. Faqat alohida tasdiqlangan bitta vazifani amalga oshiradi.

## 9. Antigravity agenti uchun majburiy ko‘rsatmalar

1. Ish boshlashdan avval `AGENTS.md`, `HANDOFF.md`, `ARCHITECTURE.md` (mavjud bo‘lsa) va ushbu ssenariyni o‘qing.
2. Ssenariy — **nimaga erishish kerakligi** haqidagi loyiha manbasi; u barcha funksiyalar yaratib bo‘linganini isbotlamaydi.
3. Godot 4.x / GDScript va mavjud sahnalarni saqlang. Ishlayotgan Player, camera, first-person hands, car entry/exit va steering tizimlarini dalilsiz qayta yozmang.
4. Har bir vazifada faqat **BITTA** tasdiqlangan kichik bosqich ustida ishlang; yangi uy, Soya, audio va finalni birdaniga qo‘shmang.
5. Ssenariyga tegishli ikki mashinani adashtirmang: A — halokatda buziladi; B — uy oldida, kalit bilan qochishga xizmat qiladi.
6. Yangi obyektdan oldin mavjud sahna, import asset, animatsiya, collision va node-pathlarni tekshiring. Fayl nomini taxmin qilmang.
7. Har bosqichda real Godot tekshiruvi va imkon bo‘lsa ekrandan tasvir talab etiladi. Headless startup vizual sifat isboti emas.
8. `HANDOFF.md`ga boshlanish holati, o‘zgargan fayllar, testlar, ochiq xatolar va keyingi tavsiya yozing.
9. Ssenariy yoki roadmap'ni o‘zgartirishdan avval foydalanuvchining tasdig‘ini oling.
10. Foydalanuvchi tasdiqlamagan yangi o‘yin mexanikasini avtonom qo‘shmang.

## 10. Qabul mezonlari

- O‘yin boshidan yakunigacha kamida bir marta to‘liq o‘ynab tugatiladi.
- Ikki mashina hikoyadagi vazifasiga mos va bir-biridan aniq ajratilgan.
- Uyga kirish, sug‘urta, 274 kod va kalit olish mantiqiy zanjir bo‘lib ishlaydi.
- Maxluq qo‘rqitadi, lekin adolatli yashirinish va qochish imkoniyati bor.
- Kamera, animatsiya, tananing ko‘rinishi va interaksiya o‘yin davomida buzilmaydi.
- O‘yinchi topshiriqni yo‘qotib, qaytib bo‘lmaydigan holatda qolmaydi (softlock yo‘q).
- B-mashinada qochish finali, ekran va titrlar ishlaydi.
- Windows eksporti ishga tushadi; muhim Godot xatolari yo‘q.

---

**Hujjat yakuni.** THE LAST NIGHT — ssenariy 2.0. Bu versiya foydalanuvchi tanlagan ikkinchi variantga asoslangan. Oldingi ssenariy arxivda qolishi mumkin, ammo yangi ishlarda mazkur hujjat asosiy hikoya rejasidir.
