import Foundation

/// Canlı radyo: ad, açıklama ve yayın adresi.
struct Radyo {
    let ad: String
    let aciklama: String
    let adres: String
}

/// Yayın adresleri 6 Aralık 2026'da denendi; radyolar adreslerini değiştirebilir.
func radyolar() -> [Radyo] { Ayar.s.en ? RADYOLAR + RADYOLAR_EN_EK : RADYOLAR }

/// Türkçe dışındaki dillerde listeye eklenen uluslararası yayınlar.
let RADYOLAR_EN_EK: [Radyo] = [
    Radyo(ad: "Qur'an Translation (English)", aciklama: "Qur'an translation in English · 24/7", adres: "https://serverkw.quran-uni.com:8100/;"),
    Radyo(ad: "Mishary Alafasy", aciklama: "Qur'an recitation · 24/7", adres: "https://backup.qurango.net/radio/mishary_alafasi"),
]

let RADYOLAR: [Radyo] = [
    Radyo(ad: "Diyanet Kur'an Radyo", aciklama: "Kur'an tilaveti", adres: "https://eustr73.mediatriple.net/videoonlylive/mtikoimxnztxlive/broadcast_5e3c14192aa92.smil/playlist.m3u8"),
    Radyo(ad: "Radyo 7 Kur'an ve Meal", aciklama: "Arapça tilavet ve Türkçe meal", adres: "https://ssl4.radyotvonline.com/radyohome/kuranmeal.stream_aac/playlist.m3u8"),
    Radyo(ad: "Radyo Kuran", aciklama: "Kur'an ve Türkçe meal", adres: "https://anadolu.liderhost.com.tr:8555/stream"),
    Radyo(ad: "Radyo Meal", aciklama: "Türkçe Kur'an meali", adres: "https://anadolu.liderhost.com.tr:10995/stream"),
    Radyo(ad: "Radyo Hatim", aciklama: "Kesintisiz hatim", adres: "https://anadolu.liderhost.com.tr:10998/;"),
    Radyo(ad: "Her An Kur'an", aciklama: "Kur'an tilaveti", adres: "https://radio.mihr.com/radio/8050/radio.mp3"),
    Radyo(ad: "Diyanet Radyo", aciklama: "Dini sohbet ve programlar", adres: "https://eustr73.mediatriple.net/videoonlylive/mtikoimxnztxlive/broadcast_5e3c1171d7d2a.smil/playlist.m3u8"),
]

/// Her sure için: bölüm sırası × 10000 + bölüm içindeki tahmini başlangıç saniyesi.
let SURE_SES: [Int] = [
    0, 69, 50000, 80000, 110000, 130000, 150506, 180256, 190268, 210207, 220596, 240000,
    250216, 251264, 260582, 261547, 280565, 290939, 301167, 310667, 320601, 330387, 340062, 341403,
    351538, 360898, 370879, 380398, 390296, 391626, 400907, 401554, 410338, 420265, 421404, 430587,
    431433, 440941, 450200, 460044, 461408, 470585, 471650, 480886, 481416, 490245, 490991, 491664,
    500745, 501189, 510035, 510529, 510917, 511415, 520175, 520645, 521204, 530121, 530686, 531268,
    540000, 540254, 540472, 540710, 541049, 541398, 550000, 550399, 550918, 551286, 560000, 560286,
    560676, 560935, 561408, 570000, 570269, 570569, 570825, 571103, 571312, 571478, 571593, 580106,
    580342, 580541, 580657, 580782, 580941, 581138, 581270, 581383, 581531, 581606, 581660, 590000,
    590186, 590246, 590552, 590658, 590780, 590888, 590986, 591037, 591149, 591215, 591272, 591337,
    591377, 591452, 591502, 591557, 591617, 591669,
]

/// archive.org'daki sure sure Hamdi Döndüren sesli meali: dosya adları ve saniye cinsinden süreler.
let HD_KIMLIK: String = "002bakara_20251005"
let HD_DOSYA: [String] = [
    "001fatiha.mp3", "002bakara.mp3", "003aliimran.mp3", "004nisa.mp3", "005maide.mp3",
    "006enam.mp3", "007araf.mp3", "008enfal.mp3", "009tevbe.mp3", "010yunus.mp3",
    "011hud.mp3", "012yusuf.mp3", "013rad.mp3", "014ibrahim.mp3", "015hicr.mp3",
    "016nahl.mp3", "017isra.mp3", "018kehf.mp3", "019meryem.mp3", "020taha.mp3",
    "021enbiya.mp3", "022hac.mp3", "023muminun.mp3", "024nur.mp3", "025furkan.mp3",
    "026suara.mp3", "027neml.mp3", "028kasas.mp3", "029ankebut.mp3", "030rum.mp3",
    "031lokman.mp3", "032secde.mp3", "033ahzab.mp3", "034sebe.mp3", "035fatir.mp3",
    "036yasin.mp3", "037saffat.mp3", "038sad.mp3", "039zumer.mp3", "040mumin.mp3",
    "041fussilet.mp3", "042sura.mp3", "043zuhruf.mp3", "044duhan.mp3", "045casiye.mp3",
    "046ahkaf.mp3", "047muhammed.mp3", "048fetih.mp3", "049hucurat_64kb.mp3", "050kaf.mp3",
    "051zariyat.mp3", "052tur.mp3", "053necm.mp3", "054kamer.mp3", "055rahman.mp3",
    "056vakia.mp3", "057hadid.mp3", "058mucadele.mp3", "059hasr.mp3", "060mumtehine.mp3",
    "061saf.mp3", "062cuma.mp3", "063munafikun.mp3", "064tegabun.mp3", "065talak.mp3",
    "066tahrim.mp3", "067mulk.mp3", "068kalem.mp3", "069hakka.mp3", "070mearic.mp3",
    "071nuh.mp3", "072cin.mp3", "073muzzemmil.mp3", "074muddessir.mp3", "075kiyamet.mp3",
    "076insan.mp3", "077murselat.mp3", "078nebe.mp3", "079naziat.mp3", "080abese.mp3",
    "081tekvir.mp3", "082infitar.mp3", "083mutaffifin.mp3", "084insikak.mp3", "085buruc.mp3",
    "086tarik.mp3", "087ala.mp3", "088gasiye.mp3", "089fecr.mp3", "090beled.mp3",
    "091sems.mp3", "092leyl.mp3", "093duha.mp3", "094insirah.mp3", "095tin.mp3",
    "096alak.mp3", "097kadr.mp3", "098beyyine.mp3", "099zilzal.mp3", "100adiyat.mp3",
    "101karia.mp3", "102tekasur.mp3", "103asr.mp3", "104humeze.mp3", "105fil.mp3",
    "106kureys.mp3", "107maun.mp3", "108kevser.mp3", "109kafirun.mp3", "110nasr.mp3",
    "111tebbet.mp3", "112ihlas.mp3", "113felak.mp3", "114nas.mp3",
]
let HD_SANIYE: [Int] = [
    38, 5981, 3528, 3691, 2776, 2994, 3213, 1194, 2450, 1764, 1960, 1800,
    858, 796, 699, 1689, 1423, 1472, 952, 1295, 1144, 1133, 977, 1180,
    828, 1281, 1068, 1236, 923, 748, 532, 352, 1183, 816, 722, 716,
    920, 769, 1083, 1139, 759, 785, 834, 346, 455, 576, 532, 525,
    330, 376, 378, 303, 327, 410, 402, 396, 553, 448, 440, 341,
    198, 160, 180, 273, 258, 252, 331, 319, 263, 220, 221, 272,
    199, 251, 176, 247, 215, 184, 204, 146, 107, 79, 172, 113,
    110, 74, 77, 97, 146, 80, 72, 98, 53, 36, 38, 89,
    35, 93, 47, 44, 41, 40, 24, 49, 24, 24, 31, 22,
    31, 25, 25, 20, 26, 23,
]

/// archive.org: Saheeh International İngilizce meali, Ibrahim Walk seslendirmesi (yalnızca İngilizce).
let EN_KIMLIK: String = "quran-english-translation-audio"
let EN_MB: Int = 1043
let EN_DOSYA: [String] = [
    "001 - Al-Fatihah (The Opening).mp3", "002 - Al-Baqarah (The Cow).mp3", "003 - Al-Imran (The Family of Imran).mp3",
    "004 - An-Nisa (Women).mp3", "005 - Al-Maidah (The Table Spread).mp3", "006 - Al-Anam (The Cattle).mp3",
    "007 - Al-Araf (The Heights).mp3", "008 - Al-Anfal (The Spoils of War).mp3", "009 - At-Tawbah (Repentance).mp3",
    "010 - Yunus (Jonah).mp3", "011 - Hud (Hud).mp3", "012 - Yusuf (Joseph).mp3",
    "013 - Ar-Rad (Thunder).mp3", "014 - Ibrahim (Abraham).mp3", "015 - Al-Hijr (The Stoneland).mp3",
    "016 - An-Nahl (The Bees).mp3", "017 - Al-Isra (The Night Journey).mp3", "018 - Al-Kahf (The Cave).mp3",
    "019 - Maryam (Mary).mp3", "020 - Ta Ha (Ta Ha).mp3", "021 - Al-Anbiya (The Prophets).mp3",
    "022 - Al-Hajj (The Pilgrimage).mp3", "023 - Al-Muminun (The Believers).mp3", "024 - An-Nur (The Light).mp3",
    "025 - Al-Furqan (The Criterion).mp3", "026 - Ash-Shuara (The Poets).mp3", "027 - An-Naml (The Ants).mp3",
    "028 - Al-Qasas (The Narrative).mp3", "029 - Al-Ankabut (The Spider).mp3", "030 - Ar-Rum (The Romans).mp3",
    "031 - Luqman (Luqman).mp3", "032 - As-Sajdah (The Prostration).mp3", "033 - Al-Ahzab (The Combined Forces).mp3",
    "034 - Saba (Sheba).mp3", "035 - Al-Fatir (The Originator).mp3", "036 - Ya Sin (Ya Sin).mp3",
    "037 - As-Saffat (Those Ranged in Ranks).mp3", "038 - Sad (Sad).mp3", "039 - Az-Zumar (The Groups).mp3",
    "040 - Ghafir (The Forgiver).mp3", "041 - Fussilat (Explained in Detail).mp3", "042 - Ash-Shura (The Consultation).mp3",
    "043 - Az-Zukhruf (Ornaments of Gold).mp3", "044 - Ad-Dukhan (The Smoke).mp3", "045 - Al-Jathiyah (The Kneeling).mp3",
    "046 - Al-Ahqaf (The Sandhills).mp3", "047 - Muhammad (Muhammad).mp3", "048 - Al-Fath (The Victory).mp3",
    "049 - Al-Hujurat (The Chambers).mp3", "050 - Qaf (Qaf).mp3", "051 - Ad-Dhariyat (The Winnowing Winds).mp3",
    "052 - At-Tur (The Mount).mp3", "053 - An-Najm (The Star).mp3", "054 - Al-Qamar (The Moon).mp3",
    "055 - Ar-Rahman (The Beneficent).mp3", "056 - Al-Waqiah (The Inevitable Event).mp3", "057 - Al-Hadid (The Iron).mp3",
    "058 - Al-Mujadilah (The Pleading Woman).mp3", "059 - Al-Hashr (The Gathering).mp3", "060 - Al-Mumtahanah (The Woman to be Examined).mp3",
    "061 - As-Saff (The Ranks).mp3", "062 - Al-Jumuah (Friday Prayer).mp3", "063 - Al-Munafiqun (The Hypocrites).mp3",
    "064 - At-Taghabun (The Manifestation of Losses).mp3", "065 - At-Talaq (Divorce).mp3", "066 - At-Tahrim (The Prohibition).mp3",
    "067- Al-Mulk (The Sovereignty).mp3", "068 - Al-Qalam (The Pen).mp3", "069 - Al-Haqqah (The Inevitable Truth).mp3",
    "070 - Al-Maarij (The Ways of Ascent).mp3", "071 - Nuh (Noah).mp3", "072 - Al-Jinn (The Jinn).mp3",
    "073 - Al-Muzzammil (The Enshrouded).mp3", "074 - Al-Muddaththir (The Cloaked One).mp3", "075 - Al-Qiyamah (The Resurrection).mp3",
    "076 - Al-Insan (Man).mp3", "077 - Al-Mursalat (Winds Sent Forth).mp3", "078 - An-Naba (The Tidings).mp3",
    "079 - An-Naziat (Those Who Drag Forth).mp3", "080 - Abasa (He Frowned).mp3", "081 - At-Takwir (The Overthrowing).mp3",
    "082 - Al-Infitar (The Cleaving).mp3", "083 - Al-Mutaffifin (The Defrauders).mp3", "084 - Al-Inshiqaq (The Cracking).mp3",
    "085 - Al-Buruj (The Constellations).mp3", "086 - At-Tariq (The Night-Comer).mp3", "087 - Al-Ala (The Most High).mp3",
    "088 - Al-Ghashiyah (The Overwhelming Event).mp3", "089 - Al-Fajr (The Dawn).mp3", "090 - Al-Balad (The City).mp3",
    "091 - Ash-Shams (The Sun).mp3", "092 - Al-Layl (The Night).mp3", "093 - Ad-Duha (The Morning Brightness).mp3",
    "094 - Ash-Sharh (The Relief).mp3", "095 - At-Tin (The Fig).mp3", "096 - Al-Alaq (The Clot).mp3",
    "097 - Al-Qadr (Power, Fate).mp3", "098 - Al-Bayyinah (The Clear Evidence).mp3", "099 - Az-Zalzala (The Earthquake).mp3",
    "100 - Al-Adiyat (The Charging Horses).mp3", "101 - Al-Qariah (The Striking Calamity).mp3", "102 - At-Takathur (Rivalry In Worldly Increase).mp3",
    "103 - Al-Asr (The Time).mp3", "104 - Al-Humazah (The Slanderer).mp3", "105 - Al-Fil (The Elephant).mp3",
    "106 - Quraysh (Quraish).mp3", "107 - Al-Maun (Small Kindnesses).mp3", "108 - Al-Kawthar (Abundance).mp3",
    "109 - Al-Kafirun (The Disbelievers).mp3", "110 - An-Nasr (The Help).mp3", "111 - Al-Masad (The Plaited Rope).mp3",
    "112 - Al-Ikhlas (Purity of Faith).mp3", "113 - Al-Falaq (The Daybreak).mp3", "114 - An-Nas (Mankind).mp3",
]
let EN_SANIYE: [Int] = [
    39, 4865, 2830, 2959, 2176, 2489, 2564, 983, 2063, 1433, 1529, 1349,
    669, 664, 591, 1452, 1301, 1315, 875, 1142, 974, 1024, 894, 1064,
    782, 1227, 994, 1181, 863, 732, 472, 323, 1127, 729, 665, 659,
    847, 684, 989, 1036, 696, 744, 761, 340, 416, 535, 449, 489,
    281, 339, 337, 293, 308, 314, 334, 384, 487, 402, 387, 300,
    174, 151, 156, 216, 235, 216, 265, 276, 250, 196, 198, 237,
    173, 235, 159, 218, 186, 168, 177, 139, 111, 78, 159, 104,
    103, 61, 68, 90, 135, 76, 62, 75, 43, 33, 37, 70,
    28, 77, 34, 45, 42, 33, 19, 35, 24, 22, 28, 17,
    23, 21, 25, 18, 24, 25,
]
