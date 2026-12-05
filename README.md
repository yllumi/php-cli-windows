# PHP CLI dan Composer untuk Windows

Paket ini memasang PHP CLI x64 NTS, Composer, dan ekstensi Redis untuk pengguna Windows saat ini. PHP 8.4 mengambil patch release terbaru dari indeks resmi PHP Windows. Redis 6.3.0 memakai build PECL Windows yang sesuai dengan PHP 8.4 NTS VS17 x64.

## Isi paket

- `Install-PhpCli.ps1`: mengunduh PHP, Redis, dan Composer; memverifikasi SHA-256 arsip PHP dan SHA-384 installer Composer; mengaktifkan ekstensi; lalu menambahkan PHP dan Composer ke PATH pengguna.
- `setup-path.ps1`: menambahkan ulang direktori PHP dan Composer ke PATH dengan aman, tanpa menggandakan entri.
- `setup-path.sh`: memanggil `setup-path.ps1` dari Git Bash.
- `Enable-PhpExtension.ps1`: mengaktifkan ekstensi tambahan jika DLL ekstensi sudah tersedia dan cocok dengan build PHP ini.

Ekstensi yang langsung diaktifkan: `bcmath`, `curl`, `exif`, `fileinfo`, `gd`, `gettext`, `intl`, `mbstring`, `mysqli`, `openssl`, `pdo_mysql`, `pdo_sqlite`, `soap`, `sockets`, `sodium`, `sqlite3`, `zip`, `redis`, dan OPcache untuk CLI.

## Persyaratan

- Windows 64-bit.
- Koneksi internet untuk mengunduh PHP, Redis, dan Composer.
- Microsoft Visual C++ Redistributable 2015–2022 x64. Jika belum tersedia, instal dari Microsoft; ini mungkin dibutuhkan untuk menjalankan PHP.

## Instalasi

1. Buka PowerShell pada folder paket.
2. Jalankan:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\Install-PhpCli.ps1
   ```

3. Setelah proses selesai, tutup lalu buka kembali PowerShell.
4. Pastikan program dan ekstensi Redis tersedia:

   ```powershell
   php -v
   php -m
   php --ri redis
   composer --version
   ```

Lokasi default adalah `%LOCALAPPDATA%\Programs\PhpCli`. Instalasi ini untuk pengguna saat ini dan biasanya tidak memerlukan hak Administrator. Untuk memilih lokasi lain:

```powershell
.\Install-PhpCli.ps1 -InstallDir 'D:\Tools\PhpCli'
```

Gunakan `-InstallDir` yang sama saat menjalankan skrip lain, misalnya:

```powershell
.\Enable-PhpExtension.ps1 -Name curl -InstallDir 'D:\Tools\PhpCli'
```

## Menggunakan PHP dan Composer

Perintah PHP tersedia dari PowerShell mana pun:

```powershell
php -v
php -m
php --ri redis
php script.php
```

Composer tersedia sebagai `composer`:

```powershell
composer --version
composer init
composer install
composer require vendor/package
```

## Menambahkan atau mengaktifkan ekstensi

Jalankan `Enable-PhpExtension.ps1` dengan nama ekstensi. Contoh, untuk mengaktifkan ekstensi yang DLL-nya sudah ada di folder `php\ext`:

```powershell
.\Enable-PhpExtension.ps1 -Name curl
```

Nama `php_curl.dll` juga diterima. Setelah aktif, buka terminal baru jika diperlukan dan periksa:

```powershell
php --ri curl
php -m
```

Skrip akan menambahkan pengaturan ke `php.ini` secara idempoten, kemudian meminta PHP memuat ekstensi tersebut. Untuk ekstensi yang belum memiliki DLL di `php\ext`, skrip berhenti dengan pesan yang jelas: unduh dahulu build Windows yang benar, letakkan `php_<nama>.dll` di `<InstallDir>\php\ext`, lalu jalankan kembali perintahnya.

DLL ekstensi harus cocok dengan versi PHP, arsitektur x64, NTS/TS, serta toolchain VS17. Tidak semua ekstensi memiliki paket Windows prebuilt; untuk ekstensi eksternal, ikuti sumber resmi ekstensi tersebut. Jangan menggunakan DLL dari build PHP atau sumber yang tidak tepercaya.

## Memperbarui PATH

Installer otomatis mengatur PATH pengguna. Jika perlu mengulanginya dari Git Bash:

```bash
bash ./setup-path.sh
```

Skrip `.sh` membutuhkan `powershell.exe` yang tersedia di PATH. Untuk instalasi pada lokasi khusus, jalankan dari PowerShell:

```powershell
.\setup-path.ps1 -InstallDir 'D:\Tools\PhpCli'
```

Perubahan PATH berlaku untuk terminal baru.

## Catatan

- Composer terbaru diunduh saat installer dijalankan dan signature SHA-384-nya diverifikasi.
- PHP yang dipasang adalah PHP CLI; paket ini tidak memasang atau mengonfigurasi server web.
