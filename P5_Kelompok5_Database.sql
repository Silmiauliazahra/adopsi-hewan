-- ============================================================
-- 1. STRUKTUR TABEL, INDEX, FUNCTION & TRIGGER
-- ============================================================
-- CREATE DATABASE adopsi_hewan;  -- jalankan sekali secara terpisah, lalu sambungkan ke database ini

CREATE TABLE SHELTER (
    ID_Shelter         VARCHAR(10)  PRIMARY KEY,
    Nama_Shelter       VARCHAR(100) NOT NULL UNIQUE,
    Alamat             VARCHAR(200) NOT NULL,
    No_Telepon         VARCHAR(15)  NOT NULL CHECK (No_Telepon ~ '^[0-9]{10,15}$'),
    Kapasitas_Maksimum INT          NOT NULL CHECK (Kapasitas_Maksimum > 0)
);

CREATE TABLE PETUGAS (
    ID_Petugas    VARCHAR(10)  PRIMARY KEY,
    Nama_Petugas  VARCHAR(100) NOT NULL,
    Jabatan       VARCHAR(10)  NOT NULL CHECK (Jabatan IN ('Medis','Admin')),
    No_Telepon    VARCHAR(15)  NOT NULL CHECK (No_Telepon ~ '^[0-9]{10,15}$'),
    Username      VARCHAR(50)  NOT NULL UNIQUE,
    Password_Hash VARCHAR(255) NOT NULL,
    ID_Shelter    VARCHAR(10)  NOT NULL REFERENCES SHELTER(ID_Shelter) ON DELETE RESTRICT
);

CREATE TABLE HEWAN (
    ID_Hewan      VARCHAR(10)  PRIMARY KEY,
    Nama_Hewan    VARCHAR(100) NOT NULL,
    Jenis_Kelamin VARCHAR(10)  NOT NULL CHECK (Jenis_Kelamin IN ('Jantan','Betina')),
    Status_Adopsi VARCHAR(10)  NOT NULL DEFAULT 'Tersedia'
                  CHECK (Status_Adopsi IN ('Tersedia','Proses','Diadopsi')),
    Umur_Bulan    INT          NOT NULL CHECK (Umur_Bulan >= 0),
    ID_Shelter    VARCHAR(10)  NOT NULL REFERENCES SHELTER(ID_Shelter) ON DELETE RESTRICT
);

CREATE TABLE KUCING (
    ID_Hewan     VARCHAR(10) PRIMARY KEY REFERENCES HEWAN(ID_Hewan) ON DELETE RESTRICT,
    Panjang_Bulu VARCHAR(10) NOT NULL CHECK (Panjang_Bulu IN ('Short','Medium','Long'))
);

CREATE TABLE ANJING (
    ID_Hewan     VARCHAR(10) PRIMARY KEY REFERENCES HEWAN(ID_Hewan) ON DELETE RESTRICT,
    Ukuran_Tubuh VARCHAR(10) NOT NULL CHECK (Ukuran_Tubuh IN ('Small','Medium','Large'))
);

CREATE TABLE PEMERIKSAAN (
    ID_Pemeriksaan      VARCHAR(10) PRIMARY KEY,
    Tanggal_Pemeriksaan DATE        NOT NULL CHECK (Tanggal_Pemeriksaan <= CURRENT_DATE),
    Hasil_Diagnosis     TEXT        NOT NULL,
    Tindakan_Medis      TEXT        NOT NULL,
    ID_Hewan            VARCHAR(10) NOT NULL REFERENCES HEWAN(ID_Hewan) ON DELETE RESTRICT,
    ID_Petugas          VARCHAR(10) NOT NULL REFERENCES PETUGAS(ID_Petugas) ON DELETE RESTRICT
);

CREATE TABLE RIWAYAT_VAKSIN (
    ID_Hewan       VARCHAR(10) NOT NULL REFERENCES HEWAN(ID_Hewan) ON DELETE RESTRICT,
    Tanggal_Vaksin DATE        NOT NULL,
    Jenis_Vaksin   VARCHAR(50) NOT NULL,
    PRIMARY KEY (ID_Hewan, Tanggal_Vaksin, Jenis_Vaksin)
);

CREATE TABLE CALON_ADOPTER (
    ID_Adopter   VARCHAR(10)  PRIMARY KEY,
    NIK          CHAR(16)     NOT NULL UNIQUE CHECK (NIK ~ '^[0-9]{16}$'),
    Nama_Adopter VARCHAR(100) NOT NULL,
    Alamat       VARCHAR(200) NOT NULL,
    No_Telepon   VARCHAR(15)  NOT NULL UNIQUE CHECK (No_Telepon ~ '^[0-9]{10,15}$'),
    Pekerjaan    VARCHAR(50)  NOT NULL
);

CREATE TABLE PENGAJUAN_ADOPSI (
    ID_Pengajuan      VARCHAR(10) PRIMARY KEY,
    Tanggal_Pengajuan DATE        NOT NULL,
    Status_Pengajuan  VARCHAR(10) NOT NULL DEFAULT 'Pending'
                      CHECK (Status_Pengajuan IN ('Pending','Ditolak','Disetujui')),
    Alasan_Adopsi     TEXT        NOT NULL,
    ID_Adopter        VARCHAR(10) NOT NULL REFERENCES CALON_ADOPTER(ID_Adopter) ON DELETE RESTRICT,
    ID_Hewan          VARCHAR(10) NOT NULL REFERENCES HEWAN(ID_Hewan) ON DELETE RESTRICT
);

CREATE TABLE SERAH_TERIMA (
    ID_Serah_Terima      VARCHAR(10) PRIMARY KEY,
    Tanggal_Adopsi_Final DATE        NOT NULL,
    Catatan_Serah_Terima TEXT        NOT NULL,
    ID_Pengajuan         VARCHAR(10) NOT NULL UNIQUE
                         REFERENCES PENGAJUAN_ADOPSI(ID_Pengajuan) ON DELETE RESTRICT
);

CREATE INDEX idx_hewan_status_adopsi ON HEWAN (Status_Adopsi);
CREATE INDEX idx_hewan_id_shelter    ON HEWAN (ID_Shelter);
CREATE INDEX idx_pengajuan_status    ON PENGAJUAN_ADOPSI (Status_Pengajuan);

CREATE OR REPLACE FUNCTION fn_cek_serah_terima()
RETURNS TRIGGER AS $$
DECLARE
    v_status  VARCHAR(10);
    v_tanggal DATE;
BEGIN
    -- Ambil status dan tanggal dari pengajuan yang dirujuk
    SELECT Status_Pengajuan, Tanggal_Pengajuan
      INTO v_status, v_tanggal
      FROM PENGAJUAN_ADOPSI
     WHERE ID_Pengajuan = NEW.ID_Pengajuan;

    -- C-09: pengajuan harus berstatus Disetujui
    IF v_status IS DISTINCT FROM 'Disetujui' THEN
        RAISE EXCEPTION 'C-09: serah terima hanya boleh dibuat dari pengajuan berstatus Disetujui (status sekarang: %)', v_status;
    END IF;

    -- C-10: tanggal serah terima tidak boleh lebih awal dari tanggal pengajuan
    IF NEW.Tanggal_Adopsi_Final < v_tanggal THEN
        RAISE EXCEPTION 'C-10: Tanggal_Adopsi_Final (%) tidak boleh lebih awal dari Tanggal_Pengajuan (%)', NEW.Tanggal_Adopsi_Final, v_tanggal;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_cek_serah_terima
BEFORE INSERT OR UPDATE ON SERAH_TERIMA
FOR EACH ROW
EXECUTE FUNCTION fn_cek_serah_terima();


-- ============================================================
-- 2. DATA AWAL (INSERT)
-- ============================================================

-- 1. SHELTER
INSERT INTO SHELTER (ID_Shelter, Nama_Shelter, Alamat, No_Telepon, Kapasitas_Maksimum) VALUES
('S01', 'Shelter Sayang Satwa', 'Jl. Raya Bogor No. 10', '0251123456', 3),
('S02', 'Rumah Kucing Bogor', 'Jl. Pajajaran No. 22', '0251654321', 15),
('S03', 'Safe Paws Depok', 'Jl. Margonda Raya 12', '0218889990', 20),
('S04', 'Happy Tails Jakarta', 'Jl. Kemang Raya 5', '0217776660', 10),
('S05', 'Hope Animal Rescue', 'Jl. Sudirman 88', '0215554440', 12);

-- 2. PETUGAS (3 Medis, 2 Admin)
INSERT INTO PETUGAS (ID_Petugas, Nama_Petugas, Jabatan, No_Telepon, Username, Password_Hash, ID_Shelter) VALUES
('P01', 'Dewi Lestari', 'Medis', '081211110001', 'dewimedis', 'hash123', 'S01'),
('P02', 'Andi Pratama', 'Admin', '081211110002', 'andiadmin', 'hash123', 'S01'),
('P03', 'Budi Santoso', 'Medis', '081211110003', 'budimedis', 'hash123', 'S02'),
('P04', 'Siti Aminah', 'Admin', '081211110004', 'sitiadmin', 'hash123', 'S03'),
('P05', 'Rina Melati', 'Medis', '081211110005', 'rinamedis', 'hash123', 'S04');

-- 3. HEWAN
-- Status mengikuti pengajuan: Disetujui -> Diadopsi, Pending -> Proses, sisanya Tersedia.
-- S01 (kapasitas 3) terisi 2 hewan aktif (H02, H03), hampir penuh.
INSERT INTO HEWAN (ID_Hewan, Nama_Hewan, Jenis_Kelamin, Status_Adopsi, Umur_Bulan, ID_Shelter) VALUES
('H01', 'Mochi', 'Betina', 'Diadopsi', 24, 'S01'),
('H02', 'Bruno', 'Jantan', 'Proses', 12, 'S01'),
('H03', 'Luna', 'Betina', 'Tersedia', 6, 'S01'),
('H04', 'Milo', 'Jantan', 'Tersedia', 8, 'S02'),
('H05', 'Bella', 'Betina', 'Diadopsi', 36, 'S03'),
('H06', 'Oreo', 'Jantan', 'Diadopsi', 5, 'S04'),
('H07', 'Simba', 'Jantan', 'Diadopsi', 15, 'S05'),
('H08', 'Ciko', 'Jantan', 'Diadopsi', 4, 'S02'),
('H09', 'Nala', 'Betina', 'Tersedia', 7, 'S03'),
('H10', 'Bochi', 'Jantan', 'Tersedia', 10, 'S04');

-- 4. KUCING dan ANJING (tiap hewan hanya di salah satu)
INSERT INTO KUCING (ID_Hewan, Panjang_Bulu) VALUES
('H01', 'Short'), ('H03', 'Long'), ('H04', 'Medium'), ('H06', 'Short'), ('H08', 'Medium');

INSERT INTO ANJING (ID_Hewan, Ukuran_Tubuh) VALUES
('H02', 'Medium'), ('H05', 'Large'), ('H07', 'Small'), ('H09', 'Small'), ('H10', 'Medium');

-- 5. PEMERIKSAAN (semua oleh petugas Medis: P01, P03, P05)
INSERT INTO PEMERIKSAAN (ID_Pemeriksaan, Tanggal_Pemeriksaan, Hasil_Diagnosis, Tindakan_Medis, ID_Hewan, ID_Petugas) VALUES
('PM01', '2026-03-10', 'Flu ringan', 'Pemberian obat', 'H01', 'P01'),
('PM02', '2026-04-02', 'Sehat', 'Pemeriksaan rutin', 'H02', 'P03'),
('PM03', '2026-04-05', 'Luka ringan', 'Pembersihan luka', 'H03', 'P01'),
('PM04', '2026-05-10', 'Sehat', 'Pemeriksaan rutin', 'H05', 'P05'),
('PM05', '2026-05-12', 'Jamur kulit', 'Salep jamur', 'H07', 'P03');

-- 6. RIWAYAT_VAKSIN (H04, H06, H08, H09, H10 sengaja tanpa catatan vaksin)
INSERT INTO RIWAYAT_VAKSIN (ID_Hewan, Tanggal_Vaksin, Jenis_Vaksin) VALUES
('H01', '2026-03-12', 'Rabies'),
('H02', '2026-04-10', 'Kombinasi'),
('H03', '2026-04-20', 'F3'),
('H05', '2025-10-10', 'Rabies'),
('H07', '2026-05-15', 'Parvovirus');

-- 7. CALON_ADOPTER
INSERT INTO CALON_ADOPTER (ID_Adopter, NIK, Nama_Adopter, Alamat, No_Telepon, Pekerjaan) VALUES
('A01', '3201010101010001', 'Budi Santoso', 'Jl. Melati No. 5', '081311110001', 'Karyawan'),
('A02', '3201010202020002', 'Sari Wulandari', 'Jl. Kenanga No. 8', '081311110002', 'Wiraswasta'),
('A03', '3201010303030003', 'Doni Damara', 'Jl. Mawar No. 1', '081311110003', 'Guru'),
('A04', '3201010404040004', 'Nita Amelia', 'Jl. Anggrek No. 2', '081311110004', 'Dokter'),
('A05', '3201010505050005', 'Rio Dewanto', 'Jl. Flamboyan 3', '081311110005', 'Mahasiswa');

-- 8. PENGAJUAN_ADOPSI (7 baris: 5 Disetujui, 1 Pending, 1 Ditolak)
INSERT INTO PENGAJUAN_ADOPSI (ID_Pengajuan, Tanggal_Pengajuan, Status_Pengajuan, Alasan_Adopsi, ID_Adopter, ID_Hewan) VALUES
('PG01', '2026-04-15', 'Disetujui', 'Ingin teman di rumah', 'A02', 'H01'),
('PG02', '2026-05-20', 'Disetujui', 'Menjaga rumah', 'A03', 'H05'),
('PG03', '2026-06-01', 'Pending', 'Suka anjing', 'A01', 'H02'),
('PG04', '2026-06-02', 'Disetujui', 'Untuk anak', 'A01', 'H06'),
('PG05', '2026-06-03', 'Disetujui', 'Teman main', 'A01', 'H07'),
('PG06', '2026-06-10', 'Ditolak', 'Kurang syarat', 'A04', 'H03'),
('PG07', '2026-06-15', 'Disetujui', 'Suka kucing', 'A05', 'H08');

-- 9. SERAH_TERIMA (hanya untuk pengajuan Disetujui)
INSERT INTO SERAH_TERIMA (ID_Serah_Terima, Tanggal_Adopsi_Final, Catatan_Serah_Terima, ID_Pengajuan) VALUES
('ST01', '2026-04-25', 'Serah terima lancar.', 'PG01'),
('ST02', '2026-05-25', 'Anjing sehat saat diserahkan.', 'PG02'),
('ST03', '2026-06-05', 'Kucing sangat aktif.', 'PG04'),
('ST04', '2026-06-10', 'Dokumen dan buku panduan lengkap.', 'PG05'),
('ST05', '2026-06-20', 'Sudah divaksin sebelum serah terima.', 'PG07');