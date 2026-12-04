USE konfeksiyon_takip;

-- 1. Musteri kartlari
CREATE TABLE musteri (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    unvan VARCHAR(150) NOT NULL,
    telefon VARCHAR(25),
    eposta VARCHAR(120),
    INDEX idx_musteri_unvan (unvan)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Uretilen urun modelleri
CREATE TABLE model (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    model_kodu VARCHAR(50) NOT NULL,
    model_adi VARCHAR(150) NOT NULL,
    aciklama TEXT,
    UNIQUE KEY uq_model_kodu (model_kodu)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Hammadde ve aksesuar kartlari
CREATE TABLE malzeme (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    kod VARCHAR(50) NOT NULL,
    ad VARCHAR(150) NOT NULL,
    birim VARCHAR(20) NOT NULL,
    birim_fiyat DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    UNIQUE KEY uq_malzeme_kod (kod),
    CONSTRAINT chk_malzeme_birim_fiyat CHECK (birim_fiyat >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Urun agaci (BOM): 1 adet model icin gereken malzeme listesi (coka-cok ara tablo)
CREATE TABLE model_malzeme (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    model_id BIGINT NOT NULL,
    malzeme_id BIGINT NOT NULL,
    birim_miktar DECIMAL(12, 4) NOT NULL,
    UNIQUE KEY uq_model_malzeme (model_id, malzeme_id),
    INDEX idx_model_malzeme_malzeme_id (malzeme_id),
    CONSTRAINT chk_model_malzeme_miktar CHECK (birim_miktar > 0),
    CONSTRAINT fk_model_malzeme_model
        FOREIGN KEY (model_id) REFERENCES model(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_model_malzeme_malzeme
        FOREIGN KEY (malzeme_id) REFERENCES malzeme(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Siparis basliklari
CREATE TABLE siparis (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    siparis_no VARCHAR(50) NOT NULL,
    musteri_id BIGINT NOT NULL,
    tarih DATE NOT NULL,
    termin_tarihi DATE NOT NULL,
    durum ENUM('TASLAK', 'ONAYLANDI', 'URETIMDE', 'TAMAMLANDI', 'IPTAL') NOT NULL DEFAULT 'TASLAK',
    UNIQUE KEY uq_siparis_no (siparis_no),
    INDEX idx_siparis_musteri_id (musteri_id),
    INDEX idx_siparis_tarih (tarih),
    INDEX idx_siparis_durum (durum),
    CONSTRAINT chk_siparis_termin CHECK (termin_tarihi >= tarih),
    CONSTRAINT fk_siparis_musteri
        FOREIGN KEY (musteri_id) REFERENCES musteri(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Siparis kalemleri (beden, renk ve adet detayi)
CREATE TABLE siparis_kalemi (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    siparis_id BIGINT NOT NULL,
    model_id BIGINT NOT NULL,
    beden VARCHAR(20) NOT NULL,
    renk VARCHAR(50) NOT NULL,
    adet INT NOT NULL,
    birim_satis_fiyati DECIMAL(12, 2) NOT NULL,
    UNIQUE KEY uq_siparis_kalemi_varyant (siparis_id, model_id, beden, renk),
    INDEX idx_siparis_kalemi_model_id (model_id),
    CONSTRAINT chk_siparis_kalemi_adet CHECK (adet > 0),
    CONSTRAINT chk_siparis_kalemi_fiyat CHECK (birim_satis_fiyati >= 0),
    CONSTRAINT fk_siparis_kalemi_siparis
        FOREIGN KEY (siparis_id) REFERENCES siparis(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_siparis_kalemi_model
        FOREIGN KEY (model_id) REFERENCES model(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Malzeme stok giris/cikis hareketleri
CREATE TABLE stok_hareketi (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    malzeme_id BIGINT NOT NULL,
    tarih DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tur ENUM('GIRIS', 'CIKIS') NOT NULL,
    miktar DECIMAL(12, 4) NOT NULL,
    aciklama VARCHAR(255),
    siparis_id BIGINT NULL,
    INDEX idx_stok_hareketi_malzeme_tarih (malzeme_id, tarih),
    INDEX idx_stok_hareketi_siparis_id (siparis_id),
    INDEX idx_stok_hareketi_tur (tur),
    CONSTRAINT chk_stok_hareketi_miktar CHECK (miktar > 0),
    CONSTRAINT fk_stok_hareketi_malzeme
        FOREIGN KEY (malzeme_id) REFERENCES malzeme(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_stok_hareketi_siparis
        FOREIGN KEY (siparis_id) REFERENCES siparis(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Siparis kaleminin uretim asama kayitlari
CREATE TABLE uretim_asamasi (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    siparis_kalemi_id BIGINT NOT NULL,
    asama ENUM('KESIM', 'DIKIM', 'UTU', 'PAKET') NOT NULL,
    tamamlanan_adet INT NOT NULL,
    tarih DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_uretim_asamasi_kalem_asama (siparis_kalemi_id, asama),
    INDEX idx_uretim_asamasi_tarih (tarih),
    CONSTRAINT chk_uretim_asamasi_adet CHECK (tamamlanan_adet > 0),
    CONSTRAINT fk_uretim_asamasi_kalem
        FOREIGN KEY (siparis_kalemi_id) REFERENCES siparis_kalemi(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Siparise ait fiili maliyet kalemleri (fason, iscilik, nakliye, malzeme vb.)
CREATE TABLE maliyet_kalemi (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    siparis_id BIGINT NOT NULL,
    tur VARCHAR(50) NOT NULL,
    tutar DECIMAL(12, 2) NOT NULL,
    INDEX idx_maliyet_kalemi_siparis_id (siparis_id),
    INDEX idx_maliyet_kalemi_tur (tur),
    CONSTRAINT chk_maliyet_kalemi_tutar CHECK (tutar >= 0),
    CONSTRAINT fk_maliyet_kalemi_siparis
        FOREIGN KEY (siparis_id) REFERENCES siparis(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;