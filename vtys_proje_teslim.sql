-- ==============================================================
-- VTYS-1 DÃ–NEM PROJESÄ°: Ã‡EVRÄ°MÄ°Ã‡Ä° YEMEK SÄ°PARÄ°Å PLATFORMU
-- Ã–ZEL MODÃœL: ASKIDA YEMEK (PARA VE YEMEK DESTEKLÄ°)
-- ==============================================================

-- ==============================================================
-- 1. VERÄ° TANIMLAMA VE KISITLAMALAR (DDL & CONSTRAINTS)
-- ==============================================================

CREATE TABLE Users (
    UserID INT PRIMARY KEY IDENTITY(1,1),
    FirstName NVARCHAR(50) NOT NULL,
    LastName NVARCHAR(50) NOT NULL,
    Email NVARCHAR(100) UNIQUE NOT NULL,
    Phone NVARCHAR(20) UNIQUE NOT NULL,
    UserType NVARCHAR(20) NOT NULL CHECK (UserType IN ('Customer', 'Needy', 'RestaurantOwner', 'Courier')),
    CreatedAt DATETIME DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1
);

CREATE TABLE Restaurants (
    RestaurantID INT PRIMARY KEY IDENTITY(1,1),
    OwnerID INT NOT NULL,
    Name NVARCHAR(100) NOT NULL,
    Address NVARCHAR(255) NOT NULL,
    City NVARCHAR(50) NOT NULL,
    Phone NVARCHAR(20) NOT NULL,
    Rating DECIMAL(3,2) CHECK (Rating BETWEEN 1.00 AND 5.00) DEFAULT 0.00,
    TotalRevenue DECIMAL(10,2) DEFAULT 0.00,
    IsActive BIT DEFAULT 1,
    FOREIGN KEY (OwnerID) REFERENCES Users(UserID)
);

CREATE TABLE Categories (
    CategoryID INT PRIMARY KEY IDENTITY(1,1),
    CategoryName NVARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE MenuItems (
    ItemID INT PRIMARY KEY IDENTITY(1,1),
    RestaurantID INT NOT NULL,
    CategoryID INT NOT NULL,
    ItemName NVARCHAR(100) NOT NULL,
    Description NVARCHAR(255),
    Price DECIMAL(10,2) NOT NULL CHECK (Price > 0),
    IsActive BIT DEFAULT 1, -- Soft Delete iÃ§in
    FOREIGN KEY (RestaurantID) REFERENCES Restaurants(RestaurantID),
    FOREIGN KEY (CategoryID) REFERENCES Categories(CategoryID)
);

CREATE TABLE Couriers (
    CourierID INT PRIMARY KEY IDENTITY(1,1),
    UserID INT NOT NULL UNIQUE,
    VehicleType NVARCHAR(50),
    PlateNumber NVARCHAR(20),
    IsAvailable BIT DEFAULT 1,
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);

-- AskÄ±da Yemek Havuzu (Sadece Para Bakiyesini Tutar)
CREATE TABLE CharityPool (
    PoolID INT PRIMARY KEY IDENTITY(1,1),
    TotalMoneyBalance DECIMAL(10,2) DEFAULT 0.00,
    LastUpdated DATETIME DEFAULT GETDATE()
);

-- AskÄ±da Yemek Havuzu (Spesifik Yemek StoklarÄ±nÄ± Tutar)
CREATE TABLE CharityMealsPool (
    MealPoolID INT PRIMARY KEY IDENTITY(1,1),
    ItemID INT NOT NULL UNIQUE, -- AynÄ± yemekten tekrar baÄŸÄ±ÅŸlanÄ±rsa miktar (AvailableQuantity) gÃ¼ncellenecek
    AvailableQuantity INT NOT NULL DEFAULT 0 CHECK (AvailableQuantity >= 0),
    LastUpdated DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (ItemID) REFERENCES MenuItems(ItemID)
);

-- AskÄ±da Yemek BaÄŸÄ±ÅŸ ve KullanÄ±m Hareketleri (Hem Para Hem Yemek)
CREATE TABLE CharityTransactions (
    TransactionID INT PRIMARY KEY IDENTITY(1,1),
    UserID INT NOT NULL, -- BaÄŸÄ±ÅŸ yapan veya kullanan
    TransactionType NVARCHAR(20) NOT NULL CHECK (TransactionType IN ('Donation', 'Usage')),
    DonationCategory NVARCHAR(20) NOT NULL CHECK (DonationCategory IN ('Money', 'Meal')),
    Amount DECIMAL(10,2) NULL, -- Sadece Para (Money) ise dolu
    ItemID INT NULL, -- Sadece Yemek (Meal) ise dolu
    Quantity INT NULL, -- Sadece Yemek (Meal) ise dolu
    TransactionDate DATETIME DEFAULT GETDATE(),
    IsAnonymous BIT DEFAULT 0, -- BaÄŸÄ±ÅŸ gizli mi?
    FOREIGN KEY (UserID) REFERENCES Users(UserID),
    FOREIGN KEY (ItemID) REFERENCES MenuItems(ItemID)
);

-- SipariÅŸler Tablosu
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT NOT NULL,
    RestaurantID INT NOT NULL,
    CourierID INT,
    OrderDate DATETIME DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2) NOT NULL CHECK (TotalAmount >= 0),
    Status NVARCHAR(50) NOT NULL CHECK (Status IN ('Preparing', 'On the Way', 'Delivered', 'Cancelled')),
    IsCharityOrder BIT DEFAULT 0, -- AskÄ±da yemek kullanÄ±larak mÄ± verildi?
    FOREIGN KEY (CustomerID) REFERENCES Users(UserID),
    FOREIGN KEY (RestaurantID) REFERENCES Restaurants(RestaurantID),
    FOREIGN KEY (CourierID) REFERENCES Couriers(CourierID)
);

-- SipariÅŸ DetaylarÄ± Tablosu
CREATE TABLE OrderDetails (
    OrderDetailID INT PRIMARY KEY IDENTITY(1,1),
    OrderID INT NOT NULL,
    ItemID INT NOT NULL,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(10,2) NOT NULL CHECK (UnitPrice >= 0),
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID),
    FOREIGN KEY (ItemID) REFERENCES MenuItems(ItemID)
);
-- ==============================================================
-- 2. GÃ–RÃœNÃœMLER (VIEWS)
-- ==============================================================

-- GÃ¶rÃ¼nÃ¼m 1: Aktif restoranlarÄ±n menÃ¼lerini daha kolay listelemek iÃ§in
CREATE VIEW vw_ActiveRestaurantMenus AS
SELECT 
    r.Name AS RestaurantName,
    c.CategoryName,
    m.ItemName,
    m.Price,
    m.Description
FROM MenuItems m
INNER JOIN Restaurants r ON m.RestaurantID = r.RestaurantID
INNER JOIN Categories c ON m.CategoryID = c.CategoryID
WHERE m.IsActive = 1 AND r.IsActive = 1;
GO

-- GÃ¶rÃ¼nÃ¼m 2: AskÄ±da Yemek Havuzunun gÃ¼ncel durumu (Hem Para Hem Yemek Ä°statisikleri)
CREATE VIEW vw_CharityPoolStatus AS
SELECT 
    (SELECT TotalMoneyBalance FROM CharityPool) AS TotalMoneyBalance,
    (SELECT ISNULL(SUM(AvailableQuantity), 0) FROM CharityMealsPool) AS TotalAvailableMeals,
    (SELECT COUNT(*) FROM CharityTransactions WHERE TransactionType = 'Donation' AND DonationCategory = 'Money') AS MoneyDonationCount,
    (SELECT ISNULL(SUM(Amount), 0) FROM CharityTransactions WHERE TransactionType = 'Donation' AND DonationCategory = 'Money') AS TotalDonatedMoney,
    (SELECT COUNT(*) FROM CharityTransactions WHERE TransactionType = 'Donation' AND DonationCategory = 'Meal') AS MealDonationCount,
    (SELECT ISNULL(SUM(Quantity), 0) FROM CharityTransactions WHERE TransactionType = 'Donation' AND DonationCategory = 'Meal') AS TotalDonatedMeals
;
GO
-- ==============================================================
-- 3. TETÄ°KLEYÄ°CÄ°LER (TRIGGERS)
-- ==============================================================

-- Tetikleyici 1: SipariÅŸ 'Delivered' (Teslim Edildi) durumuna geÃ§tiÄŸinde restoranÄ±n toplam cirosunu gÃ¼ncelle
CREATE TRIGGER trg_UpdateRestaurantRevenue
ON Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- EÄŸer Status kolonu 'Delivered' olarak gÃ¼ncellendiyse
    IF UPDATE(Status)
    BEGIN
        UPDATE r
        SET r.TotalRevenue = r.TotalRevenue + i.TotalAmount
        FROM Restaurants r
        INNER JOIN inserted i ON r.RestaurantID = i.RestaurantID
        INNER JOIN deleted d ON i.OrderID = d.OrderID
        WHERE i.Status = 'Delivered' AND d.Status <> 'Delivered';
    END
END;
GO

-- Tetikleyici 2: Yeni bir baÄŸÄ±ÅŸ veya kullanÄ±m iÅŸlemi olduÄŸunda CharityPool VEYA CharityMealsPool bakiyesini gÃ¼ncelle
CREATE TRIGGER trg_UpdateCharityPool
ON CharityTransactions
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @DonationCategory NVARCHAR(20);
    DECLARE @TransactionType NVARCHAR(20);
    DECLARE @Amount DECIMAL(10,2);
    DECLARE @Quantity INT;
    DECLARE @ItemID INT;

    -- Sadece eklenen son satÄ±r Ã¼zerinden iÅŸlem yapÄ±yoruz (Cursor veya bulk insert durumunda geliÅŸtirilebilir)
    SELECT TOP 1 
        @DonationCategory = DonationCategory,
        @TransactionType = TransactionType,
        @Amount = ISNULL(Amount, 0),
        @Quantity = ISNULL(Quantity, 0),
        @ItemID = ItemID
    FROM inserted;

    -- Havuzda para kaydÄ± yoksa Ã¶nce 1 tane oluÅŸtur
    IF NOT EXISTS (SELECT 1 FROM CharityPool)
    BEGIN
        INSERT INTO CharityPool (TotalMoneyBalance, LastUpdated) VALUES (0, GETDATE());
    END

    -- EÄER Ä°ÅLEM PARA (MONEY) Ä°SE
    IF @DonationCategory = 'Money'
    BEGIN
        IF @TransactionType = 'Donation'
        BEGIN
            UPDATE CharityPool SET TotalMoneyBalance = TotalMoneyBalance + @Amount, LastUpdated = GETDATE();
        END
        ELSE IF @TransactionType = 'Usage'
        BEGIN
            UPDATE CharityPool SET TotalMoneyBalance = TotalMoneyBalance - @Amount, LastUpdated = GETDATE();
        END
    END

    -- EÄER Ä°ÅLEM YEMEK (MEAL) Ä°SE
    ELSE IF @DonationCategory = 'Meal'
    BEGIN
        IF @TransactionType = 'Donation'
        BEGIN
            -- Bu yemek daha Ã¶nce baÄŸÄ±ÅŸlanmÄ±ÅŸsa stoÄŸunu artÄ±r
            IF EXISTS (SELECT 1 FROM CharityMealsPool WHERE ItemID = @ItemID)
            BEGIN
                UPDATE CharityMealsPool SET AvailableQuantity = AvailableQuantity + @Quantity, LastUpdated = GETDATE() WHERE ItemID = @ItemID;
            END
            -- Ä°lk defa baÄŸÄ±ÅŸlanÄ±yorsa havuza ekle
            ELSE
            BEGIN
                INSERT INTO CharityMealsPool (ItemID, AvailableQuantity, LastUpdated) VALUES (@ItemID, @Quantity, GETDATE());
            END
        END
        ELSE IF @TransactionType = 'Usage'
        BEGIN
            -- Ä°htiyaÃ§ sahibi kullanÄ±yorsa stoÄŸu dÃ¼ÅŸ
            UPDATE CharityMealsPool SET AvailableQuantity = AvailableQuantity - @Quantity, LastUpdated = GETDATE() WHERE ItemID = @ItemID;
        END
    END
END;
GO
-- ==============================================================
-- 4. Ä°NDEKSLEME (INDEXES)
-- ==============================================================

-- Ä°ndeks 1: MÃ¼ÅŸterilerin sipariÅŸ geÃ§miÅŸini hÄ±zlÄ±ca sorgulamak iÃ§in
CREATE NONCLUSTERED INDEX idx_Orders_CustomerID 
ON Orders(CustomerID, OrderDate DESC);
GO

-- Ä°ndeks 2: Restoran menÃ¼lerindeki aramalarÄ± hÄ±zlandÄ±rmak iÃ§in
CREATE NONCLUSTERED INDEX idx_MenuItems_RestaurantID 
ON MenuItems(RestaurantID)
INCLUDE (ItemName, Price, IsActive);
GO
-- ==============================================================
-- 5. VERÄ° MANÄ°PÃœLASYONU (DML - MOCK DATA)
-- ==============================================================

-- KullanÄ±cÄ±lar (20 MÃ¼ÅŸteri, 5 Restoran Sahibi, 3 Kurye, 2 Ä°htiyaÃ§ Sahibi)
INSERT INTO Users (FirstName, LastName, Email, Phone, UserType) VALUES
('Zeynep', 'AydÄ±n', 'customer1@email.com', '55510001', 'Customer'),
('Ä°brahim', 'YÄ±ldÄ±z', 'customer2@email.com', '55510002', 'Customer'),
('Kaan', 'YÄ±ldÄ±z', 'customer3@email.com', '55510003', 'Customer'),
('Gizem', 'Kaya', 'customer4@email.com', '55510004', 'Customer'),
('Kemal', 'YÄ±lmaz', 'customer5@email.com', '55510005', 'Customer'),
('Orhan', 'Ã–ztÃ¼rk', 'customer6@email.com', '55510006', 'Customer'),
('Lale', 'AydÄ±n', 'customer7@email.com', '55510007', 'Customer'),
('Burak', 'Arslan', 'customer8@email.com', '55510008', 'Customer'),
('Burak', 'AydÄ±n', 'customer9@email.com', '55510009', 'Customer'),
('Ahmet', 'Ã‡elik', 'customer10@email.com', '55510010', 'Customer'),
('HÃ¼seyin', 'Arslan', 'customer11@email.com', '55510011', 'Customer'),
('Mehmet', 'Arslan', 'customer12@email.com', '55510012', 'Customer'),
('Seda', 'Kaya', 'customer13@email.com', '55510013', 'Customer'),
('Kaan', 'Åahin', 'customer14@email.com', '55510014', 'Customer'),
('HÃ¼seyin', 'YÄ±ldÄ±z', 'customer15@email.com', '55510015', 'Customer'),
('Orhan', 'Arslan', 'customer16@email.com', '55510016', 'Customer'),
('Kaan', 'Demir', 'customer17@email.com', '55510017', 'Customer'),
('Ahmet', 'Demir', 'customer18@email.com', '55510018', 'Customer'),
('Elif', 'Ã‡elik', 'customer19@email.com', '55510019', 'Customer'),
('Kemal', 'Ã–ztÃ¼rk', 'customer20@email.com', '55510020', 'Customer'),
('Efe', 'Arslan', 'owner1@email.com', '55520001', 'RestaurantOwner'),
('Ilgaz', 'Åahin', 'owner2@email.com', '55520002', 'RestaurantOwner'),
('Kemal', 'Kaya', 'owner3@email.com', '55520003', 'RestaurantOwner'),
('Ä°brahim', 'Ã–zdemir', 'owner4@email.com', '55520004', 'RestaurantOwner'),
('Mert', 'Ã–zdemir', 'owner5@email.com', '55520005', 'RestaurantOwner'),
('Elif', 'Arslan', 'courier1@email.com', '55530001', 'Courier'),
('Lale', 'Demir', 'courier2@email.com', '55530002', 'Courier'),
('Ilgaz', 'Åahin', 'courier3@email.com', '55530003', 'Courier'),
('Pelin', 'AydÄ±n', 'needy1@email.com', '55540001', 'Needy'),
('Fatma', 'AydÄ±n', 'needy2@email.com', '55540002', 'Needy');

-- Restoranlar (5 adet)
INSERT INTO Restaurants (OwnerID, Name, Address, City, Phone, Rating) VALUES
(21, 'Lezzet DÃ¼nyasÄ±', 'AtatÃ¼rk Cad. No:1', 'Ä°stanbul', '2120000001', 4.5),
(22, 'AcÄ±ktÄ±m Usta', 'Cumhuriyet Bul. No:2', 'Ankara', '3120000002', 4.2),
(23, 'Saray MutfaÄŸÄ±', 'GÃ¼l Sok. No:3', 'Ä°zmir', '2320000003', 4.8),
(24, 'HÄ±zlÄ± Burger', 'Meydan Cad. No:4', 'Bursa', '2240000004', 3.9),
(25, 'Vegan BahÃ§esi', 'YeÅŸil Yaka No:5', 'Antalya', '2420000005', 4.9);

-- Kategoriler
INSERT INTO Categories (CategoryName) VALUES
('Ana Yemek'), ('Ara SÄ±cak'), ('Ã‡orba'), ('TatlÄ±'), ('Ä°Ã§ecek');

-- MenÃ¼ ÃœrÃ¼nleri (Her restoran iÃ§in 10 Ã¼rÃ¼n, toplam 50)
INSERT INTO MenuItems (RestaurantID, CategoryID, ItemName, Description, Price) VALUES
(1, 1, 'ÃœrÃ¼n 1_1\_1', 'AÃ§Ä±klama', 68.00),
(1, 1, 'ÃœrÃ¼n 1_1\_2', 'AÃ§Ä±klama', 83.00),
(1, 2, 'ÃœrÃ¼n 1_2\_1', 'AÃ§Ä±klama', 93.00),
(1, 2, 'ÃœrÃ¼n 1_2\_2', 'AÃ§Ä±klama', 105.00),
(1, 3, 'ÃœrÃ¼n 1_3\_1', 'AÃ§Ä±klama', 175.00),
(1, 3, 'ÃœrÃ¼n 1_3\_2', 'AÃ§Ä±klama', 137.00),
(1, 4, 'ÃœrÃ¼n 1_4\_1', 'AÃ§Ä±klama', 56.00),
(1, 4, 'ÃœrÃ¼n 1_4\_2', 'AÃ§Ä±klama', 77.00),
(1, 5, 'ÃœrÃ¼n 1_5\_1', 'AÃ§Ä±klama', 105.00),
(1, 5, 'ÃœrÃ¼n 1_5\_2', 'AÃ§Ä±klama', 55.00),
(2, 1, 'ÃœrÃ¼n 2_1\_1', 'AÃ§Ä±klama', 199.00),
(2, 1, 'ÃœrÃ¼n 2_1\_2', 'AÃ§Ä±klama', 149.00),
(2, 2, 'ÃœrÃ¼n 2_2\_1', 'AÃ§Ä±klama', 81.00),
(2, 2, 'ÃœrÃ¼n 2_2\_2', 'AÃ§Ä±klama', 50.00),
(2, 3, 'ÃœrÃ¼n 2_3\_1', 'AÃ§Ä±klama', 53.00),
(2, 3, 'ÃœrÃ¼n 2_3\_2', 'AÃ§Ä±klama', 121.00),
(2, 4, 'ÃœrÃ¼n 2_4\_1', 'AÃ§Ä±klama', 85.00),
(2, 4, 'ÃœrÃ¼n 2_4\_2', 'AÃ§Ä±klama', 94.00),
(2, 5, 'ÃœrÃ¼n 2_5\_1', 'AÃ§Ä±klama', 137.00),
(2, 5, 'ÃœrÃ¼n 2_5\_2', 'AÃ§Ä±klama', 139.00),
(3, 1, 'ÃœrÃ¼n 3_1\_1', 'AÃ§Ä±klama', 57.00),
(3, 1, 'ÃœrÃ¼n 3_1\_2', 'AÃ§Ä±klama', 113.00),
(3, 2, 'ÃœrÃ¼n 3_2\_1', 'AÃ§Ä±klama', 50.00),
(3, 2, 'ÃœrÃ¼n 3_2\_2', 'AÃ§Ä±klama', 106.00),
(3, 3, 'ÃœrÃ¼n 3_3\_1', 'AÃ§Ä±klama', 196.00),
(3, 3, 'ÃœrÃ¼n 3_3\_2', 'AÃ§Ä±klama', 28.00),
(3, 4, 'ÃœrÃ¼n 3_4\_1', 'AÃ§Ä±klama', 143.00),
(3, 4, 'ÃœrÃ¼n 3_4\_2', 'AÃ§Ä±klama', 97.00),
(3, 5, 'ÃœrÃ¼n 3_5\_1', 'AÃ§Ä±klama', 126.00),
(3, 5, 'ÃœrÃ¼n 3_5\_2', 'AÃ§Ä±klama', 43.00),
(4, 1, 'ÃœrÃ¼n 4_1\_1', 'AÃ§Ä±klama', 144.00),
(4, 1, 'ÃœrÃ¼n 4_1\_2', 'AÃ§Ä±klama', 29.00),
(4, 2, 'ÃœrÃ¼n 4_2\_1', 'AÃ§Ä±klama', 194.00),
(4, 2, 'ÃœrÃ¼n 4_2\_2', 'AÃ§Ä±klama', 104.00),
(4, 3, 'ÃœrÃ¼n 4_3\_1', 'AÃ§Ä±klama', 183.00),
(4, 3, 'ÃœrÃ¼n 4_3\_2', 'AÃ§Ä±klama', 26.00),
(4, 4, 'ÃœrÃ¼n 4_4\_1', 'AÃ§Ä±klama', 101.00),
(4, 4, 'ÃœrÃ¼n 4_4\_2', 'AÃ§Ä±klama', 146.00),
(4, 5, 'ÃœrÃ¼n 4_5\_1', 'AÃ§Ä±klama', 99.00),
(4, 5, 'ÃœrÃ¼n 4_5\_2', 'AÃ§Ä±klama', 128.00),
(5, 1, 'ÃœrÃ¼n 5_1\_1', 'AÃ§Ä±klama', 186.00),
(5, 1, 'ÃœrÃ¼n 5_1\_2', 'AÃ§Ä±klama', 41.00),
(5, 2, 'ÃœrÃ¼n 5_2\_1', 'AÃ§Ä±klama', 198.00),
(5, 2, 'ÃœrÃ¼n 5_2\_2', 'AÃ§Ä±klama', 77.00),
(5, 3, 'ÃœrÃ¼n 5_3\_1', 'AÃ§Ä±klama', 54.00),
(5, 3, 'ÃœrÃ¼n 5_3\_2', 'AÃ§Ä±klama', 74.00),
(5, 4, 'ÃœrÃ¼n 5_4\_1', 'AÃ§Ä±klama', 177.00),
(5, 4, 'ÃœrÃ¼n 5_4\_2', 'AÃ§Ä±klama', 23.00),
(5, 5, 'ÃœrÃ¼n 5_5\_1', 'AÃ§Ä±klama', 106.00),
(5, 5, 'ÃœrÃ¼n 5_5\_2', 'AÃ§Ä±klama', 21.00);

-- Soft Delete Ã–rneÄŸi (Bir restoran menÃ¼den Ã¼rÃ¼n kaldÄ±rÄ±yor)
UPDATE MenuItems SET IsActive = 0 WHERE ItemID = 5;

-- Kuryeler
INSERT INTO Couriers (UserID, VehicleType, PlateNumber) VALUES
(26, 'Motorcycle', '34 ABC 123'),
(27, 'Bicycle', NULL),
(28, 'Motorcycle', '06 DEF 456');

-- AskÄ±da Yemek HavuzlarÄ± BaÅŸlangÄ±Ã§ (SÄ±fÄ±r Bakiye)
INSERT INTO CharityPool (TotalMoneyBalance) VALUES (0.00);

-- AskÄ±da Yemek Hareketleri (Hem Para Hem Yemek BaÄŸÄ±ÅŸlarÄ± ve KullanÄ±mlarÄ±)
INSERT INTO CharityTransactions (UserID, TransactionType, DonationCategory, Amount, ItemID, Quantity, IsAnonymous) VALUES
(1, 'Donation', 'Money', 500.00, NULL, NULL, 0),    -- 500 TL Para BaÄŸÄ±ÅŸÄ±
(2, 'Donation', 'Money', 300.00, NULL, NULL, 1),    -- 300 TL Gizli Para BaÄŸÄ±ÅŸÄ±
(3, 'Donation', 'Meal', NULL, 10, 5, 0),            -- 5 adet 10 ID'li Ã¼rÃ¼n baÄŸÄ±ÅŸÄ±
(4, 'Donation', 'Meal', NULL, 15, 2, 0),            -- 2 adet 15 ID'li Ã¼rÃ¼n baÄŸÄ±ÅŸÄ±
(5, 'Donation', 'Money', 1000.00, NULL, NULL, 0),   -- 1000 TL Para BaÄŸÄ±ÅŸÄ±
(29, 'Usage', 'Money', 150.00, NULL, NULL, 0),      -- Ä°htiyaÃ§ sahibi 150 TL kullandÄ±
(30, 'Usage', 'Meal', NULL, 10, 1, 0);              -- Ä°htiyaÃ§ sahibi 1 adet 10 ID'li yemeÄŸi kullandÄ±

-- SipariÅŸler ve SipariÅŸ DetaylarÄ± (100 SipariÅŸ)
INSERT INTO Orders (CustomerID, RestaurantID, CourierID, TotalAmount, Status, IsCharityOrder) VALUES
(9, 4, 3, 639.00, 'Delivered', 0),
(7, 4, 2, 234.00, 'Delivered', 0),
(9, 1, 1, 314.00, 'Delivered', 0),
(14, 2, 3, 28.00, 'Preparing', 0),
(4, 4, 1, 238.00, 'Cancelled', 0),
(8, 3, 2, 510.00, 'Delivered', 0),
(20, 3, 3, 216.00, 'Delivered', 0),
(11, 5, 2, 296.00, 'Cancelled', 0),
(15, 4, 3, 480.00, 'On the Way', 0),
(20, 3, 1, 637.00, 'Cancelled', 0),
(14, 4, 3, 442.00, 'Delivered', 0),
(14, 5, 1, 380.00, 'Delivered', 0),
(3, 4, 1, 304.00, 'Delivered', 0),
(10, 2, 2, 579.00, 'On the Way', 0),
(30, 4, 1, 280.00, 'Delivered', 1),
(10, 2, 2, 635.00, 'Cancelled', 0),
(8, 2, 3, 301.00, 'Delivered', 0),
(18, 2, 1, 689.00, 'Delivered', 0),
(4, 2, 3, 499.00, 'Cancelled', 0),
(20, 4, 2, 336.00, 'Preparing', 0),
(9, 4, 1, 436.00, 'Delivered', 0),
(6, 5, 3, 508.00, 'Delivered', 0),
(20, 4, 2, 523.00, 'Delivered', 0),
(4, 5, 1, 36.00, 'Delivered', 0),
(5, 1, 1, 158.00, 'Delivered', 0),
(2, 2, 1, 394.00, 'Delivered', 0),
(5, 4, 3, 334.00, 'Preparing', 0),
(17, 5, 2, 105.00, 'Delivered', 0),
(17, 2, 3, 823.00, 'Preparing', 0),
(29, 4, 2, 270.00, 'Delivered', 1),
(1, 3, 3, 310.00, 'On the Way', 0),
(13, 2, 2, 44.00, 'Delivered', 0),
(7, 5, 1, 109.00, 'Delivered', 0),
(15, 1, 2, 141.00, 'Delivered', 0),
(16, 5, 1, 89.00, 'Delivered', 0),
(12, 1, 2, 194.00, 'Delivered', 0),
(9, 4, 3, 275.00, 'On the Way', 0),
(6, 5, 3, 398.00, 'Delivered', 0),
(12, 1, 1, 612.00, 'Cancelled', 0),
(3, 3, 1, 537.00, 'Delivered', 0),
(20, 3, 1, 263.00, 'Preparing', 0),
(14, 1, 3, 447.00, 'Preparing', 0),
(11, 4, 3, 157.00, 'Preparing', 0),
(19, 2, 1, 708.00, 'On the Way', 0),
(30, 2, 3, 649.00, 'Delivered', 1),
(15, 5, 2, 87.00, 'Delivered', 0),
(2, 2, 2, 140.00, 'Delivered', 0),
(1, 4, 2, 374.00, 'Delivered', 0),
(18, 5, 1, 260.00, 'On the Way', 0),
(6, 3, 2, 234.00, 'Preparing', 0),
(19, 4, 2, 428.00, 'Delivered', 0),
(18, 1, 1, 393.00, 'Delivered', 0),
(16, 3, 3, 69.00, 'On the Way', 0),
(10, 4, 1, 504.00, 'Delivered', 0),
(14, 5, 2, 285.00, 'Delivered', 0),
(8, 3, 3, 149.00, 'On the Way', 0),
(20, 4, 3, 582.00, 'Delivered', 0),
(6, 5, 2, 227.00, 'Delivered', 0),
(16, 2, 3, 312.00, 'Preparing', 0),
(30, 5, 1, 490.00, 'On the Way', 1),
(16, 3, 2, 216.00, 'Cancelled', 0),
(7, 1, 2, 570.00, 'On the Way', 0),
(15, 4, 2, 23.00, 'Preparing', 0),
(19, 1, 3, 170.00, 'Delivered', 0),
(1, 4, 2, 364.00, 'Preparing', 0),
(5, 1, 1, 219.00, 'Delivered', 0),
(17, 4, 2, 567.00, 'Delivered', 0),
(4, 5, 3, 556.00, 'Preparing', 0),
(18, 2, 3, 194.00, 'Preparing', 0),
(6, 4, 3, 390.00, 'Delivered', 0),
(14, 3, 2, 158.00, 'Delivered', 0),
(6, 1, 3, 184.00, 'Cancelled', 0),
(11, 4, 2, 239.00, 'Cancelled', 0),
(8, 5, 3, 382.00, 'On the Way', 0),
(30, 4, 3, 1206.00, 'Cancelled', 1),
(4, 1, 1, 196.00, 'Cancelled', 0),
(14, 1, 1, 688.00, 'Delivered', 0),
(1, 1, 2, 441.00, 'Delivered', 0),
(18, 4, 2, 390.00, 'Preparing', 0),
(11, 1, 1, 586.00, 'Preparing', 0),
(16, 4, 2, 488.00, 'Delivered', 0),
(6, 2, 3, 505.00, 'Cancelled', 0),
(7, 2, 2, 168.00, 'Cancelled', 0),
(7, 4, 2, 638.00, 'Delivered', 0),
(5, 1, 3, 724.00, 'On the Way', 0),
(13, 2, 3, 120.00, 'Delivered', 0),
(5, 4, 2, 379.00, 'Cancelled', 0),
(12, 4, 1, 109.00, 'On the Way', 0),
(8, 1, 1, 134.00, 'Preparing', 0),
(29, 5, 1, 110.00, 'On the Way', 1),
(6, 2, 2, 308.00, 'Cancelled', 0),
(7, 4, 2, 646.00, 'Cancelled', 0),
(14, 4, 2, 134.00, 'Preparing', 0),
(2, 1, 3, 334.00, 'Delivered', 0),
(10, 4, 2, 117.00, 'Cancelled', 0),
(3, 1, 1, 534.00, 'Cancelled', 0),
(3, 4, 2, 465.00, 'Cancelled', 0),
(9, 2, 1, 385.00, 'Delivered', 0),
(3, 1, 2, 185.00, 'Delivered', 0),
(18, 4, 1, 380.00, 'Delivered', 0);

INSERT INTO OrderDetails (OrderID, ItemID, Quantity, UnitPrice) VALUES
(1, 33, 3, 149.00),
(1, 35, 2, 68.00),
(1, 33, 2, 28.00),
(2, 35, 3, 78.00),
(3, 4, 2, 69.00),
(3, 10, 3, 50.00),
(3, 2, 1, 26.00),
(4, 20, 1, 28.00),
(5, 32, 2, 119.00),
(6, 29, 3, 90.00),
(6, 23, 3, 80.00),
(7, 27, 2, 108.00),
(8, 50, 2, 96.00),
(8, 47, 2, 52.00),
(9, 40, 3, 120.00),
(9, 37, 1, 51.00),
(9, 32, 1, 69.00),
(10, 27, 3, 53.00),
(10, 29, 2, 113.00),
(10, 28, 2, 126.00),
(11, 31, 2, 23.00),
(11, 35, 3, 132.00),
(12, 49, 3, 42.00),
(12, 47, 2, 127.00),
(13, 39, 1, 44.00),
(13, 36, 2, 30.00),
(13, 38, 2, 100.00),
(14, 11, 3, 57.00),
(14, 14, 3, 136.00),
(15, 39, 2, 128.00),
(15, 36, 1, 24.00),
(16, 18, 2, 106.00),
(16, 18, 3, 105.00),
(16, 18, 3, 36.00),
(17, 17, 2, 130.00),
(17, 14, 1, 41.00),
(18, 15, 1, 146.00),
(18, 19, 3, 138.00),
(18, 16, 3, 43.00),
(19, 17, 2, 86.00),
(19, 20, 3, 109.00),
(20, 36, 2, 103.00),
(20, 40, 2, 65.00),
(21, 32, 3, 22.00),
(21, 35, 2, 74.00),
(21, 32, 3, 74.00),
(22, 47, 2, 38.00),
(22, 44, 3, 144.00),
(23, 31, 3, 83.00),
(23, 31, 2, 137.00),
(24, 46, 1, 36.00),
(25, 10, 1, 42.00),
(25, 1, 2, 25.00),
(25, 9, 2, 33.00),
(26, 12, 3, 46.00),
(26, 11, 2, 128.00),
(27, 37, 2, 98.00),
(27, 33, 2, 69.00),
(28, 48, 1, 59.00),
(28, 43, 2, 23.00),
(29, 11, 1, 149.00),
(29, 15, 3, 134.00),
(29, 12, 2, 136.00),
(30, 37, 1, 131.00),
(30, 34, 1, 139.00),
(31, 23, 3, 95.00),
(31, 21, 1, 25.00),
(32, 13, 2, 22.00),
(33, 50, 1, 109.00),
(34, 3, 3, 47.00),
(35, 43, 1, 51.00),
(35, 48, 1, 38.00),
(36, 10, 3, 29.00),
(36, 9, 1, 107.00),
(37, 35, 2, 20.00),
(37, 31, 1, 97.00),
(37, 39, 2, 69.00),
(38, 41, 1, 76.00),
(38, 49, 2, 53.00),
(38, 42, 2, 108.00),
(39, 6, 3, 107.00),
(39, 3, 2, 118.00),
(39, 3, 1, 55.00),
(40, 29, 3, 146.00),
(40, 28, 3, 33.00),
(41, 22, 3, 39.00),
(41, 29, 2, 55.00),
(41, 22, 1, 36.00),
(42, 6, 1, 149.00),
(42, 1, 2, 149.00),
(43, 33, 1, 122.00),
(43, 38, 1, 35.00),
(44, 12, 2, 92.00),
(44, 15, 2, 55.00),
(44, 19, 3, 138.00),
(45, 19, 3, 81.00),
(45, 11, 2, 129.00),
(45, 13, 2, 74.00),
(46, 42, 3, 29.00),
(47, 14, 2, 70.00),
(48, 35, 2, 25.00),
(48, 36, 1, 126.00),
(48, 31, 3, 66.00),
(49, 50, 2, 54.00),
(49, 48, 2, 76.00),
(50, 23, 1, 97.00),
(50, 27, 2, 50.00),
(50, 23, 1, 37.00),
(51, 32, 3, 47.00),
(51, 36, 1, 135.00),
(51, 36, 2, 76.00),
(52, 3, 3, 131.00),
(53, 29, 1, 69.00),
(54, 34, 2, 110.00),
(54, 40, 2, 142.00),
(55, 44, 3, 54.00),
(55, 50, 1, 123.00),
(56, 24, 1, 20.00),
(56, 24, 1, 85.00),
(56, 26, 2, 22.00),
(57, 32, 2, 36.00),
(57, 38, 1, 66.00),
(57, 36, 3, 148.00),
(58, 44, 2, 75.00),
(58, 43, 1, 27.00),
(58, 41, 1, 50.00),
(59, 17, 3, 104.00),
(60, 44, 3, 69.00),
(60, 46, 2, 81.00),
(60, 48, 1, 121.00),
(61, 22, 1, 99.00),
(61, 25, 1, 87.00),
(61, 28, 1, 30.00),
(62, 8, 3, 55.00),
(62, 10, 3, 102.00),
(62, 2, 1, 99.00),
(63, 36, 1, 23.00),
(64, 9, 1, 127.00),
(64, 5, 1, 43.00),
(65, 38, 3, 42.00),
(65, 40, 2, 32.00),
(65, 31, 3, 58.00),
(66, 7, 3, 73.00),
(67, 40, 3, 113.00),
(67, 31, 2, 114.00),
(68, 50, 3, 74.00),
(68, 45, 1, 56.00),
(68, 41, 2, 139.00),
(69, 11, 1, 102.00),
(69, 15, 2, 46.00),
(70, 33, 3, 122.00),
(70, 38, 1, 24.00),
(71, 30, 2, 79.00),
(72, 1, 2, 92.00),
(73, 40, 1, 107.00),
(73, 40, 1, 132.00),
(74, 42, 3, 101.00),
(74, 48, 1, 52.00),
(74, 47, 1, 27.00),
(75, 35, 3, 141.00),
(75, 40, 3, 118.00),
(75, 40, 3, 143.00),
(76, 10, 2, 98.00),
(77, 9, 1, 53.00),
(77, 5, 2, 100.00),
(77, 4, 3, 145.00),
(78, 5, 2, 45.00),
(78, 8, 1, 90.00),
(78, 6, 3, 87.00),
(79, 34, 2, 39.00),
(79, 31, 3, 104.00),
(80, 2, 2, 116.00),
(80, 5, 3, 118.00),
(81, 37, 3, 28.00),
(81, 35, 2, 64.00),
(81, 34, 3, 92.00),
(82, 11, 3, 89.00),
(82, 17, 2, 119.00),
(83, 15, 2, 84.00),
(84, 35, 2, 97.00),
(84, 33, 3, 148.00),
(85, 3, 3, 127.00),
(85, 9, 3, 65.00),
(85, 9, 1, 148.00),
(86, 20, 2, 60.00),
(87, 37, 1, 139.00),
(87, 36, 1, 112.00),
(87, 35, 1, 128.00),
(88, 34, 1, 109.00),
(89, 1, 1, 23.00),
(89, 9, 2, 24.00),
(89, 10, 3, 21.00),
(90, 46, 1, 110.00),
(91, 11, 3, 86.00),
(91, 14, 1, 50.00),
(92, 39, 2, 136.00),
(92, 37, 1, 128.00),
(92, 33, 3, 82.00),
(93, 39, 1, 134.00),
(94, 4, 1, 49.00),
(94, 7, 3, 95.00),
(95, 37, 2, 48.00),
(95, 34, 1, 21.00),
(96, 3, 2, 93.00),
(96, 1, 1, 66.00),
(96, 6, 2, 141.00),
(97, 35, 3, 81.00),
(97, 33, 2, 54.00),
(97, 34, 1, 114.00),
(98, 16, 1, 91.00),
(98, 11, 2, 117.00),
(98, 17, 3, 20.00),
(99, 10, 2, 49.00),
(99, 4, 1, 87.00),
(100, 36, 2, 54.00),
(100, 35, 2, 136.00);
-- ==============================================================
-- 6. Ä°LERÄ° DÃœZEY SORGULAR (DQL & ANALÄ°TÄ°K)
-- ==============================================================

-- 1. JOIN KullanÄ±mÄ±: DetaylÄ± SipariÅŸ FiÅŸi Sorgusu
-- SipariÅŸin hangi mÃ¼ÅŸteri tarafÄ±ndan, hangi restorandan, hangi kurye ile verildiÄŸini ve askÄ±da yemek olup olmadÄ±ÄŸÄ±nÄ± gÃ¶sterir.
SELECT 
    o.OrderID,
    o.OrderDate,
    u.FirstName + ' ' + u.LastName AS CustomerName,
    r.Name AS RestaurantName,
    c_user.FirstName + ' ' + c_user.LastName AS CourierName,
    o.TotalAmount,
    o.Status,
    CASE WHEN o.IsCharityOrder = 1 THEN 'Evet' ELSE 'HayÄ±r' END AS IsSuspendedMeal
FROM Orders o
INNER JOIN Users u ON o.CustomerID = u.UserID
INNER JOIN Restaurants r ON o.RestaurantID = r.RestaurantID
LEFT JOIN Couriers c ON o.CourierID = c.CourierID
LEFT JOIN Users c_user ON c.UserID = c_user.UserID;
GO

-- 2. Agregasyon ve Gruplama: RestoranlarÄ±n Ortalama Sepet TutarlarÄ±
-- Toplam 5'ten fazla sipariÅŸ alan restoranlarÄ±n ortalama sepet tutarlarÄ±nÄ± yÃ¼ksekten dÃ¼ÅŸÃ¼ÄŸe listeler.
SELECT 
    r.Name AS RestaurantName,
    COUNT(o.OrderID) AS TotalOrders,
    SUM(o.TotalAmount) AS TotalRevenue,
    AVG(o.TotalAmount) AS AverageBasketAmount
FROM Orders o
INNER JOIN Restaurants r ON o.RestaurantID = r.RestaurantID
-- WHERE o.OrderDate >= DATEADD(month, -1, GETDATE()) -- EÄŸer son 1 ay verisi olsaydÄ± eklenecek koÅŸul
GROUP BY r.Name
HAVING COUNT(o.OrderID) > 5
ORDER BY AverageBasketAmount DESC;
GO

-- 3. Alt Sorgu (Subquery): Platformu aktif kullanan ama hiÃ§ AskÄ±da Yemek baÄŸÄ±ÅŸÄ± yapmamÄ±ÅŸ mÃ¼ÅŸteriler
-- En az 1 sipariÅŸi olan ancak CharityTransactions tablosunda 'Donation' kaydÄ± bulunmayan kullanÄ±cÄ±lar (NOT EXISTS).
SELECT 
    u.UserID,
    u.FirstName,
    u.LastName,
    u.Email
FROM Users u
WHERE u.UserType = 'Customer'
AND EXISTS (
    -- Platformu aktif kullananlar (en az 1 sipariÅŸi var)
    SELECT 1 FROM Orders o WHERE o.CustomerID = u.UserID
)
AND NOT EXISTS (
    -- HiÃ§ baÄŸÄ±ÅŸ (Para veya Yemek) yapmamÄ±ÅŸ olanlar
    SELECT 1 FROM CharityTransactions ct 
    WHERE ct.UserID = u.UserID AND ct.TransactionType = 'Donation'
);
GO
