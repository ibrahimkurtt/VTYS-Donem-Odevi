-- ==============================================================
-- VTYS-1 DÖNEM PROJESİ: ÇEVRİMİÇİ YEMEK SİPARİŞ PLATFORMU
-- ÖZEL MODÜL: ASKIDA YEMEK (PARA VE YEMEK DESTEKLİ)
-- ==============================================================

-- ==============================================================
-- 1. VERİ TANIMLAMA VE KISITLAMALAR (DDL & CONSTRAINTS)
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
    IsActive BIT DEFAULT 1, -- Soft Delete için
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

-- Askıda Yemek Havuzu (Sadece Para Bakiyesini Tutar)
CREATE TABLE CharityPool (
    PoolID INT PRIMARY KEY IDENTITY(1,1),
    TotalMoneyBalance DECIMAL(10,2) DEFAULT 0.00,
    LastUpdated DATETIME DEFAULT GETDATE()
);

-- Askıda Yemek Havuzu (Spesifik Yemek Stoklarını Tutar)
CREATE TABLE CharityMealsPool (
    MealPoolID INT PRIMARY KEY IDENTITY(1,1),
    ItemID INT NOT NULL UNIQUE, -- Aynı yemekten tekrar bağışlanırsa miktar (AvailableQuantity) güncellenecek
    AvailableQuantity INT NOT NULL DEFAULT 0 CHECK (AvailableQuantity >= 0),
    LastUpdated DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (ItemID) REFERENCES MenuItems(ItemID)
);

-- Askıda Yemek Bağış ve Kullanım Hareketleri (Hem Para Hem Yemek)
CREATE TABLE CharityTransactions (
    TransactionID INT PRIMARY KEY IDENTITY(1,1),
    UserID INT NOT NULL, -- Bağış yapan veya kullanan
    TransactionType NVARCHAR(20) NOT NULL CHECK (TransactionType IN ('Donation', 'Usage')),
    DonationCategory NVARCHAR(20) NOT NULL CHECK (DonationCategory IN ('Money', 'Meal')),
    Amount DECIMAL(10,2) NULL, -- Sadece Para (Money) ise dolu
    ItemID INT NULL, -- Sadece Yemek (Meal) ise dolu
    Quantity INT NULL, -- Sadece Yemek (Meal) ise dolu
    TransactionDate DATETIME DEFAULT GETDATE(),
    IsAnonymous BIT DEFAULT 0, -- Bağış gizli mi?
    FOREIGN KEY (UserID) REFERENCES Users(UserID),
    FOREIGN KEY (ItemID) REFERENCES MenuItems(ItemID)
);

-- Siparişler Tablosu
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT NOT NULL,
    RestaurantID INT NOT NULL,
    CourierID INT,
    OrderDate DATETIME DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2) NOT NULL CHECK (TotalAmount >= 0),
    Status NVARCHAR(50) NOT NULL CHECK (Status IN ('Preparing', 'On the Way', 'Delivered', 'Cancelled')),
    IsCharityOrder BIT DEFAULT 0, -- Askıda yemek kullanılarak mı verildi?
    FOREIGN KEY (CustomerID) REFERENCES Users(UserID),
    FOREIGN KEY (RestaurantID) REFERENCES Restaurants(RestaurantID),
    FOREIGN KEY (CourierID) REFERENCES Couriers(CourierID)
);

-- Sipariş Detayları Tablosu
CREATE TABLE OrderDetails (
    OrderDetailID INT PRIMARY KEY IDENTITY(1,1),
    OrderID INT NOT NULL,
    ItemID INT NOT NULL,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(10,2) NOT NULL CHECK (UnitPrice >= 0),
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID),
    FOREIGN KEY (ItemID) REFERENCES MenuItems(ItemID)
);
