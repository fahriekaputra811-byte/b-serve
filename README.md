# B-serve

**Jasa Kreatif, Solusi Digital, dalam Satu Aplikasi.**

B-serve adalah aplikasi marketplace layanan jasa kreatif & digital berbasis Flutter (Desain Grafis, Fotografi, Edit Video, Buat Web, Percetakan, dan Les Privat) dengan pemisahan role **Pembeli**, **Penjual**, dan **Admin**.

## Fitur Utama

- **Autentikasi & Integrasi Firebase**:
  - Registrasi & Login Pembeli/Penjual (Email / No. HP), Lupa Password, dan Logout.
  - Integrasi **Google Sign-In** & **Apple ID** menggunakan `firebase_auth` (`GoogleAuthProvider` & `AppleAuthProvider`).
  - Akun demo cepat langsung di halaman Login:
    - **Admin**: `admin@bserve.id` / `admin123`
    - **Penjual**: `penjual@bserve.id` / `penjual123`
    - **Pembeli**: `user@bserve.id` / `user123`
- **Pembayaran Terhubung (E-Wallet, Bank VA & Template QRIS)**:
  - E-Wallet: DANA, OVO, GoPay, ShopeePay.
  - Virtual Account Bank: BCA, BRI, Mandiri, BNI.
  - **Template Barcode QRIS**: Cukup simpan gambar QRIS Anda di `flutter_assets/images/qris.png` agar otomatis tampil pada halaman pembayaran.
- **Tampilan Khusus Admin (`AdminScreen`)**:
  - Ringkasan omzet terverifikasi & antrean pesanan.
  - Verifikasi pembayaran (`Menunggu Verifikasi` -> `Lunas`).
  - Kontrol status pesanan (`Menunggu` -> `Diproses` -> `Selesai` / `Dibatalkan`) khusus oleh Admin.
  - Persetujuan pendaftaran akun Penjual.
- **Pendaftaran & Dashboard Penjual (`SellerScreen`)**:
  - Daftar sebagai Penjual baru atau upgrade dari akun Pembeli.
  - Tampilan khusus Penjual untuk mengelola katalog jasa (`Tambah Jasa`), memantau pendapatan, dan melihat pesanan masuk.

## Menjalankan Proyek

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
