#!/bin/bash

echo "🔄 Настройка PostgreSQL для медицинской системы..."

# Проверка установки PostgreSQL
if ! command -v psql &> /dev/null; then
    echo "❌ PostgreSQL не установлен"
    echo "Установите через: brew install postgresql@15"
    exit 1
fi

# Создание пользователя и БД
psql postgres << EOF
-- Создание пользователя
DO \$\$
BEGIN
   IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'medical_user') THEN
      CREATE USER medical_user WITH PASSWORD 'medical_password';
   END IF;
END
\$\$;

-- Создание базы данных
CREATE DATABASE medical_system OWNER medical_user;

-- Подключение к базе данных
\c medical_system;

-- Предоставление прав
GRANT ALL PRIVILEGES ON DATABASE medical_system TO medical_user;
ALTER SCHEMA public OWNER TO medical_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO medical_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO medical_user;

-- Установка расширений (если нужно)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

EOF

echo "✅ База данных и пользователь созданы"
echo ""
echo "📋 Информация для подключения:"
echo "   Хост: localhost"
echo "   Порт: 5432"
echo "   База: medical_system"
echo "   Пользователь: medical_user"
echo "   Пароль: medical_password"
