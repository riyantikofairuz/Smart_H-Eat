<p align="center">
  <img src=".github/assets/SmartHeat.gif" alt="Smart H-EAT Banner" width="650" />
</p>

# SMART H-EAT — Sistem Pembayaran Digital Mesin Penjualan Makanan Panas Otomatis

Repositori proyek **SMART H-EAT** untuk mata kuliah *Project-Based Learning* (**PBL TRPL-313**, Politeknik Negeri Batam). Sistem ini menghubungkan aplikasi **Customer Kiosk** dan **Panel Operator** berbasis Flutter dengan **Backend REST API** Laravel yang terintegrasi pembayaran **QRIS Dinamis Midtrans**.

---

## Ringkasan Fitur Utama

- **Customer Kiosk (Pembeli)**
  - Layar siaga (*screensaver*) video promosi yang langsung masuk ke katalog saat disentuh.
  - Katalog makanan berdasarkan kategori dengan tampilan responsif, deskripsi menu, dan informasi sisa stok.
  - Alur beli langsung 1 porsi per transaksi (*direct checkout*) dengan konfirmasi pesanan dan kode **QRIS Dinamis**.
  - Pemantauan status pembayaran otomatis hingga berhasil, dibatalkan, atau melewati batas waktu.
- **Panel Operator (Pengelola Mesin)**
  - Login aman menggunakan token **Laravel Sanctum**.
  - Dashboard ringkas untuk memantau status stok, pendapatan harian, porsi terjual, dan suhu mesin.
  - Manajemen menu, kategori, pengaturan harga jual, serta pembaruan stok slot mesin.
  - Laporan penjualan harian, mingguan, dan bulanan.
- **Backend & Pembayaran**
  - Pembuatan QRIS dinamis dan verifikasi *webhook* melalui **Midtrans Core API**.
  - Reservasi dan pemotongan stok otomatis saat pesanan dibayar, serta pengembalian stok bila pesanan batal atau kedaluwarsa.
  - Endpoint perintah pengeluaran makanan untuk integrasi perangkat mesin.

---

## Struktur Proyek & Teknologi

- **`backend/`** — REST API menggunakan **Laravel 13 (PHP 8.3)**, **Laravel Sanctum**, **MySQL 8.0**, dan integrasi **Midtrans Core API**.
- **`mobile/`** — Aplikasi **Flutter** (target **Android & Web**) yang mencakup Mode Customer (Kiosk) dan Mode Operator dalam satu proyek.
- **`docker/` & `docker-compose.yml`** — Lingkungan pengembangan opsional menggunakan Docker (Nginx, PHP-FPM, MySQL, phpMyAdmin).

---

## Cara Menjalankan Secara Singkat

### 1. Backend (Laravel)

**Via Laragon / Lokal:**
```sh
cd backend
composer install
cp .env.example .env
php artisan key:generate
```
Atur koneksi database serta kredensial `MIDTRANS_*` di `backend/.env`, lalu jalankan migrasi beserta data awal dan nyalakan server:
```sh
php artisan migrate --seed
php artisan serve
```

**Via Docker (Opsional):**
```sh
cp backend/.env.example backend/.env
docker compose up -d --build
docker compose exec php composer install
docker compose exec php php artisan key:generate
docker compose exec php php artisan migrate --seed
```
Layanan Docker dapat diakses di `http://localhost:8080` (API) dan `http://localhost:8081` (phpMyAdmin).

### 2. Aplikasi Mobile & Web (Flutter)

```sh
cd mobile
flutter pub get
flutter run
```

---

## Anggota Tim (PBL-TRPL313)

- **Zakki Zakwan Adysti** — 4342501063
- **Kemas Muhammad Alif Bisyafa Basunjaya** — 4342501068
- **Faiz Annabil** — 4342501071
- **Faizal Kahfi Lubis** — 4342501077
- **Martunis Tks** — 4342501080
- **Muhammad Akbar Fairuz Riyantiko** — 4342501090
