# Повна Документація Коду - Система Управління Студентською Бібліотекою

## Зміст
1. [Огляд Проєкту](#огляд-проєкту)
2. [Архітектура](#архітектура)
3. [Шар Доступу до Даних (DAL)](#шар-доступу-до-даних-dal)
4. [Шар Бізнес-Логіки (BLL)](#шар-бізнес-логіки-bll)
5. [Шар Представлення (PL)](#шар-представлення-pl)
6. [Шар Тестування](#шар-тестування)
7. [Схема Бази Даних](#схема-бази-даних)
8. [Приклади Потоку Коду](#приклади-потоку-коду)
9. [Використані Патерни Проєктування](#використані-патерни-проєктування)
10. [Пояснення Ключових Концепцій](#пояснення-ключових-концепцій)

---

## Огляд Проєкту

Це **Система Управління Студентською Бібліотекою**, побудована на C# та .NET 8.0. Це консольний застосунок, який керує:
- **Користувачами** (студентами)
- **Документами** (книгами)
- **Видачами** (операціями з видачею книг)

Система використовує **тришарову архітектуру** (DAL → BLL → PL) з комплексним модульним тестуванням.

### Ключові Можливості
- Управління користувачами (CRUD операції)
- Управління документами (CRUD операції)
- Управління видачами з бізнес-правилами (максимум 4 видачі на користувача)
- Функціонал пошуку
- Можливості сортування
- Інтеграція з MySQL базою даних
- Автоматична ініціалізація бази даних

---

## Архітектура

### Тришарова Архітектура

```
┌─────────────────────────────────────┐
│   Шар Представлення (PL)            │
│   - Консольний інтерфейс            │
│   - Введення/Виведення даних        │
│   - Навігація по меню               │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│   Шар Бізнес-Логіки (BLL)           │
│   - Сервіси (User, Document, Loan) │
│   - Бізнес-Правила та Валідація    │
│   - Моделі                          │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│   Шар Доступу до Даних (DAL)        │
│   - Патерн Репозиторій              │
│   - Інтеграція з MySQL              │
│   - Операції з Базою Даних          │
└─────────────────────────────────────┘
```

### Структура Проєкту
```
Library.sln
├── Library.DAL/          # Шар Доступу до Даних
│   ├── IRepository.cs
│   └── MySqlRepository.cs
├── Library.BLL/          # Шар Бізнес-Логіки
│   ├── Models/
│   │   ├── User.cs
│   │   ├── Document.cs
│   │   └── Loan.cs
│   ├── Services/
│   │   ├── UserService.cs
│   │   ├── DocumentService.cs
│   │   └── LoanService.cs
│   └── Exceptions/
│       └── LoanLimitExceededException.cs
├── Library.PL/           # Шар Представлення
│   ├── Program.cs
│   ├── RepositoryFactory.cs
│   └── appsettings.json
└── Library.Tests/        # Модульні Тести
    ├── Mocks/
    │   └── MockRepository.cs
    └── Services/
        ├── UserServiceTests.cs
        ├── DocumentServiceTests.cs
        └── LoanServiceTests.cs
```

---

## Шар Доступу до Даних (DAL)

### Інтерфейс IRepository<T>

**Призначення**: Узагальнений інтерфейс репозиторію, що визначає стандартні CRUD операції.

**Розташування**: `Library.DAL/IRepository.cs`

```csharp
public interface IRepository<T> where T : class
{
    List<T> GetAll();           // Отримати всі сутності
    T? GetById(string id);     // Отримати сутність за ID
    void Add(T entity);         // Додати нову сутність
    void Update(T entity);      // Оновити існуючу сутність
    void Delete(string id);     // Видалити сутність за ID
    void Save();                // Зберегти зміни (для MySQL - no-op)
}
```

**Ключові Моменти**:
- **Узагальнений**: Працює з будь-яким типом сутності `T`
- **Обмеження**: `where T : class` гарантує, що T є типом-посиланням
- **Nullable повернення**: `GetById` повертає `T?` (nullable), якщо не знайдено

### Реалізація MySqlRepository<T>

**Призначення**: Конкретна реалізація `IRepository<T>` з використанням бази даних MySQL.

**Розташування**: `Library.DAL/MySqlRepository.cs`

**Параметри Конструктора**:
```csharp
public MySqlRepository(
    string connectionString,                    // Рядок підключення MySQL
    string tableName,                          // Назва таблиці в БД
    Func<T, string> getIdFunc,                 // Функція для отримання ID з сутності
    Func<T, Dictionary<string, object>> toDictionaryFunc,  // Конвертація сутності в словник
    Func<MySqlDataReader, T> fromReaderFunc    // Конвертація рядка БД в сутність
)
```

**Як Це Працює**:

1. **GetAll()**: Виконує `SELECT * FROM {tableName}`
   - Відкриває з'єднання
   - Читає всі рядки
   - Конвертує кожен рядок в сутність за допомогою `fromReaderFunc`
   - Повертає список сутностей

2. **GetById(string id)**: Виконує `SELECT * FROM {tableName} WHERE Id = @Id`
   - Використовує параметризований запит (запобігає SQL ін'єкціям)
   - Повертає сутність або null, якщо не знайдено

3. **Add(T entity)**: Виконує `INSERT INTO {tableName} (...) VALUES (...)`
   - Конвертує сутність в словник
   - Будує динамічний INSERT запит
   - Використовує параметризований запит

4. **Update(T entity)**: Виконує `UPDATE {tableName} SET ... WHERE Id = @Id`
   - Виключає `Id` з оновлення (незмінний)
   - Оновлює всі інші властивості

5. **Delete(string id)**: Виконує `DELETE FROM {tableName} WHERE Id = @Id`
   - Перевіряє існування сутності перед видаленням

**Ключові Рішення Проєктування**:
- **Узагальнена реалізація**: Один клас обробляє всі типи сутностей
- **Функціональні делегати**: Гнучке мапування між сутностями та базою даних
- **Параметризовані запити**: Безпека від SQL ін'єкцій
- **Using statements**: Автоматичне звільнення ресурсів (з'єднання, команди, читачі)

---

## Шар Бізнес-Логіки (BLL)

### Моделі

#### Модель User
**Розташування**: `Library.BLL/Models/User.cs`

```csharp
public class User
{
    public string Id { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string AcademicGroup { get; set; } = string.Empty;
    
    public override string ToString()
    {
        return $"{LastName} {FirstName} (Група: {AcademicGroup})";
    }
}
```

**Властивості**:
- `Id`: Унікальний ідентифікатор (GUID рядок)
- `FirstName`: Ім'я студента
- `LastName`: Прізвище студента
- `AcademicGroup`: Код академічної групи (наприклад, "КН-21")

#### Модель Document
**Розташування**: `Library.BLL/Models/Document.cs`

```csharp
public class Document
{
    public string Id { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Author { get; set; } = string.Empty;
    
    public override string ToString()
    {
        return $"\"{Title}\" - {Author}";
    }
}
```

#### Модель Loan
**Розташування**: `Library.BLL/Models/Loan.cs`

```csharp
public class Loan
{
    public string Id { get; set; } = string.Empty;
    public string UserId { get; set; } = string.Empty;
    public string DocumentId { get; set; } = string.Empty;
    public DateTime LoanDate { get; set; }
    public DateTime? ReturnDate { get; set; }  // Nullable - null якщо не повернено
    
    public bool IsReturned => ReturnDate.HasValue;  // Обчислювана властивість
}
```

**Ключові Моменти**:
- `ReturnDate` є nullable (`DateTime?`) - `null` означає, що документ ще виданий
- `IsReturned` є обчислюваною властивістю (без сеттера)

### Сервіси

#### UserService

**Розташування**: `Library.BLL/Services/UserService.cs`

**Залежність**: `IRepository<User>`

**Ключові Методи**:

1. **AddUser(User user)**
   - Валідує: FirstName, LastName, AcademicGroup не можуть бути порожніми
   - Автоматично генерує GUID, якщо `Id` порожній
   - Додає до репозиторію

2. **DeleteUser(string userId)**
   - Валідує, що userId не порожній
   - Видаляє з репозиторію

3. **UpdateUser(User user)**
   - Валідує всі обов'язкові поля
   - Оновлює в репозиторії

4. **GetUserById(string userId)**
   - Повертає користувача або null

5. **GetAllUsers()**
   - Повертає всіх користувачів

6. **SortUsersByFirstName/LastName/Group(bool ascending)**
   - Використовує LINQ `OrderBy` або `OrderByDescending`
   - Повертає відсортований список

7. **SearchUsers(string keyword)**
   - Пошук без урахування регістру
   - Шукає в FirstName, LastName, AcademicGroup
   - Повертає відповідних користувачів

**Логіка Валідації**:
```csharp
if (string.IsNullOrWhiteSpace(user.FirstName))
    throw new ArgumentException("Ім'я не може бути порожнім", nameof(user));
```

#### DocumentService

**Розташування**: `Library.BLL/Services/DocumentService.cs`

**Подібна структура до UserService**, але для документів:
- Валідує Title та Author
- Надає сортування за Title/Author
- Пошук за Title/Author

#### LoanService

**Розташування**: `Library.BLL/Services/LoanService.cs`

**Залежності**: 
- `IRepository<Loan>`
- `IRepository<User>`
- `IRepository<Document>`

**Ключові Бізнес-Правила**:

1. **LoanDocument(string userId, string documentId)**
   - Валідує, що userId та documentId не порожні
   - Перевіряє існування користувача
   - Перевіряє існування документа
   - Перевіряє доступність документа (не виданий вже)
   - **Застосовує ліміт видач**: Користувач не може мати 4 або більше активних видач
   - Створює новий запис Loan з поточною датою

2. **ReturnDocument(string documentId)**
   - Знаходить активну видачу для документа
   - Встановлює `ReturnDate` на поточну дату
   - Оновлює запис видачі

3. **GetDocumentsByUserId(string userId)**
   - Отримує всі активні видачі користувача
   - Отримує відповідні документи
   - Повертає список документів

4. **IsDocumentAvailable(string documentId)**
   - Перевіряє, чи має документ активну видачу
   - Повертає `true` якщо доступний, `false` якщо виданий

**Логіка Ліміту Видач**:
```csharp
var userActiveLoans = GetActiveLoansByUserId(userId);
if (userActiveLoans.Count >= 4)
    throw new LoanLimitExceededException();
```

**Приватні Допоміжні Методи**:
- `GetActiveLoanByDocumentId(string documentId)`: Знаходить видачу, де `ReturnDate` є null
- `GetActiveLoansByUserId(string userId)`: Отримує всі неповернуті видачі користувача

### Власний Виняток

**LoanLimitExceededException**
**Розташування**: `Library.BLL/Exceptions/LoanLimitExceededException.cs`

```csharp
public class LoanLimitExceededException : Exception
{
    public LoanLimitExceededException() 
        : base("Користувач вже має максимальну кількість виданих документів (4)")
    {
    }
}
```

**Призначення**: Специфічний виняток для порушення бізнес-правила (перевищення ліміту видач)

---

## Шар Представлення (PL)

### Program.cs

**Розташування**: `Library.PL/Program.cs`

**Точка Входу**: `Main(string[] args)`

**Потік Виконання**:
1. Отримати рядок підключення (з `appsettings.json` або введення користувача)
2. Ініціалізувати базу даних (створити таблиці, якщо потрібно)
3. Ініціалізувати сервіси (створити репозиторії та сервіси)
4. Показати головне меню (цикл до виходу)

**Структура Меню**:
```
Головне Меню
├── 1. Управління Користувачами
│   ├── Додати Користувача
│   ├── Видалити Користувача
│   ├── Редагувати Користувача
│   ├── Переглянути Всіх Користувачів
│   └── Знайти Користувача
├── 2. Управління Документами
│   ├── Додати Документ
│   ├── Видалити Документ
│   ├── Редагувати Документ
│   ├── Переглянути Всі Документи
│   └── Знайти Документ
├── 3. Операції з Видачами
│   ├── Видати Документ
│   ├── Повернути Документ
│   ├── Переглянути Документи Користувача
│   └── Перевірити Статус Документа
├── 4. Пошук
│   ├── Пошук Користувачів
│   └── Пошук Документів
└── 5. Вихід
```

**Ключові Методи**:

- **GetConnectionString()**: Завантажує з конфігурації або запитує користувача
- **InitializeServices()**: Створює репозиторії та сервіси за допомогою фабрики
- **ShowMainMenu()**: Головний цикл меню
- **ShowUserManagementMenu()**: Меню операцій з користувачами
- **ShowDocumentManagementMenu()**: Меню операцій з документами
- **ShowLoanManagementMenu()**: Меню операцій з видачами
- **ShowSearchMenu()**: Меню операцій пошуку

**Допоміжні Методи**:
- `ReadString(string prompt)`: Читає введення користувача
- `ReadNonEmptyString(string prompt)`: Читає непорожнє введення (валідує)
- `ShowSuccess(string message)`: Відображає повідомлення про успіх (зелений)
- `ShowError(string message)`: Відображає повідомлення про помилку (червоний)
- `WaitForKeyPress()`: Призупиняє виконання для введення користувача

**Обробка Помилок**:
- Блоки try-catch навколо всіх операцій
- Зрозумілі повідомлення про помилки
- Коректна обробка помилок підключення до бази даних

### RepositoryFactory

**Розташування**: `Library.PL/RepositoryFactory.cs`

**Призначення**: Патерн Фабрика для створення репозиторіїв з правильною конфігурацією

**Методи**:

1. **CreateUserRepository(string connectionString)**
   - Створює `MySqlRepository<User>`
   - Налаштовує назву таблиці: "Users"
   - Надає функції мапування:
     - `getIdFunc`: `u => u.Id`
     - `toDictionaryFunc`: Конвертує User в словник
     - `fromReaderFunc`: Конвертує MySqlDataReader в User

2. **CreateDocumentRepository(string connectionString)**
   - Подібно для сутності Document
   - Таблиця: "Documents"

3. **CreateLoanRepository(string connectionString)**
   - Подібно для сутності Loan
   - Таблиця: "Loans"
   - Обробляє nullable `ReturnDate`

4. **InitializeDatabase(string connectionString)**
   - Створює базу даних, якщо не існує
   - Створює таблиці: Users, Documents, Loans
   - Налаштовує зовнішні ключі та індекси
   - Використовує `CREATE TABLE IF NOT EXISTS` (ідемпотентна операція)

**Створення Схеми Бази Даних**:
```csharp
CREATE TABLE IF NOT EXISTS Users (
    Id VARCHAR(36) PRIMARY KEY,
    FirstName VARCHAR(100) NOT NULL,
    LastName VARCHAR(100) NOT NULL,
    AcademicGroup VARCHAR(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

**Обмеження Зовнішніх Ключів**:
```csharp
FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE,
FOREIGN KEY (DocumentId) REFERENCES Documents(Id) ON DELETE CASCADE
```

**Індекси**:
- `idx_user_id` на `UserId`
- `idx_document_id` на `DocumentId`

---

## Шар Тестування

### MockRepository<T>

**Розташування**: `Library.Tests/Mocks/MockRepository.cs`

**Призначення**: Реалізація `IRepository<T>` в пам'яті для тестування

**Реалізація**:
- Використовує `List<T>` для зберігання сутностей в пам'яті
- Реалізує всі методи `IRepository<T>`
- Без залежності від бази даних
- Швидкі та ізольовані тести

**Ключові Методи**:
- `GetAll()`: Повертає копію списку
- `GetById(string id)`: LINQ `FirstOrDefault`
- `Add(T entity)`: Додає до списку
- `Update(T entity)`: Знаходить та замінює в списку
- `Delete(string id)`: Видаляє зі списку

### Тестові Класи

#### UserServiceTests
**Розташування**: `Library.Tests/Services/UserServiceTests.cs`

**Покриття Тестами**:
- ✅ Додати користувача (валідний)
- ✅ Додати користувача (невалідний: порожні поля)
- ✅ Видалити користувача
- ✅ Оновити користувача
- ✅ Отримати користувача за ID
- ✅ Отримати всіх користувачів
- ✅ Сортувати користувачів (за ім'ям, прізвищем, групою)
- ✅ Шукати користувачів

**Патерн Тестування (AAA)**:
```csharp
[TestMethod]
public void AddUser_ValidUser_ShouldAddSuccessfully()
{
    // Arrange (Підготовка)
    var user = new User { ... };
    
    // Act (Дія)
    _userService.AddUser(user);
    
    // Assert (Перевірка)
    Assert.AreEqual(1, allUsers.Count);
}
```

#### DocumentServiceTests
**Розташування**: `Library.Tests/Services/DocumentServiceTests.cs`

**Подібна структура до UserServiceTests**, але для документів

#### LoanServiceTests
**Розташування**: `Library.Tests/Services/LoanServiceTests.cs`

**Комплексне Покриття Тестами** (100% LoanService):
- ✅ Видати документ (валідно)
- ✅ Видати документ (невалідно: порожні ID)
- ✅ Видати документ (неіснуючий користувач/документ)
- ✅ Видати документ (вже виданий)
- ✅ **Застосування ліміту видач** (максимум 4 видачі)
- ✅ Повернути документ
- ✅ Отримати документи за ID користувача
- ✅ Перевірити доступність документа
- ✅ Граничні випадки (порожні ID, неіснуючі сутності)

**Тести Ліміту Видач**:
```csharp
[TestMethod]
[ExpectedException(typeof(LoanLimitExceededException))]
public void LoanDocument_ExceedLoanLimit_ShouldThrowLoanLimitExceededException()
{
    // Створити 4 видачі, потім спробувати 5-ту
    // Має викинути виняток
}
```

---

## Схема Бази Даних

### Таблиці

#### Таблиця Users
```sql
CREATE TABLE Users (
    Id VARCHAR(36) PRIMARY KEY,
    FirstName VARCHAR(100) NOT NULL,
    LastName VARCHAR(100) NOT NULL,
    AcademicGroup VARCHAR(50) NOT NULL
);
```

#### Таблиця Documents
```sql
CREATE TABLE Documents (
    Id VARCHAR(36) PRIMARY KEY,
    Title VARCHAR(200) NOT NULL,
    Author VARCHAR(100) NOT NULL
);
```

#### Таблиця Loans
```sql
CREATE TABLE Loans (
    Id VARCHAR(36) PRIMARY KEY,
    UserId VARCHAR(36) NOT NULL,
    DocumentId VARCHAR(36) NOT NULL,
    LoanDate DATETIME NOT NULL,
    ReturnDate DATETIME NULL,
    FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE,
    FOREIGN KEY (DocumentId) REFERENCES Documents(Id) ON DELETE CASCADE,
    INDEX idx_user_id (UserId),
    INDEX idx_document_id (DocumentId)
);
```

**Зв'язки**:
- `Loans.UserId` → `Users.Id` (Багато-до-Одного)
- `Loans.DocumentId` → `Documents.Id` (Багато-до-Одного)

**Каскадне Видалення**: Коли користувач/документ видаляється, пов'язані видачі автоматично видаляються

---

## Приклади Потоку Коду

### Приклад 1: Додавання Користувача

```
Введення Користувача
    ↓
Program.AddUser()
    ↓
UserService.AddUser(user)
    ├── Валідує: FirstName, LastName, AcademicGroup
    ├── Генерує GUID, якщо Id порожній
    └── Викликає repository.Add(user)
            ↓
        MySqlRepository<User>.Add(user)
            ├── Конвертує user в словник
            ├── Будує INSERT запит
            ├── Відкриває з'єднання MySQL
            ├── Виконує INSERT
            └── Закриває з'єднання
```

### Приклад 2: Видача Документа

```
Введення Користувача (userId, documentId)
    ↓
Program.LoanDocument()
    ↓
LoanService.LoanDocument(userId, documentId)
    ├── Валідує ID не порожні
    ├── Перевіряє існування користувача (userRepository.GetById)
    ├── Перевіряє існування документа (documentRepository.GetById)
    ├── Перевіряє доступність документа (GetActiveLoanByDocumentId)
    ├── Перевіряє ліміт видач (GetActiveLoansByUserId)
    │   └── Якщо count >= 4: викидає LoanLimitExceededException
    ├── Створює новий об'єкт Loan
    └── Викликає loanRepository.Add(loan)
            ↓
        MySqlRepository<Loan>.Add(loan)
            └── Вставляє в таблицю Loans
```

### Приклад 3: Повернення Документа

```
Введення Користувача (documentId)
    ↓
Program.ReturnDocument()
    ↓
LoanService.ReturnDocument(documentId)
    ├── Валідує documentId не порожній
    ├── Отримує активну видачу (GetActiveLoanByDocumentId)
    ├── Встановлює ReturnDate = DateTime.Now
    └── Викликає loanRepository.Update(loan)
            ↓
        MySqlRepository<Loan>.Update(loan)
            └── Оновлює таблицю Loans (встановлює ReturnDate)
```

---

## Використані Патерни Проєктування

### 1. Патерн Репозиторій
**Призначення**: Абстрагує логіку доступу до даних
**Реалізація**: Інтерфейс `IRepository<T>` з реалізацією `MySqlRepository<T>`
**Переваги**: 
- Розділення відповідальностей
- Легко замінити джерело даних (MySQL → файл, тощо)
- Тестований (можна використовувати MockRepository)

### 2. Патерн Фабрика
**Призначення**: Централізоване створення об'єктів
**Реалізація**: Клас `RepositoryFactory`
**Переваги**:
- Інкапсулює складне налаштування репозиторіїв
- Одне місце для конфігурації мапувань
- Легко підтримувати

### 3. Ін'єкція Залежностей
**Призначення**: Слабка зв'язаність між шарами
**Реалізація**: Сервіси отримують репозиторії через конструктор
**Приклад**:
```csharp
public UserService(IRepository<User> repository)
{
    _repository = repository ?? throw new ArgumentNullException(nameof(repository));
}
```
**Переваги**:
- Тестований (можна ін'єктувати MockRepository)
- Гнучкий (можна замінити реалізації)
- Дотримується принципів SOLID

### 4. Узагальнене Програмування
**Призначення**: Повторне використання коду
**Реалізація**: `MySqlRepository<T>`, `IRepository<T>`
**Переваги**:
- Одна реалізація для всіх типів сутностей
- Типобезпечний
- Зменшує дублювання коду

### 5. Патерн Стратегія (Неявний)
**Призначення**: Різні стратегії сортування/пошуку
**Реалізація**: LINQ методи в сервісах
**Приклад**: `SortUsersByFirstName`, `SortUsersByLastName`

---

## Пояснення Ключових Концепцій

### 1. Тришарова Архітектура

**Розділення Відповідальностей**:
- **DAL**: Знає тільки про зберігання даних
- **BLL**: Містить бізнес-правила, не знає про UI або базу даних
- **PL**: Обробляє тільки взаємодію з користувачем

**Переваги**:
- Підтримуваний: Зміни в одному шарі не впливають на інші
- Тестований: Кожен шар може тестуватися незалежно
- Масштабований: Легко додавати нові функції

### 2. Узагальнений Репозиторій

**Чому Узагальнений?**
- Замість `UserRepository`, `DocumentRepository`, `LoanRepository` (3 класи)
- Маємо `MySqlRepository<T>` (1 клас для всіх)

**Як Це Працює**:
- Використовує функціональні делегати для мапування сутностей до/з бази даних
- Параметр типу `T` представляє тип сутності
- Один код працює для User, Document, Loan

### 3. Nullable Типи

**DateTime? (Nullable DateTime)**:
```csharp
public DateTime? ReturnDate { get; set; }
```
- `null` = документ ще не повернено
- `HasValue` = документ повернено
- `ReturnDate.Value` = фактична дата повернення

**T? (Nullable Reference Types)**:
```csharp
public T? GetById(string id)
```
- Повертає `null`, якщо сутність не знайдена
- Викликаючий код повинен перевірити на null

### 4. LINQ (Language Integrated Query)

**Використовується Всюди**:
```csharp
// Фільтрація
.Where(l => l.UserId == userId && !l.IsReturned)

// Сортування
.OrderBy(u => u.FirstName)
.OrderByDescending(d => d.Title)

// Пошук
.Where(u => u.FirstName.ToLowerInvariant().Contains(keyword))

// Проєкція
.Select(id => _documentRepository.GetById(id))
```

**Переваги**:
- Декларативний (що, а не як)
- Читабельний
- Ефективний (відкладене виконання)

### 5. Обробка Винятків

**Власний Виняток**:
```csharp
public class LoanLimitExceededException : Exception
```
- Специфічний виняток для порушення бізнес-правила
- Краще ніж загальний `InvalidOperationException`
- Дозволяє специфічну обробку помилок

**Потік Винятків**:
```
Сервіс викидає виняток
    ↓
Перехоплюється в Program.cs
    ↓
ShowError() відображає повідомлення
    ↓
Користувач бачить зрозумілу помилку
```

### 6. Управління Рядком Підключення

**Конфігурація**:
- Зберігається в `appsettings.json`
- Завантажується через `Microsoft.Extensions.Configuration`
- Резервний варіант - введення користувача, якщо не налаштовано

**Безпека**:
- Ніколи не хардкодити паролі
- Використовувати файли конфігурації (не в системі контролю версій)

### 7. Ініціалізація Бази Даних

**Автоматичне Налаштування**:
- `RepositoryFactory.InitializeDatabase()` створює:
  - Базу даних (якщо не існує)
  - Таблиці (якщо не існують)
  - Зовнішні ключі
  - Індекси

**Ідемпотентна**:
- Може виконуватися багато разів безпечно
- Використовує клаузи `IF NOT EXISTS`

### 8. Стратегія Тестування

**Модульні Тести**:
- Тестуємо кожен сервіс незалежно
- Використовуємо моки для ізоляції залежностей
- Тестуємо позитивні та негативні випадки
- Тестуємо граничні випадки

**Покриття Тестами**:
- LoanService: 100%
- UserService: >50%
- DocumentService: >50%

**Mock Repository**:
- Реалізація в пам'яті
- Швидке виконання
- База даних не потрібна
- Ізольовані тести

---

## Розширені Теми

### 1. Параметризовані Запити

**Чому?** Запобігає атакам SQL ін'єкцій

**Приклад**:
```csharp
var query = "SELECT * FROM Users WHERE Id = @Id";
command.Parameters.AddWithValue("@Id", id);
```

**Замість**:
```csharp
var query = $"SELECT * FROM Users WHERE Id = '{id}'";  // НЕБЕЗПЕЧНО!
```

### 2. Using Statements

**Автоматичне Звільнення Ресурсів**:
```csharp
using var connection = new MySqlConnection(connectionString);
// З'єднання автоматично закривається при виході з області видимості
```

**Еквівалентно**:
```csharp
var connection = new MySqlConnection(connectionString);
try {
    // використання з'єднання
} finally {
    connection.Dispose();
}
```

### 3. Функціональні Делегати

**Використовуються в MySqlRepository**:
```csharp
Func<T, string> getIdFunc                    // Витягнути ID
Func<T, Dictionary<string, object>> toDict  // Конвертувати в словник
Func<MySqlDataReader, T> fromReader          // Конвертувати з бази даних
```

**Дозволяє**: Одному класу репозиторію працювати з різними типами сутностей

### 4. Обчислювані Властивості

**Приклад**:
```csharp
public bool IsReturned => ReturnDate.HasValue;
```

**Переваги**:
- Зберігання не потрібно
- Завжди актуальне
- Тільки для читання (без сеттера)

### 5. Інтерполяція Рядків

**Використовується в ToString()**:
```csharp
return $"{LastName} {FirstName} (Група: {AcademicGroup})";
```

**Чистіше ніж**:
```csharp
return LastName + " " + FirstName + " (Група: " + AcademicGroup + ")";
```

---

## Довідник Загальних Операцій

### Додавання Користувача
```csharp
var user = new User 
{ 
    FirstName = "Іван", 
    LastName = "Петренко", 
    AcademicGroup = "КН-21" 
};
userService.AddUser(user);
```

### Додавання Документа
```csharp
var document = new Document 
{ 
    Title = "Війна і мир", 
    Author = "Лев Толстой" 
};
documentService.AddDocument(document);
```

### Видача Документа
```csharp
loanService.LoanDocument(userId, documentId);
// Викидає LoanLimitExceededException, якщо користувач має 4+ видачі
```

### Повернення Документа
```csharp
loanService.ReturnDocument(documentId);
```

### Пошук
```csharp
var users = userService.SearchUsers("Іван");
var documents = documentService.SearchDocuments("Толстой");
```

### Сортування
```csharp
var sortedUsers = userService.SortUsersByLastName(ascending: true);
var sortedDocs = documentService.SortDocumentsByTitle(ascending: false);
```

---

## Найкращі Практики, Які Демонструються

1. **Розділення Відповідальностей**: Кожен шар має єдину відповідальність
2. **Ін'єкція Залежностей**: Сервіси залежать від інтерфейсів, а не конкретних класів
3. **Обробка Помилок**: Блоки try-catch з зрозумілими повідомленнями
4. **Валідація**: Валідація введення на рівні сервісу
5. **Типобезпека**: Узагальнення забезпечують перевірку типів під час компіляції
6. **Управління Ресурсами**: Using statements для автоматичного звільнення
7. **Безпека**: Параметризовані запити запобігають SQL ін'єкціям
8. **Тестованість**: Моковані залежності дозволяють модульне тестування
9. **Документація**: XML коментарі пояснюють призначення класів/методів
10. **Ідемпотентні Операції**: Ініціалізація бази даних може виконуватися багато разів

---

## Ідеї для Розширення

### Потенційні Покращення

1. **Аутентифікація**: Система входу для бібліотекарів
2. **Терміни Повернення**: Відстеження, коли документи повинні бути повернуті
3. **Штрафи**: Розрахунок штрафів за прострочення
4. **Резервування**: Дозволити користувачам резервувати документи
5. **Звіти**: Генерація статистики (найбільш позичені книги, тощо)
6. **Web API**: Конвертація в REST API
7. **Web UI**: Заміна консолі на веб-інтерфейс
8. **Email Сповіщення**: Нагадування користувачам про терміни повернення
9. **Багатомовність**: Підтримка англійської/української
10. **Логування**: Додавання фреймворку логування (Serilog, NLog)

---

## Підсумок

Цей код демонструє:
- ✅ Чисту архітектуру (3-шарова роздільність)
- ✅ Принципи SOLID
- ✅ Патерни проєктування (Репозиторій, Фабрика, Ін'єкція Залежностей)
- ✅ Узагальнене програмування
- ✅ Комплексне тестування
- ✅ Обробку помилок
- ✅ Інтеграцію з базою даних
- ✅ Зручний консольний інтерфейс

**Ключовий Висновок**: Архітектура дозволяє кожному шару розроблятися, тестуватися та підтримуватися незалежно, що робить систему надійною, масштабованою та підтримуваною.

---

## Швидкий Довідник

### Розташування Файлів
- **Моделі**: `Library.BLL/Models/`
- **Сервіси**: `Library.BLL/Services/`
- **Репозиторій**: `Library.DAL/MySqlRepository.cs`
- **UI**: `Library.PL/Program.cs`
- **Тести**: `Library.Tests/Services/`

### Ключові Класи
- `UserService`: Управління користувачами
- `DocumentService`: Управління документами
- `LoanService`: Операції з видачами (з бізнес-правилами)
- `MySqlRepository<T>`: Узагальнений доступ до даних
- `RepositoryFactory`: Створення репозиторіїв

### Важливі Методи
- `LoanDocument()`: Видає документ (застосовує ліміт 4 видачі)
- `ReturnDocument()`: Повертає документ
- `SearchUsers()` / `SearchDocuments()`: Функціонал пошуку
- `InitializeDatabase()`: Налаштовує схему бази даних

---

*Ця документація охоплює повний код. Використовуйте її як довідник при вивченні або модифікації коду.*
