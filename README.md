# Dungeon Master

**Godot 4.8** ile geliştirilen, düşük poligonlu (low-poly) **üçüncü şahıs (Third-Person) 3D Aksiyon Dungeon Crawler** oyunu.

## Özellikler

- **Üçüncü Şahıs Kamera ve Hareket:** Fare ile dönebilen `SpringArm3D` kamera, yürüme, zıplama ve `Dash` (atılma).
- **Yakın Dövüş Sistemi:** Kılıç saldırısı, kalkan bloklama, düşman geri itme (knockback), hasar sayıları ve vuruş efektleri.
- **Zindan Keşfi & Etkileşim:** Kırılabilir fıçı, çömlek ve sandıklar; diken tuzakları; anahtar ile açılan kilitli kapı ve çıkış merdiveni.
- **NPC Tüccar & Yükseltme Sistemi:** Zindandan toplanan altınlarla saldırı hasarı, maksimum can ve dash bekleme süresi yükseltmeleri.
- **İksir & HUD:** Animasyonlu can iksiri içme, anlık can/altın/iksir/anahtar arayüzü, ana menü ve oyun sonu ekranları.

## Kontroller

| Tuş | Aksiyon |
| --- | --- |
| `WASD` / Yön Tuşları | Hareket |
| `Fare` | Kamera döndürme |
| `Space` | Zıplama |
| `Sol Tık` / `J` | Saldırı |
| `Sağ Tık` / `K` | Kalkan Blok |
| `Shift` | Dash |
| `Q` / `1` | Can İksiri İç |
| `E` | Etkileşim (Tüccar) |
| `Esc` | Fare İmleci / Kapat |

## Çalıştırma

1. **Godot Engine 4.8** (Forward Plus) sürümünü açın.
2. **Import** seçeneğiyle bu klasördeki `project.godot` dosyasını seçin.
3. **`F5`** tuşuna basarak oyunu başlatın.

## Proje Yapısı

```text
├── assets/          # 3D modeller ve dokular (Kenney Mini Dungeon & Mini Characters)
├── docs/            # GDD ve yol haritası (ROADMAP)
├── scenes/          # Oyun sahneleri (player, enemies, levels, props, pickups, ui)
├── scripts/         # Typed GDScript dosyaları
└── project.godot    # Godot 4.8 proje ayarları
```

## Varlıklar & Teşekkür

- 3D modeller ve dokular: [Kenney](https://kenney.nl/) (*Mini Dungeon* & *Mini Characters*, CC0 1.0 Universal).
