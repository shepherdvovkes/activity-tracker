#!/bin/bash

# Activity Tracker - Quick Build Script
# Быстрый скрипт для создания DMG-файла

echo "=========================================="
echo "Activity Tracker - DMG Builder"
echo "=========================================="

# Проверка Python
if ! command -v python3 &> /dev/null; then
    echo "Ошибка: Python 3 не найден"
    exit 1
fi

# Проверка зависимостей
echo "Проверка зависимостей..."

# Установка PyInstaller если нужно
if ! python3 -c "import PyInstaller" 2>/dev/null; then
    echo "Установка PyInstaller..."
    pip3 install --user pyinstaller
fi

# Установка create-dmg если нужно
if ! command -v create-dmg &> /dev/null; then
    echo "Установка create-dmg..."
    if command -v brew &> /dev/null; then
        brew install create-dmg
    else
        echo "Предупреждение: Homebrew не найден, create-dmg не будет установлен"
    fi
fi

# Создание сертификата
echo "Создание сертификата..."
python3 certificate_manager.py create

# Полная сборка
echo "Запуск полной сборки..."
python3 build_complete_package.py

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "СБОРКА ЗАВЕРШЕНА УСПЕШНО!"
    echo "=========================================="
    echo ""
    echo "Созданные файлы:"
    echo "- ActivityTracker.dmg (DMG-файл для установки)"
    echo "- ActivityTracker-Installer/ (Полный пакет)"
    echo ""
    echo "Для установки:"
    echo "1. Откройте ActivityTracker.dmg"
    echo "2. Перетащите ActivityTracker.app в Applications"
    echo "3. Запустите приложение из Applications"
    echo ""
    echo "Примечание: Возможно, потребуется разрешить приложение в Security & Privacy"
else
    echo ""
    echo "=========================================="
    echo "ОШИБКА СБОРКИ!"
    echo "=========================================="
    echo "Проверьте логи выше для диагностики проблемы"
    exit 1
fi
