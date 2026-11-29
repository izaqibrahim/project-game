# UTS Pemrograman Game (IN-47347) - Godot 4

- **Nama:** Muhammad Izzaq Ibrahim
- **NIM:** [Isi NIM Lengkap Anda] (Digit terakhir: 5)
- **Varian Tugas:** Digit Terakhir NIM 4–5 (Collectible: Apel, Efek: HP bertambah 1 dengan maksimum 5, HUD: Label `"HP: n/5"` di pojok kiri atas)

## Kontrol Permainan
- **W / A / S / D** atau **Tombol Panah**: Berjalan mengikuti arah sudut pandang kamera
- **Shift (Tahan)**: Berlari (*Sprint*)
- **Spasi (Space)**: Melompat
- **Mouse / Scroll Wheel**: Memutar sudut kamera 360° & zoom jarak kamera (kamera juga otomatis menyelaraskan arah secara fleksibel saat berjalan)
- **Q / E**: Memutar kamera ke kiri / kanan secara manual menggunakan keyboard
- **M**, **Tab**, atau **ESC**: Membuka / menutup menu Settings (atur volume slider bus `SFX`)

## Daftar Script (`.gd`) yang Ditambahkan / Diubah
1. `collectible_base.gd` — Kelas induk (`CollectibleBase`) untuk penerapan prinsip *inheritance* dan *signal* pada objek collectible.
2. `apple.gd` — Script *reusable* (`CollectibleApple`) untuk scene `apple.tscn` yang mendeteksi kolisi dengan Player melalui `Area3D`, memulihkan `+1 HP` (maksimum 5), memutar efek suara pada bus `"SFX"`, dan menghapus objek dari *scene tree* (`queue_free()`) saat diambil.
3. `player.gd` — Mengatur pergerakan jalan & lari 3D berbasis arah kamera dengan akselerasi/friksi mulus, kamera orbit fleksibel (`SpringArm3D` + kontrol Mouse/Q-E + *auto-follow*), enkapsulasi variabel status `_hp`, fungsi publik `heal()` dan `get_hp()`, serta emisi sinyal `hp_changed`.
4. `hud.gd` — Menampilkan elemen HUD `"HP: n/5"` di pojok kiri atas dengan *anchor* responsif menggunakan `ui_theme.tres` dan mengelola slider volume bus `"SFX"` pada panel Settings.
5. `world.gd` — Menghubungkan sinyal `hp_changed` dari `Player` ke `HUD` secara *decoupled* pada scene utama `world.tscn`.
