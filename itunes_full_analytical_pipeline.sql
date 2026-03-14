-- CUSTOMER ANALYTICS
WITH CustomerSpend AS (
    SELECT 
        c.CustomerId, 
        CONCAT(c.FirstName, ' ', c.LastName) AS FullName,
        c.Country,
        SUM(i.Total) AS TotalSpent
    FROM Customer c
    JOIN Invoice i ON c.CustomerId = i.CustomerId
    GROUP BY c.CustomerId, c.FirstName, c.LastName, c.Country
)
SELECT *, 
       RANK() OVER (ORDER BY TotalSpent DESC) AS SpendRank
FROM CustomerSpend
LIMIT 10;

-- ●	What is the average customer lifetime value?
-- Step 1: Calculate total spend per individual customer
WITH CustomerSpend AS (
    SELECT 
        CustomerId, 
        SUM(Total) AS TotalSpent
    FROM Invoice
    GROUP BY CustomerId
)
-- Step 2: Calculate the overall average of those totals
SELECT 
    ROUND(AVG(TotalSpent), 2) AS AvgCustomerLifetimeValue
FROM CustomerSpend;

-- ●	How many customers have made repeat purchases versus one-time purchases?
WITH CustomerPurchaseCounts AS (
    -- Count the number of invoices for each customer
    SELECT 
        CustomerId, 
        COUNT(InvoiceId) AS TotalPurchases
    FROM Invoice
    GROUP BY CustomerId
)
-- Categorize and count the customers
SELECT 
    CASE 
        WHEN TotalPurchases = 1 THEN 'One-Time Purchaser'
        ELSE 'Repeat Purchaser' 
    END AS CustomerType,
    COUNT(CustomerId) AS NumberOfCustomers,
    -- Calculate the percentage of the total customer base
    ROUND(COUNT(CustomerId) * 100.0 / (SELECT COUNT(*) FROM Customer), 2) AS Percentage
FROM CustomerPurchaseCounts
GROUP BY 1;

-- ●	Which country generates the most revenue per customer?
SELECT 
    c.Country, 
    COUNT(DISTINCT c.CustomerId) AS TotalCustomers,
    SUM(i.Total) AS TotalRevenue,
    ROUND(SUM(i.Total) / COUNT(DISTINCT c.CustomerId), 2) AS RevenuePerCustomer
FROM Customer c
JOIN Invoice i ON c.CustomerId = i.CustomerId
GROUP BY c.Country
ORDER BY RevenuePerCustomer DESC 
LIMIT 1000;

-- ●	Which customers haven't made a purchase in the last 6 months?
-- First, let's find the most recent date in your specific data
SET @max_date = (SELECT MAX(InvoiceDate) FROM Invoice);

SELECT 
    c.FirstName, 
    c.LastName, 
    c.Email, 
    MAX(i.InvoiceDate) AS LastPurchaseDate
FROM Customer c
JOIN Invoice i ON c.CustomerId = i.CustomerId
GROUP BY c.CustomerId
-- Filter for those whose last purchase is more than 6 months before the 'end' of the data
HAVING LastPurchaseDate < DATE_SUB(@max_date, INTERVAL 6 MONTH)
ORDER BY LastPurchaseDate DESC;

-- SALES ANS REVENUE ANALYSIS
-- ●	What are the monthly revenue trends for the last two years?

SELECT 
    DATE_FORMAT(InvoiceDate, '%Y-%m') AS SalesMonth,
    SUM(Total) AS MonthlyRevenue,
    COUNT(InvoiceId) AS TransactionCount
FROM Invoice
GROUP BY SalesMonth
ORDER BY SalesMonth ASC;

-- ●	What is the average value of an invoice (purchase)?
SELECT 
    ROUND(AVG(Total), 2) AS AverageInvoiceValue
FROM Invoice;

-- ●	Which payment methods are used most frequently?
SELECT 
    BillingCountry, 
    COUNT(InvoiceId) AS TransactionCount,
    SUM(Total) AS TotalRevenue
FROM Invoice
GROUP BY BillingCountry
ORDER BY TransactionCount DESC;

-- ●	How much revenue does each sales representative contribute?
SELECT 
    e.FirstName, 
    e.LastName, 
    e.Title,
    COUNT(DISTINCT c.CustomerId) AS TotalCustomers,
    COUNT(i.InvoiceId) AS TotalSalesCount,
    SUM(i.Total) AS TotalRevenueContributed
FROM Employee e
JOIN Customer c ON e.EmployeeId = c.SupportRepId
JOIN Invoice i ON c.CustomerId = i.CustomerId
GROUP BY e.EmployeeId, e.FirstName, e.LastName, e.Title
ORDER BY TotalRevenueContributed DESC;

-- ●	Which months or quarters have peak music sales?
SELECT 
    DATE_FORMAT(InvoiceDate, '%Y') AS SalesYear,
    CASE 
        WHEN DATE_FORMAT(InvoiceDate, '%m') IN ('01', '02', '03') THEN 'Q1'
        WHEN DATE_FORMAT(InvoiceDate, '%m') IN ('04', '05', '06') THEN 'Q2'
        WHEN DATE_FORMAT(InvoiceDate, '%m') IN ('07', '08', '09') THEN 'Q3'
        ELSE 'Q4' 
    END AS Quarter,
    DATE_FORMAT(InvoiceDate, '%m') AS Month,
    SUM(Total) AS MonthlyRevenue,
    COUNT(InvoiceId) AS TotalInvoices
FROM Invoice
GROUP BY SalesYear, Quarter, Month
ORDER BY MonthlyRevenue DESC;

-- PRODUCT AND GENRE PERFORMANCE
-- ●	Which tracks generated the most revenue?
SELECT 
    t.Name AS TrackName, 
    art.Name AS ArtistName,
    SUM(il.UnitPrice * il.Quantity) AS TotalRevenue,
    COUNT(il.InvoiceLineId) AS PurchaseCount
FROM Track t
JOIN InvoiceLine il ON t.TrackId = il.TrackId
JOIN Album alb ON t.AlbumId = alb.AlbumId
JOIN Artist art ON alb.ArtistId = art.ArtistId
GROUP BY t.TrackId, t.Name, art.Name
ORDER BY TotalRevenue DESC
LIMIT 10;


-- ●	Which albums or playlists are most frequently included in purchases?
SELECT 
    a.Title AS AlbumTitle, 
    art.Name AS ArtistName, 
    COUNT(il.InvoiceLineId) AS TotalTracksSold
FROM Album a
JOIN Track t ON a.AlbumId = t.AlbumId
JOIN Artist art ON a.ArtistId = art.ArtistId
JOIN InvoiceLine il ON t.TrackId = il.TrackId
GROUP BY a.AlbumId, a.Title, art.Name
ORDER BY TotalTracksSold DESC
LIMIT 10;


-- ●	Are there any tracks or albums that have never been purchased?
SELECT 
    t.Name AS UnsoldTrack, 
    art.Name AS ArtistName
FROM Track t
JOIN Album alb ON t.AlbumId = alb.AlbumId
JOIN Artist art ON alb.ArtistId = art.ArtistId
LEFT JOIN InvoiceLine il ON t.TrackId = il.TrackId
WHERE il.InvoiceLineId IS NULL;


-- ●	What is the average price per track across different genres?
-- ●	How many tracks does the store have per genre and how does it correlate with sales?
SELECT 
    g.Name AS Genre,
    COUNT(DISTINCT t.TrackId) AS TracksInInventory,
    SUM(il.Quantity) AS TotalTracksSold,
    ROUND(AVG(t.UnitPrice), 2) AS AvgTrackPrice,
    SUM(il.UnitPrice * il.Quantity) AS TotalGenreRevenue
FROM Genre g
LEFT JOIN Track t ON g.GenreId = t.GenreId
LEFT JOIN InvoiceLine il ON t.TrackId = il.TrackId
GROUP BY g.GenreId, g.Name
ORDER BY TotalGenreRevenue DESC;

-- EMPLOYEE AND OPERATIONAL EFFICIENCY
-- ●	Which employees (support representatives) are managing the highest-spending customers?
SELECT 
    e.FirstName, 
    e.LastName, 
    c.FirstName AS CustomerFirstName, 
    c.LastName AS CustomerLastName, 
    SUM(i.Total) AS CustomerTotalSpend
FROM Employee e
JOIN Customer c ON e.EmployeeId = c.SupportRepId
JOIN Invoice i ON c.CustomerId = i.CustomerId
GROUP BY e.EmployeeId, c.CustomerId
ORDER BY CustomerTotalSpend DESC
LIMIT 5;


-- ●	What is the average number of customers per employee?
WITH CustomerCounts AS (
    SELECT 
        SupportRepId, 
        COUNT(CustomerId) AS NumCustomers
    FROM Customer
    GROUP BY SupportRepId
)
SELECT 
    ROUND(AVG(NumCustomers), 2) AS AvgCustomersPerEmployee
FROM CustomerCounts;

-- ●	Which employee regions bring in the most revenue?
SELECT 
    e.City AS EmployeeCity, 
    e.State AS EmployeeState, 
    SUM(i.Total) AS TotalRevenue
FROM Employee e
JOIN Customer c ON e.EmployeeId = c.SupportRepId
JOIN Invoice i ON c.CustomerId = i.CustomerId
GROUP BY e.City, e.State
ORDER BY TotalRevenue DESC;

-- GEOGRAPHICAL TRENDS
-- ●	Which countries or cities have the highest number of customers?
SELECT 
    Country, 
    City, 
    COUNT(CustomerId) AS CustomerCount
FROM Customer
GROUP BY Country, City
ORDER BY CustomerCount DESC
LIMIT 10;


-- ●	How does revenue vary by region?
SELECT 
    BillingCountry, 
    SUM(Total) AS TotalRevenue,
    COUNT(InvoiceId) AS TotalInvoices,
    ROUND(AVG(Total), 2) AS AvgInvoiceValue
FROM Invoice
GROUP BY BillingCountry
ORDER BY TotalRevenue DESC;


-- ●	Are there any underserved geographic regions (high users, low sales)?
SELECT 
    c.Country, 
    COUNT(DISTINCT c.CustomerId) AS TotalCustomers,
    SUM(i.Total) AS TotalRevenue,
    ROUND(SUM(i.Total) / COUNT(DISTINCT c.CustomerId), 2) AS RevenuePerCustomer
FROM Customer c
JOIN Invoice i ON c.CustomerId = i.CustomerId
GROUP BY c.Country
HAVING TotalCustomers > 1  -- Filter for regions with a base to analyze
ORDER BY RevenuePerCustomer ASC;

-- CUSTOMER RETENTION AND PURCHASE PATTERNS
-- ●	What is the distribution of purchase frequency per customer?
SELECT 
    PurchaseCount, 
    COUNT(CustomerId) AS NumberOfCustomers
FROM (
    SELECT CustomerId, COUNT(InvoiceId) AS PurchaseCount
    FROM Invoice
    GROUP BY CustomerId
) AS CustomerStats
GROUP BY PurchaseCount
ORDER BY PurchaseCount ASC;


-- ●	How long is the average time between customer purchases?
WITH PurchaseIntervals AS (
    SELECT 
        CustomerId,
        InvoiceDate,
        LAG(InvoiceDate) OVER (PARTITION BY CustomerId ORDER BY InvoiceDate) AS PreviousInvoiceDate
    FROM Invoice
)
SELECT 
    ROUND(AVG(DATEDIFF(InvoiceDate, PreviousInvoiceDate)), 2) AS AvgDaysBetweenPurchases
FROM PurchaseIntervals
WHERE PreviousInvoiceDate IS NOT NULL;


-- ●	What percentage of customers purchase tracks from more than one genre?
WITH CustomerGenreCount AS (
    SELECT 
        i.CustomerId, 
        COUNT(DISTINCT t.GenreId) AS DistinctGenres
    FROM Invoice i
    JOIN InvoiceLine il ON i.InvoiceId = il.InvoiceId
    JOIN Track t ON il.TrackId = t.TrackId
    GROUP BY i.CustomerId
)
SELECT 
    (SELECT COUNT(*) FROM CustomerGenreCount WHERE DistinctGenres > 1) * 100.0 / 
    (SELECT COUNT(*) FROM Customer) AS PercentMultiGenreCustomers;


-- OPERATIONAL OPTIMIZATION
-- ●	What are the most common combinations of tracks purchased together?
SELECT 
    t1.Name AS Track_A, 
    t2.Name AS Track_B, 
    COUNT(*) AS TimesPurchasedTogether
FROM InvoiceLine il1
JOIN InvoiceLine il2 ON il1.InvoiceId = il2.InvoiceId AND il1.TrackId < il2.TrackId
JOIN Track t1 ON il1.TrackId = t1.TrackId
JOIN Track t2 ON il2.TrackId = t2.TrackId
GROUP BY Track_A, Track_B
ORDER BY TimesPurchasedTogether DESC
LIMIT 10;


-- ●	Are there pricing patterns that lead to higher or lower sales?
SELECT 
    UnitPrice, 
    COUNT(TrackId) AS InventoryCount,
    SUM(Quantity) AS TotalUnitsSold,
    SUM(UnitPrice * Quantity) AS TotalRevenueGenerated
FROM InvoiceLine
GROUP BY UnitPrice
ORDER BY TotalUnitsSold DESC;


-- ●	Which media types (e.g., MPEG, AAC) are declining or increasing in usage?
SELECT 
    mt.Name AS MediaTypeName,
    DATE_FORMAT(i.InvoiceDate, '%Y') AS SalesYear,
    COUNT(il.InvoiceLineId) AS TracksSold
FROM MediaType mt
JOIN Track t ON mt.MediaTypeId = t.MediaTypeId
JOIN InvoiceLine il ON t.TrackId = il.TrackId
JOIN Invoice i ON il.InvoiceId = i.InvoiceId
GROUP BY MediaTypeName, SalesYear
ORDER BY SalesYear ASC, TracksSold DESC;

