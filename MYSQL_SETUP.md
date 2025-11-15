# Налаштування MySQL для Студентської бібліотеки

## Встановлення MySQL

### macOS (використовуючи Homebrew)
```bash
brew install mysql
brew services start mysql
```

### Ubuntu/Debian
```bash
sudo apt update
sudo apt install mysql-server
sudo systemctl start mysql
sudo systemctl enable mysql
```

### Windows
Завантажте MySQL Installer з офіційного сайту: https://dev.mysql.com/downloads/installer/

## Налаштування підключення

### Варіант 1: Використання appsettings.json

Відредагуйте файл `Library.PL/appsettings.json`:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=localhost;Database=LibraryDB;User=root;Password=ваш_пароль;Port=3306"
  }
}
```

Замініть `ваш_пароль` на ваш пароль MySQL root користувача.

### Варіант 2: Введення параметрів при запуску

Якщо `appsettings.json` не містить connection string, програма запросить параметри підключення при запуску.

## Створення бази даних

### Автоматичне створення

Програма автоматично створить базу даних та таблиці при першому запуску, якщо користувач має права на створення БД.

### Ручне створення

Якщо потрібно створити БД вручну, виконайте SQL скрипт:

```bash
mysql -u root -p < database.sql
```

Або виконайте команди в MySQL CLI:

```sql
CREATE DATABASE LibraryDB;
USE LibraryDB;
-- Далі виконайте SQL з файлу database.sql
```

## Налаштування користувача MySQL (опціонально)

Для безпеки рекомендується створити окремого користувача:

```sql
CREATE USER 'library_user'@'localhost' IDENTIFIED BY 'ваш_пароль';
GRANT ALL PRIVILEGES ON LibraryDB.* TO 'library_user'@'localhost';
FLUSH PRIVILEGES;
```

Потім використовуйте цього користувача в connection string:
```
Server=localhost;Database=LibraryDB;User=library_user;Password=ваш_пароль;Port=3306
```

## Перевірка підключення

Перевірте, що MySQL сервер запущений:

### macOS/Linux
```bash
mysql -u root -p
```

### Windows
Використовуйте MySQL Command Line Client або перевірте через Services.

## Збірка та запуск проєкту

```bash
# Збірка
dotnet build Library.sln

# Запуск
dotnet run --project Library.PL/Library.PL.csproj
```

## Усунення проблем

### Помилка: "Access denied for user"
- Перевірте правильність пароля
- Переконайтеся, що користувач існує та має права

### Помилка: "Can't connect to MySQL server"
- Перевірте, що MySQL сервер запущений
- Перевірте порт (за замовчуванням 3306)
- Перевірте firewall налаштування

### Помилка: "Unknown database"
- Переконайтеся, що база даних створена
- Перевірте назву бази даних в connection string

## Структура бази даних

### Таблиця Users
- `Id` (VARCHAR(36), PRIMARY KEY) - унікальний ідентифікатор
- `FirstName` (VARCHAR(100)) - ім'я
- `LastName` (VARCHAR(100)) - прізвище
- `AcademicGroup` (VARCHAR(50)) - академічна група

### Таблиця Documents
- `Id` (VARCHAR(36), PRIMARY KEY) - унікальний ідентифікатор
- `Title` (VARCHAR(200)) - назва документа
- `Author` (VARCHAR(100)) - автор

### Таблиця Loans
- `Id` (VARCHAR(36), PRIMARY KEY) - унікальний ідентифікатор
- `UserId` (VARCHAR(36), FOREIGN KEY) - посилання на Users
- `DocumentId` (VARCHAR(36), FOREIGN KEY) - посилання на Documents
- `LoanDate` (DATETIME) - дата видачі
- `ReturnDate` (DATETIME, NULL) - дата повернення (NULL якщо не повернено)

