-- ==============================================================
-- 4. İNDEKSLEME (INDEXES)
-- ==============================================================

-- İndeks 1: Müşterilerin sipariş geçmişini hızlıca sorgulamak için
CREATE NONCLUSTERED INDEX idx_Orders_CustomerID 
ON Orders(CustomerID, OrderDate DESC);
GO

-- İndeks 2: Restoran menülerindeki aramaları hızlandırmak için
CREATE NONCLUSTERED INDEX idx_MenuItems_RestaurantID 
ON MenuItems(RestaurantID)
INCLUDE (ItemName, Price, IsActive);
GO
