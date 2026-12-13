# Dungeon Master — Oynanabilir Mini Oyun Yol Haritası

Bu yol haritası, elindeki mevcut **Dungeon Master** prototipini baştan sona oynanabilen (başlangıç → savaş & keşif → kazanma / kaybetme → yeniden oyna) eksiksiz bir **3D mini zindan oyununa** dönüştürmek için önceliklendirilmiş (Priority) adımlardan oluşur.

---

## Öncelik Seviyeleri (Priority)

| Öncelik | Anlamı | Ne Zaman Yapılmalı? |
| :--- | :--- | :--- |
| **`P0` — Kritik** | Oynanabilir mini oyun döngüsü (ölme, kazanma, düşman tehlikesi) için **olmazsa olmaz** | **Hemen şimdi (ilk sıra)** |
| **`P1` — Yüksek** | Mini oyunu tatmin edici ve eksiksiz hissettiren temel etkileşimler ve menüler | `P0` biter bitmez |
| **`P2` — Orta** | Tek odalı mini oyunu 3 katlı kısa bir maceraya dönüştüren içerik genişletmeleri | Temel mini oyun tamamlanınca |
| **`P3` — Düşük** | Ses efektleri, ekstra görsel cila ve dağıtım (`.exe` export) | Son dokunuş aşamasında |

---

## Kalan İşler — Önceliğe Göre Hızlı Özet

| Öncelik | Görev | Bölüm | Durum |
| :---: | :--- | :--- | :---: |
| **`P0`** | Ölüm Ekranı (`GameOver`) + Tekrar Dene | Adım 4 | ✅ Sprint 1 |
| **`P0`** | Merdiven (`Stairs.tscn`) ile Kazanma / Bölüm Geçişi + Zafer Ekranı (`Victory`) | Adım 3 & 4 | ✅ Sprint 1 |
| **`P0`** | Zombi Yapay Zekâsı (Takip + Oyuncuya Saldırı + Altın Düşürme) | Adım 2 | ✅ Sprint 1 |
| **`P1`** | Ana Menü (`MainMenu.tscn`) ve Duraklatma Menüsü (`Esc`) | Adım 4 | ⬜ Sprint 2 |
| **`P1`** | Sandık (`Chest.tscn`) 3 Vuruşla Kırma + Ödül Verme | Adım 3 | ✅ Sprint 2 |
| **`P1`** | Kırılabilir Fıçı & Çömlek (`Barrel.tscn`, `Pot.tscn` — 2 Vuruş) + Ganimet Düşürme | Adım 3 | ✅ Sprint 2 |
| **`P2`** | Kat 2 — Tuzaklı Koridorlar + Ork Mızrakçı | Adım 5 | ⬜ Sprint 3 |
| **`P2`** | Kat 3 — Ork Şefi Boss Arenası (`variation-a.png`) | Adım 5 | ⬜ Sprint 3 |
| **`P3`** | Ses Efektleri (kılıç, vuruş, altın, kapı, iksir, hasar) | Adım 6 | ⬜ Sprint 4 |
| **`P3`** | Görsel Cila (kamera sarsıntısı, meşale titremesi, kırılma parçacıkları) | Adım 6 | ⬜ Sprint 4 |
| **`P3`** | Windows Export (`.exe`) | Adım 6 | ⬜ Sprint 4 |

---

## Mevcut Durum (Tamamlananlar)
- [x] Godot 4.7.2 proje kurulumu, 30 GLB model ve 2 doku importu
- [x] 3. şahıs (`SpringArm3D`) kamera + WASD hareket, Dash, Blok ve Saldırı animasyonları
- [x] Sağ ele kılıç (`weapon-sword`) ve sol ele kalkan (`shield-round`) bağlantısı
- [x] 1. Kat zindan odası ve tüm katı objelerde çarpışma (collision)
- [x] Toplanabilir altınlar (`Coin.tscn`), iksirler (`Potion.tscn`) ve HUD göstergeleri
- [x] `Q` ile iksir içme animasyonu + karakter üstünden yükselen yeşil `+` iyileşme efektleri
- [x] Toplanabilir anahtar (`Key.tscn`) ve yaklaşınca anahtarı otomatik kullanıp açılan kapı (`Gate.tscn`)
- [x] Diken tuzağı (`Trap.tscn`) — üstünden geçerken ve üzerinde durdukça 5'er can azaltma

---

## Adım 1 — Gerçek Savaş Sistemi (Oyuncu Vuruş & Hasar) ✅
**Hedef:** Kılıç salladığında önündeki düşmanlara ve kırılabilir eşyalara gerçekten hasar verebilmek.

- [x] **[P0]** **Kılıç Hitbox (`Area3D`):** `Player.tscn` içinde oyuncunun ön tarafına saldırı anında aktif olan `AttackHitbox` eklendi.
- [x] **[P0]** **Hasar Arayüzü:** `Zombie.tscn` (100 HP, vuruş başına -25 HP) için ortak `take_damage(amount)` fonksiyonu tanımlandı.
- [x] **[P1]** **Vuruş Hissi (Game Feel):** Kırmızı parlama, `-25` hasar yazısı, geri itme ve 0 HP'de 3D dumanla yok olma eklendi.

---

## Adım 2 — Çalışan Zombi / Ork Yapay Zekâsı (AI) ✅
**Hedef:** Zombinin yalnızca beklemesi yerine oyuncuyu görüp kovalaması ve saldırması.

- [x] **[P0]** **Zombi Sahnesi & Can Barı (`scenes/enemies/Zombie.tscn`):** 100 HP, kafası üstünde canlı can barı/yazısı ve 0 HP'de dumanla yok olma tamamlandı.
- [x] **[P0]** **Takip & Saldırı Durum Makinesi (`Idle → Chase → Attack`):**
  - `Idle`: Oyuncu algılama menziline (7.5m) girene kadar bekler.
  - `Chase`: Oyuncuya doğru dönüp yürür (`walk` animasyonu).
  - `Attack`: Yaklaşınca (1.85m) kısa hazırlık sonrası kılıç savurur ve 15 hasar verir (kalkan blok aktifse hasar %70 azalır).
- [x] **[P1]** **Ölünce Ganimet Düşürme & Silah:** Zombi sağ elinde kılıç taşır, yok olunca yere 2 `Coin` düşürür.

---

## Adım 3 — Etkileşimli Zindan Objeleri (Oynanış Döngüsü)
**Hedef:** Odadaki tüm objelerin gerçek mini oyun mekaniğine bağlanması.

- [x] **[P0]** **Anahtar (`Key.tscn`) & İksir (`Potion.tscn`) Toplama:** Üzerine yürüyünce alınıyor; HUD güncelleniyor.
- [x] **[P0]** **Diken Tuzağı (`Trap.tscn`):** Üzerinden geçerken ve üzerinde durulduğu sürece 5'er can azaltıyor.
- [x] **[P0]** **Kilitli Kapı (`Gate.tscn`) Açılma:** Anahtar varken yaklaşınca anahtar otomatik kullanılıyor ve kapı açılma animasyonu oynuyor.
- [x] **[P0]** **Merdiven (`Stairs.tscn`) Geçişi:** Açılan kapıdan geçip merdivene ulaşınca zafer ekranını tetikliyor.
- [x] **[P1]** **Sandık (`Chest.tscn`):** 3 kılıç darbesiyle kırılıyor ve içinden `3–5` Altın + `1` Can İksiri fırlatıyor.
- [x] **[P1]** **Kırılabilir Fıçı & Çömlek (`Barrel.tscn`, `Pot.tscn`):** 2 kılıç darbesiyle kırılıyor, parçacıklar saçarak `1–2` `Coin` veya `%20` ihtimalle `Potion` düşürüyor.

---

## Adım 4 — Kazanma, Kaybetme ve Menü Döngüsü
**Hedef:** Oyunun gerçek bir başı ve sonu olması (tam oynanabilir mini oyun sınırı!).

- [x] **[P0]** **Ölüm Ekranı (`GameOver`):** Oyuncunun canı `0` olunca `die` animasyonu oynuyor, fare serbest kalıyor ve **Tekrar Dene** butonu geliyor.
- [x] **[P0]** **Zafer Ekranı (`Victory`):** Kapıdan çıkıp merdivene ulaşınca toplanan altın, kalan can & süre özetiyle **Zindandan Kaçtın / Tekrar Oyna** ekranı açılıyor.
- [ ] **[P1]** **Ana Menü (`MainMenu.tscn`):** `DUNGEON MASTER` başlığı, **Oyna** ve **Çıkış** butonları.
- [ ] **[P1]** **Duraklatma Menüsü (`Esc`):** Oyunu donduran (`get_tree().paused = true`) Devam / Yeniden Başlat / Ana Menü penceresi.

---

## Adım 5 — İçerik Genişletme (2. ve 3. Kat + Ork Şefi)
**Hedef:** Tek odalı mini oyunu 3 katlı kısa bir maceraya çıkarmak.

- [ ] **[P2]** **Kat 2 (Tuzaklı Koridorlar):** Daha geniş harita, 2 Zombi Savaşçı + 1 Mızrakçı (`weapon-spear`), tuzaklı geçit ve yan odada anahtar.
- [ ] **[P2]** **Kat 3 (Ork Şefi Boss Odası):** `variation-a.png` renk paletli arena, 1.4x ölçekli **Ork Şefi** (`shield-rectangle` + üstte Boss can barı). Şef yenilince anahtar düşer ve zafer kapısı açılır.

---

## Adım 6 — Cila & Paylaşım (Ses, Efekt & Export)
**Hedef:** Oyunu paylaşılabilir ve keyifli hale getirmek.

- [ ] **[P3]** **Ses Efektleri:** Kılıç savurma, vuruş, altın toplama, fıçı kırılma, kapı açılma, diken hasarı ve iksir içme sesleri.
- [ ] **[P3]** **Görsel Geri Bildirim:** Hafif kamera sarsıntısı (vuruş/hasar anında), meşale ışığı titremesi, kırılma parçacıkları (`GPUParticles3D`).
- [ ] **[P3]** **Windows Export (`.exe`):** Godot Export ile tek klasörde paylaşılabilir çalıştırılabilir sürüm alma.

---

## Önerilen Uygulama Sırası
1. **Önce tüm `P0` maddeleri (3 görev):** Ölüm Ekranı + Merdiven/Zafer Ekranı + Zombi Takip/Saldırı AI → *Bittiği anda baştan sona oynanabilir mini oyun hazır!*
2. **Sonra `P1` maddeleri:** Ana Menü, Duraklatma, Sandık ve Kırılabilir Fıçı/Çömlekler.
3. **Ardından `P2` → `P3`:** 2. ve 3. Katlar, Boss, ses efektleri ve `.exe` çıkışı.
