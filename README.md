# BioPath - Compfest 2026 (Pasukan Kebal Whn Yh)

Ini adalah *repository* utama (Induk) untuk ekosistem aplikasi pengoptimalan logistik dan rantai pasok **BioPath** yang dikembangkan oleh **Pasukan Kebal Whn Yh** untuk Compfest 2026. *Repository* ini bertindak sebagai payung besar yang menggabungkan seluruh mikroservis ke dalam modul *Git Submodules* serta mengelola *environment* Docker secara keseluruhan.

## 🏗️ Struktur Arsitektur (Git Submodules)

Proyek ini terbagi menjadi 3 komponen utama yang masing-masing dikelola dalam *repository* terpisah. Berikut adalah arsitektur direktori dari proyek ini:

- **Frontend (React/Vite)**
  - Folder: `compest-2026-frontend`
  - Repo: [https://github.com/TimSantai/compest-2026-frontend.git](https://github.com/TimSantai/compest-2026-frontend.git)
  - Penjelasan: Menangani antarmuka pengguna (UI), integrasi peta interaktif (Leaflet), simulasi pergerakan *real-time*, dan visualisasi rute.

- **Backend API (Golang)**
  - Folder: `golang-composet-2026-backend`
  - Repo: [https://github.com/TimSantai/compest-2026-backend.git](https://github.com/TimSantai/compest-2026-backend.git)
  - Penjelasan: Menangani REST API, autentikasi (*API Key*), penyimpanan status simulasi (Redis), serta komunikasi *telemetry* dan menjembatani *frontend* dengan AI Engine.

- **AI Optimization Engine (Python/FastAPI)**
  - Folder: `compfest-18-ai`
  - Repo: [https://github.com/TimSantai/compfest-18-ai.git](https://github.com/TimSantai/compfest-18-ai.git)
  - Penjelasan: Menjalankan algoritma pengoptimalan VRP (Vehicle Routing Problem), kalkulasi *routing* multi-kendaraan, dan simulasi penyesuaian rute saat anomali *(Reroute)*.

---

## 🚀 Cara Instalasi & Kloning

Karena proyek ini menggunakan fitur **Git Submodules**, sangat disarankan untuk melakukan *clone* menggunakan *flag* `--recursive`.

```bash
# Kloning repo utama beserta seluruh submodules-nya
git clone --recursive https://github.com/TimSantai/compfest-2026.git

# Masuk ke direktori
cd compfest-2026
```

> ⚠️ **PENTING (Lupa Pull Submodule?):** 
> Jika Anda sudah melakukan `git clone` biasa (tanpa `--recursive`) atau setelah melakukan `git pull` mendapati folder backend/frontend/ai kosong, **WAJIB** jalankan perintah ini untuk mengunduh kode submodulenya:
> ```bash
> git submodule update --init --recursive
> ```

---

## 🐳 Cara Menjalankan (Docker Compose)

Pastikan mesin Anda sudah menginstal **Docker** dan **Docker Compose**. Proyek ini sudah dilengkapi dengan berkas `docker-compose.yml` untuk mempermudah eksekusi seluruh komponen dalam satu perintah.

1. Sesuaikan variabel *environment* jika dibutuhkan dengan meng-*copy* `.env.example` menjadi `.env` pada folder backend.
2. Jalankan perintah Docker Compose di *root* proyek:
   ```bash
   sudo docker compose up -d --build
   ```
3. Perintah tersebut akan mengaktifkan infrastruktur berikut:
   - **PostgreSQL** & **Redis** (Database & Cache)
   - **AI Engine API** (Python) di port `8000`
   - **Golang Backend API** di port `8080`
   - **Frontend App** (Silakan jalankan secara terpisah menggunakan `npm run dev` pada foldernya, atau akses port yang disediakan di file compose).

---

## 📦 Mengelola Submodules

Bila Anda ingin menarik (*pull*) pembaruan (*updates*) terbaru dari *branch* utama setiap komponen (Frontend, Backend, AI), jalankan perintah ini di dalam *root repository*:

```bash
git submodule update --remote --merge
```

Bila Anda melakukan perubahan pada *folder* *frontend*, *backend*, atau *ai*, commit perubahan tersebut di masing-masing direktori submodule-nya, tekan `push` ke repo yang bersangkutan, baru kemudian *commit* & *push* referensi submodule tersebut dari *repo* induk ini.

---
Dikembangkan dengan ❤️ oleh **Pasukan Kebal Whn Yh**.
