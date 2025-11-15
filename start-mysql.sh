#!/bin/bash

# Скрипт для запуску MySQL

echo "Перевірка статусу MySQL..."

# Перевірка, чи MySQL вже запущений
if ps aux | grep -q "[m]ysqld"; then
    echo "✓ MySQL вже запущений"
    exit 0
fi

echo "Запуск MySQL..."

# Спробувати запустити через brew services
if brew services start mysql 2>/dev/null; then
    echo "✓ MySQL запущено через brew services"
    sleep 2
    exit 0
fi

# Якщо не вдалося, спробувати запустити вручну
echo "Спроба запустити MySQL вручну..."
/opt/homebrew/opt/mysql/bin/mysqld_safe --datadir=/opt/homebrew/var/mysql &

sleep 3

# Перевірка, чи запустився
if ps aux | grep -q "[m]ysqld"; then
    echo "✓ MySQL успішно запущено"
else
    echo "✗ Не вдалося запустити MySQL"
    echo ""
    echo "Спробуйте вручну:"
    echo "  brew services start mysql"
    echo "або"
    echo "  /opt/homebrew/opt/mysql/bin/mysqld_safe --datadir=/opt/homebrew/var/mysql"
    exit 1
fi

