# Game Design Document (GDD) — Dungeon Master (3D Dungeon Crawler)

> **Motor:** Godot Engine 4.7.2 (3D, GDScript)  
> **Görsel Paket:** `kenney_mini-dungeon.zip` (GLB formatı + `colormap.png` / `variation-a.png`)  
> **Durum:** Güncel v2.0 (Mevcut oyunla senkronize + NPC Tüccar & Yükseltme Sistemi)

---

## 1. Oyun Özeti (High Concept & Hook)

**Dungeon Master**, düşük poligonlu (low-poly) görsel tarza sahip, **üçüncü şahıs (Third-Person) 3D Aksiyon Dungeon Crawler** mini oyunudur. Oyuncu, omuz/sırt arkası kameradan kılıç ve kalkanıyla 3 katlı karanlık bir zindana iner; zombi/ork muhafızlarla savaşır, zemin tuzaklarından sıyrılır, topladığı altınlarla zindandaki **NPC Tüccar**'dan yeteneklerini güçlendirir, kilitli kapıların anahtarlarını bulup son kattaki **Ork Şefi**'ni alt ederek zindandan kaçmaya çalışır.

### Temel Hedefler
- **Hızlı ve tepkisel oynanış:** Kolay öğrenilen hareket, kılıç savurma, kalkan blok ve dash mekanikleri.
- **Anlamlı ganimet döngüsü:** Altınlar sadece skor değil; zindan içindeki tüccarda karakteri güçlendirmek için harcanan gerçek kaynak.
- **Sıkı kapsam (3 Katlı Mini Oyun):** Önce eksiksiz ve tatmin edici 3 katlı ana oyun; ekstra sistemler **Sonraki Faz / Backlog** altında tutulur.

---

## 2. Kamera ve Görsel Stil

- **Kamera Açısı:** Üçüncü Şahıs (Third-Person) takip kamerası (`SpringArm3D` + `Camera3D`).
  - Fare hareketi ile karakterin etrafında yatay (yaw) ve sınırlı dikey (pitch: `-50°` ile `+20°`) döndürülür.
  - `SpringArm3D` çarpışma desteği sayesinde dar koridorlarda kamera duvarların içine girmez.
  - Hareket, kameranın baktığı yöne göre (camera-relative) çalışır.
- **Atmosfer & Işıklandırma:**
  - Sıcak zindan ortam ışığı ve nokta ışıkları (`OmniLight3D`).
  - Derin katlarda ve Boss arenasında `variation-a.png` renk paleti ile görsel tema değişimi.

---

## 3. Çekirdek Döngü (Core Loop)

1. **Keşfet:** Zindan katındaki odaları ve koridorları dolaş.
2. **Savaş & Kaçın:** Düşmanları kılıç/kalkan ve dash ile alt et, diken tuzaklarından (`Trap`) kaçın.
3. **Yağmala:** Düşmanlardan, kırılabilir fıçı/çömleklerden ve sandıklardan altın (`Coin`), can iksiri (`Potion`) ve anahtar (`Key`) topla.
4. **Güçlen (NPC Tüccar):** Zindandaki **Tüccar**'a yaklaşıp `[E]` ile mağazayı aç; topladığın altınlarla Can, Hasar ve Dash yeteneklerini yükselt.
5. **İlerle / Kazan:** Anahtarla kilitli kapıyı (`Gate`) aç, merdivenden (`Stairs`) sonraki kata in; 3. katta **Ork Şefi**'ni yenerek oyunu kazan.

---

## 4. Kontroller ve Oyuncu Mekanikleri

| Aksiyon | Klavye / Fare | Açıklama | Durum |
| :--- | :--- | :--- | :---: |
| **Hareket** | `W A S D` / Yön Tuşları | Kameraya göre 8 yönlü 3D hareket | ✅ |
| **Kamera Bakışı** | `Fare Hareketi` | 3. şahıs kamera kontrolü (`MOUSE_MODE_CAPTURED`) | ✅ |
| **Saldırı** | `Sol Tık` / `J` | Yakın dövüş kılıç savurması (`AttackHitbox`) | ✅ |
| **Zıplama** | `Space` | Diken tuzaklarından atlama ve dikey hareket (`jump`) | ✅ |
| **Kalkan Blok** | `Sağ Tık` / `K` | Düşman hasarını **%70 azaltır** (hareket hızı `%50` düşer; diken tuzağı bloklanamaz) | ✅ |
| **Kaçınma (Dash)** | `Shift` | Kısa süreli hızlı atılma (`13.0` hız, `0.2 sn` süre) | ✅ |
| **İksir Kullan** | `Q` / `1` | `1.1 sn` içme animasyonuyla `+40 HP` kademeli yeniler (yeşil `+` efekti, hareket hızı `%35`) | ✅ |
| **Etkileşim** | `E` | NPC Tüccar mağazasını açma | ✅ |
| **Duraklat** | `Esc` | Duraklatma menüsünü açar/kapatır (şu an fareyi serbest bırakıyor) | ⬜ |

### Oyuncu Başlangıç İstatistikleri (`scripts/player.gd`)
- **Maksimum Can (`max_hp`):** `100 HP`
- **Hareket Hızı (`move_speed`):** `5.0` birim/sn
- **Kılıç Hasarı (`attack_damage`):** `25` (`attack_cooldown`: `0.45 sn`)
- **Dash Bekleme Süresi (`dash_cooldown`):** `1.2 sn`
- **Başlangıç İksiri (`starting_potions`):** `3` adet (`+40 HP` / iksir)
- **Ekipman:** Sağ elde `weapon-sword.glb`, sol elde `shield-round.glb`

---

## 5. Ekonomi, NPC Tüccar ve Yükseltme Sistemi

Altınlar (`Coin`), düşmanlardan, kırılabilir fıçı/çömleklerden ve sandıklardan kazanılır. Oyuncu bu altınları zindan içindeki **NPC Tüccar**'da kalıcı (o oyun turu boyunca geçerli) temel istatistik yükseltmeleri için harcar.

### NPC Tüccar (`scenes/props/Merchant.tscn`)
- **Görsel & Yerleşim:** `assets/mini_characters/character-male-g.glb` (göz bantlı, sakallı zindan tüccarı) + `table.glb` + `chest.glb` + sıcak `OmniLight3D` ile küçük bir kamp köşesi. Kat 1 ve Kat 2'nin güvenli bir bölgesinde bulunur.
- **Etkileşim Akışı:**
  1. Oyuncu tüccarın `Area3D` alanına girince ekranda `[E] Tüccarla Konuş` ipucu görünür.
  2. `E` tuşuna basınca oyun duraklatılır (`get_tree().paused = true`), fare serbest kalır ve **Tüccar Mağaza Paneli (`MerchantUI.tscn`)** açılır.
  3. Oyuncu yeterli altını varsa yükseltme butonuna tıklar; altın düşer, istatistik anında güncellenir ve HUD yenilenir.
  4. `Esc` veya **Kapat** butonuyla mağaza kapanır, oyun devam eder.

### Temel İstatistik Yükseltmeleri (Her Biri En Fazla 3 Seviye)

| Yükseltme | Seviye Başına Etki | Başlangıç → Maksimum | Seviye Fiyatları (Altın) |
| :--- | :--- | :--- | :---: |
| **Kılıç Bileme (Hasar)** | `+5` Saldırı Hasarı | `25` → `30` → `35` → `40` | `5` / `10` / `15` |
| **Zırh Takviyesi (Max Can)** | `+20` Max HP (+20 anında iyileşme) | `100` → `120` → `140` → `160` | `5` / `10` / `15` |
| **Çevik Adım (Dash)** | `-0.2 sn` Dash Bekleme Süresi | `1.2 sn` → `1.0` → `0.8` → `0.6 sn` | `4` / `8` / `12` |

> **Denge Notu:** Tüm yükseltmeleri maksimuma çıkarmak toplam `84` altın gerektirir; 3 kat boyunca ortalama bir oyuncu `25–45` altın toplayacağından, her turda **Hasar / Can / Çeviklik** arasında anlamlı bir seçim (build tercihi) yapması gerekir.

---

## 6. Düşman Tasarımı

`character-orc.glb` modeli farklı ekipman, ölçek ve doku varyasyonlarıyla **3 düşman arketipine** ayrılır:

| Düşman | Model & Ekipman | Can | Hasar | Ganimet | Davranış (AI) | Durum |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| **Zombi Savaşçı** (`Zombie.tscn`) | `character-orc` + `weapon-sword` | `100` | `15` | `2` Altın | `4.2m` menzilde fark eder, `2.6` hızla kovalar, `1.85m`'de `0.35 sn` hazırlık sonrası saldırır (`1.15 sn` bekleme). | ✅ |
| **Ork Mızrakçı** (`OrcSpearman.tscn`) | `character-orc` + `weapon-spear` | `75` | `18` | `3` Altın | Orta menzilde duraklar, kısa hazırlık sonrası daha uzun menzilli ileri hamle yapar. | ⬜ |
| **Ork Şefi (Mini-Boss)** (`OrcBoss.tscn`) | `1.4x` `character-orc` + `weapon-sword` + `shield-rectangle` (`variation-a`) | `250` | `25` | Anahtar + `10` Altın | 3. katın sonunda yer alır. Ağır kılıç savurması ve yakına hamle saldırısı yapar; üstte Boss can barı görünür. | ⬜ |

### AI Durum Makinesi (`scripts/zombie.gd`)
`IDLE` → (Oyuncu `detect_range` içinde) → `CHASE` → (Saldırı menzilinde) → `WINDUP` → (Vuruş) → `COOLDOWN` → `DEAD` (kırmızı parlama, geri itme, dumanla yok olma ve altın düşürme).

---

## 7. Etkileşimli Objeler ve Tuzaklar

- **Diken Tuzağı (`Trap.tscn`) ✅:** Üzerine basıldığında anında `5` hasar verir; üzerinde durulduğu sürece her `0.65 sn`de bir `5` hasar uygular (kalkanla engellenemez).
- **Anahtar (`Key.tscn`) ve Kilitli Kapı (`Gate.tscn`) ✅:** Anahtar üzerine yürüyünce alınır. Anahtar varken kapıya yaklaşınca otomatik olarak kullanılır ve kapı açılma animasyonuyla açılır (anahtar yoksa `"Kilitli — Anahtar Gerekli"` uyarısı gösterir).
- **Merdiven (`Stairs.tscn`) ✅:** Üzerine gelindiğinde `stairs_reached` sinyaliyle bir sonraki kata geçişi (veya son katta Zafer Ekranı'nı) tetikler.
- **Can İksiri (`Potion.tscn`) & Altın (`Coin.tscn`) ✅:** Yerde döner/süzülür; üzerine yürüyünce toplanıp HUD'ı günceller.
- **Hazine Sandığı (`Chest.tscn`) ✅:** **3 kılıç darbesiyle** kırılır; içinden garantili ganimet (`3–5` Altın + `1` Can İksiri) fırlatır.
- **Kırılabilir Objeler (`Barrel.tscn`, `Pot.tscn`) ✅:** **2 kılıç darbesiyle** kırılır; parçacıklar saçarak rastgele `1–2` Altın veya `%20` ihtimalle İksir düşürür.

---

## 8. Bölüm Yapısı (3 Katlı Mini Oyun Tasarımı)

1. **Kat 1 — Mahzen Girişi (Öğretici Kat)** *(Temeli ✅)*
   - Anlaşılır oda düzeni, diken tuzakları, Zombi Savaşçılar, kırılabilir fıçılar, sandık, NPC Tüccar, anahtar, kilitli kapı ve merdiven.
2. **Kat 2 — Tuzaklı Koridorlar** *(Planlanan)*
   - Dar koridorlar (`wall-narrow`), ritmik diken tuzakları, Zombi Savaşçı + Ork Mızrakçı kombinasyonları, yan odada anahtar ve kat sonu/girişinde NPC Tüccar.
3. **Kat 3 — Ork Şefinin Salonu (Boss Katı)** *(Planlanan)*
   - `variation-a.png` dokusu ile farklı atmosfer, sütunlu (`column`) geniş arena.
   - Ork Şefi yenildiğinde çıkış kapısının anahtarı düşer ve merdivenle **Zafer Ekranı**'na ulaşılır.

---

## 9. Arayüz (UI / HUD)

- **Oyun İçi HUD (`HUD.tscn`) ✅:**
  - Can barı (HP), iksir sayacı (`Q`), altın sayacı, anahtar durumu.
  - *(Eklenecek)* Kat göstergesi (`Kat 1/3`), alt orta etkileşim ipucu (`[E] Tüccarla Konuş`, `[E] Sandığı Aç`), Boss odasında üst orta **Ork Şefi** can barı.
- **Ekranlar:**
  - **Ölüm Ekranı (`GameOver`) & Zafer Ekranı (`Victory`)** (`EndScreen.tscn`) ✅
  - **Ana Menü (`MainMenu.tscn`)** ⬜
  - **Duraklatma Menüsü (`PauseMenu.tscn`, `Esc`)** ⬜
  - **Tüccar Mağaza Paneli (`MerchantUI.tscn`, `E`)** ⬜

---

## 10. Teknik Mimari (Godot 4.7.2)

```text
Godot_Oyun/
├── project.godot
├── GDD.md
├── ROADMAP.md
├── assets/
│   └── mini_dungeon/        # kenney_mini-dungeon.zip içinden GLB + Textures
├── scenes/
│   ├── main/                # Main.tscn
│   ├── player/              # Player.tscn (CharacterBody3D)
│   ├── enemies/             # Zombie.tscn, (OrcSpearman.tscn, OrcBoss.tscn)
│   ├── props/               # Gate.tscn, Stairs.tscn, Trap.tscn, (Chest, Barrel, Pot, Merchant)
│   ├── pickups/             # Coin.tscn, Key.tscn, Potion.tscn
│   ├── levels/              # Level1.tscn, (Level2.tscn, Level3.tscn)
│   └── ui/                  # HUD.tscn, EndScreen.tscn, (MainMenu, PauseMenu, MerchantUI)
└── scripts/                 # GDScript dosyaları (player.gd, zombie.gd, main.gd vb.)
```

### Önemli Godot Bileşenleri & Kalıcı Veri
- **Fizik & Kamera:** `CharacterBody3D` (oyuncu & düşmanlar), `SpringArm3D` + `Camera3D` (3. şahıs kamera), `StaticBody3D` (duvar/zemin/dekor), `Area3D` (saldırı hitbox, tuzak, etkileşim alanı).
- **Sinyaller (Signals):** `health_changed`, `coins_changed`, `potions_changed`, `key_changed`, `player_died`, `gate_opened`, `stairs_reached`, `died` gibi gevşek bağlı sinyaller.
- **Katlar Arası Kalıcı Durum (`Autoload` — `GameState`):** Oyuncunun altınları, iksirleri, mevcut canı ve Tüccar'dan aldığı yükseltme seviyeleri (`damage_level`, `hp_level`, `dash_level`) Kat 1 → Kat 2 → Kat 3 geçişinde kaybolmaması için tek bir `Autoload` scriptinde tutulur (yeni oyun / tekrar dene dendiğinde sıfırlanır).

---

## 11. MVP (3 Katlı Mini Oyun) vs. Sonraki Fazlar (Backlog)

### Mevcut Hedef — 3 Katlı Mini Oyun (Tamamlanacak Kapsam)
- [x] **Faz 1 — Çekirdek Hareket & Savaş:** 3. şahıs kamera, hareket/dash/blok/saldırı, `Zombie.tscn` AI, iksir, altın, anahtar, kapı, tuzak, merdiven, Ölüm & Zafer ekranları.
- [ ] **Faz 2 — Menü, Ganimet & NPC Tüccar:** `MainMenu`, `PauseMenu`, `Chest`, `Barrel`/`Pot`, `GameState` Autoload + `Merchant` NPC & `MerchantUI` (3 temel stat yükseltmesi).
- [ ] **Faz 3 — Kat 2 & Kat 3 (Boss):** Kat 2 (`OrcSpearman` + tuzaklı koridorlar), Kat 3 (`OrcBoss` + `variation-a.png` arena + Boss can barı).
- [ ] **Faz 4 — Cila & Export:** Ses efektleri, kamera sarsıntısı, kırılma parçacıkları, Windows `.exe` export.

### Sonraki Faz / Backlog (Şimdiki Kapsam Dışı — Scope-Creep Koruması)
- Tüccardan **Can İksiri** veya **yeni silah/kalkan** (Mızrak, Dikdörtgen Kalkan) satın alma.
- Geçici güçlendirmeler / buff'lar (ör. tek katlık hız veya hasar iksiri).
- Prosedürel / rastgele oda üretimi (Roguelite modu).
- Kalıcı kayıt sistemi (Save/Load) ve başarımlar (Achievements).
- Hikâye / diyalog sistemi ve NPC lore notları (`CANON.md`).
