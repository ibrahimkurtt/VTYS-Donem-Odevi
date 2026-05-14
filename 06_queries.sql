-- ==============================================================
-- 6. İLERİ DÜZEY SORGULAR (DQL & ANALİTİK)
-- ==============================================================

-- 1. JOIN Kullanımı: Detaylı Sipariş Fişi Sorgusu
-- Siparişin hangi müşteri tarafından, hangi restorandan, hangi kurye ile verildiğini ve askıda yemek olup olmadığını gösterir.
SELECT 
    o.OrderID,
    o.OrderDate,
    u.FirstName + ' ' + u.LastName AS CustomerName,
    r.Name AS RestaurantName,
    c_user.FirstName + ' ' + c_user.LastName AS CourierName,
    o.TotalAmount,
    o.Status,
    CASE WHEN o.IsCharityOrder = 1 THEN 'Evet' ELSE 'Hayır' END AS IsSuspendedMeal
FROM Orders o
INNER JOIN Users u ON o.CustomerID = u.UserID
INNER JOIN Restaurants r ON o.RestaurantID = r.RestaurantID
LEFT JOIN Couriers c ON o.CourierID = c.CourierID
LEFT JOIN Users c_user ON c.UserID = c_user.UserID;
GO

-- 2. Agregasyon ve Gruplama: Restoranların Ortalama Sepet Tutarları
-- Toplam 5'ten fazla sipariş alan restoranların ortalama sepet tutarlarını yüksekten düşüğe listeler.
SELECT 
    r.Name AS RestaurantName,
    COUNT(o.OrderID) AS TotalOrders,
    SUM(o.TotalAmount) AS TotalRevenue,
    AVG(o.TotalAmount) AS AverageBasketAmount
FROM Orders o
INNER JOIN Restaurants r ON o.RestaurantID = r.RestaurantID
-- WHERE o.OrderDate >= DATEADD(month, -1, GETDATE()) -- Eğer son 1 ay verisi olsaydı eklenecek koşul
GROUP BY r.Name
HAVING COUNT(o.OrderID) > 5
ORDER BY AverageBasketAmount DESC;
GO

-- 3. Alt Sorgu (Subquery): Platformu aktif kullanan ama hiç Askıda Yemek bağışı yapmamış müşteriler
-- En az 1 siparişi olan ancak CharityTransactions tablosunda 'Donation' kaydı bulunmayan kullanıcılar (NOT EXISTS).
SELECT 
    u.UserID,
    u.FirstName,
    u.LastName,
    u.Email
FROM Users u
WHERE u.UserType = 'Customer'
AND EXISTS (
    -- Platformu aktif kullananlar (en az 1 siparişi var)
    SELECT 1 FROM Orders o WHERE o.CustomerID = u.UserID
)
AND NOT EXISTS (
    -- Hiç bağış (Para veya Yemek) yapmamış olanlar
    SELECT 1 FROM CharityTransactions ct 
    WHERE ct.UserID = u.UserID AND ct.TransactionType = 'Donation'
);
GO
