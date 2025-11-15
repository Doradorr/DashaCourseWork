-- SQL скрипт для створення бази даних та таблиць
-- Виконайте цей скрипт, якщо потрібно створити БД вручну

CREATE DATABASE IF NOT EXISTS LibraryDB 
CHARACTER SET utf8mb4 
COLLATE utf8mb4_unicode_ci;

USE LibraryDB;

-- Таблиця користувачів
CREATE TABLE IF NOT EXISTS Users (
    Id VARCHAR(36) PRIMARY KEY,
    FirstName VARCHAR(100) NOT NULL,
    LastName VARCHAR(100) NOT NULL,
    AcademicGroup VARCHAR(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Таблиця документів
CREATE TABLE IF NOT EXISTS Documents (
    Id VARCHAR(36) PRIMARY KEY,
    Title VARCHAR(200) NOT NULL,
    Author VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Таблиця видач
CREATE TABLE IF NOT EXISTS Loans (
    Id VARCHAR(36) PRIMARY KEY,
    UserId VARCHAR(36) NOT NULL,
    DocumentId VARCHAR(36) NOT NULL,
    LoanDate DATETIME NOT NULL,
    ReturnDate DATETIME NULL,
    FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE,
    FOREIGN KEY (DocumentId) REFERENCES Documents(Id) ON DELETE CASCADE,
    INDEX idx_user_id (UserId),
    INDEX idx_document_id (DocumentId)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

