# Çevrimiçi Yemek Sipariş Platformu ve Askıda Yemek Modülü (Karma Sistem)
**VTYS-1 Dönem Projesi**

Bu proje, hem **Para** hem de spesifik **Yemek** bağışını destekleyen gelişmiş bir "Askıda Yemek" modülüne sahip, 3NF uyumlu bir veritabanı tasarımıdır.

## 1. İş Kuralları ve Sistem İşleyişi

### Genel Sistem Mantığı
- **Kullanıcılar:** `Customer`, `RestaurantOwner`, `Courier`, `Needy` (İhtiyaç Sahibi).
- **Yumuşak Silme (Soft Delete):** Ürünler `IsActive = 0` ile pasife çekilir.
- **Ciro Güncelleme:** Teslim edilen her sipariş, restoranın `TotalRevenue` alanını otomatik günceller.

### Gelişmiş Askıda Yemek Modülü (Para + Yemek)
Bu sistemde bağışçılar iki farklı şekilde destek olabilirler:
1. **Para Bağışı (Money):** Havuzdaki toplam bakiye (`CharityPool`) güncellenir. İhtiyaç sahipleri bu bakiyeyi kullanarak istedikleri menüden sipariş verebilirler.
2. **Yemek Bağışı (Meal):** Bağışçılar spesifik bir menü ürününü (örn: 5 adet mercimek çorbası) havuza bırakabilirler. Bu ürünler `CharityMealsPool` tablosunda stoklanır. İhtiyaç sahipleri direkt bu ürünleri ücretsiz talep edebilirler.

## 2. Varlık - İlişki (ER) Diyagramı

### Şematik Diyagram (SQL Server)
![ER Diyagramı](diagram.png)
*(Not: Eğer bu görseli göremiyorsanız, lütfen klasördeki ekran görüntüsünü 'diagram.png' olarak adlandırıp buraya kaydedin.)*

### Dinamik İlişki Haritası (Mermaid)
```mermaid
erDiagram
    USERS ||--o{ RESTAURANTS : "sahiptir"
    USERS ||--o{ ORDERS : "sipariş verir"
    USERS ||--o{ CHARITY_TRANSACTIONS : "bağış/kullanım yapar"
    RESTAURANTS ||--o{ MENU_ITEMS : "sunar"
    MENU_ITEMS ||--o{ CHARITY_MEALS_POOL : "stoklanır"
    MENU_ITEMS ||--o{ CHARITY_TRANSACTIONS : "bağışlanır"
    ORDERS ||--|{ ORDER_DETAILS : "içerir"
    MENU_ITEMS ||--o{ ORDER_DETAILS : "sipariş detayında yer alır"
    CHARITY_TRANSACTIONS }|..|{ CHARITY_POOL : "bakiye günceller (Trigger)"
    CHARITY_TRANSACTIONS }|..|{ CHARITY_MEALS_POOL : "stok günceller (Trigger)"
```

## 3. SQL Dosya Yapısı
Kodlar daha modüler ve profesyonel bir yapı için şu dosyalara ayrılmıştır:
- `01_ddl_schema.sql`: Tablo ve kısıtlamalar.
- `02_views.sql`: Raporlama görünümleri.
- `03_triggers.sql`: Ciro ve havuz otomasyonları.
- `04_indexes.sql`: Performans indeksleri.
- `05_mock_data.sql`: 100 sipariş ve karma bağış verileri.
- `06_queries.sql`: Analitik SQL sorguları.
- `vtys_proje_teslim.sql`: Tüm yukarıdakilerin birleştirilmiş hali.

## 4. Yapay Zeka (AI) Kullanım Beyanı
Bu proje tasarlanırken Gemini AI asistan olarak kullanılmıştır. Özellikle hem para hem yemek bağışının aynı tabloda (`CharityTransactions`) yönetilmesi ve trigger mantıklarının karmaşıklaşan senaryoya (if-else yapısı) uyarlanması aşamalarında teknik destek alınmıştır. Tüm SQL kodlarının mantığına ve tablo ilişkilerine tam hakimiyet sağlanmıştır.
