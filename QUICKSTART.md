# Швидкий старт

## 1. Запуск MySQL

MySQL вже встановлено. Запустіть його:

```bash
# Варіант 1: Через brew services (рекомендовано)
brew services start mysql

# Варіант 2: Вручну
/opt/homebrew/opt/mysql/bin/mysqld_safe --datadir=/opt/homebrew/var/mysql &

# Варіант 3: Використати скрипт
./start-mysql.sh
```

Перевірте, що MySQL запущений:
```bash
mysql -u root -e "SELECT 1"
```

Якщо бачите помилку, зачекайте кілька секунд і спробуйте ще раз.

## 2. Налаштування підключення

Файл `Library.PL/appsettings.json` вже налаштований для підключення без пароля (за замовчуванням MySQL встановлюється без пароля root).

Якщо потрібно змінити налаштування, відредагуйте файл:
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=localhost;Database=LibraryDB;User=root;Password=;Port=3306"
  }
}
```

## 3. Збірка та запуск

```bash
# Збірка
dotnet build Library.sln

# Запуск
dotnet run --project Library.PL/Library.PL.csproj
```

При першому запуску програма автоматично:
- Створить базу даних `LibraryDB`
- Створить всі необхідні таблиці
- Підключиться до бази даних

## 4. Якщо виникли проблеми

### MySQL не запускається
```bash
# Перевірте, чи MySQL встановлений
which mysql

# Перевірте логи
tail -f /opt/homebrew/var/mysql/*.err

# Спробуйте перезапустити
brew services stop mysql
brew services start mysql
```

### Помилка підключення
- Перевірте, що MySQL запущений: `ps aux | grep mysqld`
- Перевірте connection string в `appsettings.json`
- Спробуйте підключитися вручну: `mysql -u root`

### Помилка прав доступу
Якщо MySQL встановлено з паролем, оновіть `appsettings.json` з правильним паролем.

## 5. Стоп MySQL (коли не потрібен)

```bash
brew services stop mysql
```

