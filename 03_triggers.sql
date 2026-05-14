-- ==============================================================
-- 3. TETİKLEYİCİLER (TRIGGERS)
-- ==============================================================

-- Tetikleyici 1: Sipariş 'Delivered' (Teslim Edildi) durumuna geçtiğinde restoranın toplam cirosunu güncelle
CREATE TRIGGER trg_UpdateRestaurantRevenue
ON Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Eğer Status kolonu 'Delivered' olarak güncellendiyse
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

-- Tetikleyici 2: Yeni bir bağış veya kullanım işlemi olduğunda CharityPool VEYA CharityMealsPool bakiyesini güncelle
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

    -- Sadece eklenen son satır üzerinden işlem yapıyoruz (Cursor veya bulk insert durumunda geliştirilebilir)
    SELECT TOP 1 
        @DonationCategory = DonationCategory,
        @TransactionType = TransactionType,
        @Amount = ISNULL(Amount, 0),
        @Quantity = ISNULL(Quantity, 0),
        @ItemID = ItemID
    FROM inserted;

    -- Havuzda para kaydı yoksa önce 1 tane oluştur
    IF NOT EXISTS (SELECT 1 FROM CharityPool)
    BEGIN
        INSERT INTO CharityPool (TotalMoneyBalance, LastUpdated) VALUES (0, GETDATE());
    END

    -- EĞER İŞLEM PARA (MONEY) İSE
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

    -- EĞER İŞLEM YEMEK (MEAL) İSE
    ELSE IF @DonationCategory = 'Meal'
    BEGIN
        IF @TransactionType = 'Donation'
        BEGIN
            -- Bu yemek daha önce bağışlanmışsa stoğunu artır
            IF EXISTS (SELECT 1 FROM CharityMealsPool WHERE ItemID = @ItemID)
            BEGIN
                UPDATE CharityMealsPool SET AvailableQuantity = AvailableQuantity + @Quantity, LastUpdated = GETDATE() WHERE ItemID = @ItemID;
            END
            -- İlk defa bağışlanıyorsa havuza ekle
            ELSE
            BEGIN
                INSERT INTO CharityMealsPool (ItemID, AvailableQuantity, LastUpdated) VALUES (@ItemID, @Quantity, GETDATE());
            END
        END
        ELSE IF @TransactionType = 'Usage'
        BEGIN
            -- İhtiyaç sahibi kullanıyorsa stoğu düş
            UPDATE CharityMealsPool SET AvailableQuantity = AvailableQuantity - @Quantity, LastUpdated = GETDATE() WHERE ItemID = @ItemID;
        END
    END
END;
GO
