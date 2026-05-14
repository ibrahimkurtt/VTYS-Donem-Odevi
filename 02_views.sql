-- ==============================================================
-- 2. GÖRÜNÜMLER (VIEWS)
-- ==============================================================

-- Görünüm 1: Aktif restoranların menülerini daha kolay listelemek için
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

-- Görünüm 2: Askıda Yemek Havuzunun güncel durumu (Hem Para Hem Yemek İstatisikleri)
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
