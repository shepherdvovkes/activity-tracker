#!/bin/bash

# Activity Tracker - Swift Build Script
# Создание нативного macOS приложения на Swift

echo "=========================================="
echo "Activity Tracker - Swift Builder"
echo "=========================================="

# Проверка Xcode
if ! command -v xcodebuild &> /dev/null; then
    echo "Ошибка: Xcode не найден. Установите Xcode из App Store."
    exit 1
fi

# Проверка Swift
if ! command -v swift &> /dev/null; then
    echo "Ошибка: Swift не найден. Установите Xcode Command Line Tools."
    exit 1
fi

echo "Найден Xcode: $(xcodebuild -version | head -n 1)"
echo "Найден Swift: $(swift --version | head -n 1)"

# Создание структуры проекта
echo "Создание структуры проекта..."

# Создание папки ActivityTracker если её нет
mkdir -p ActivityTracker

# Перемещение Swift файла
if [ -f "ActivityTracker.swift" ]; then
    mv ActivityTracker.swift ActivityTracker/
    echo "Swift файл перемещен в папку проекта"
fi

# Создание Assets.xcassets
mkdir -p ActivityTracker/Assets.xcassets/AppIcon.appiconset

# Создание Contents.json для иконки
cat > ActivityTracker/Assets.xcassets/Contents.json << 'EOF'
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
EOF

# Создание Contents.json для AppIcon
cat > ActivityTracker/Assets.xcassets/AppIcon.appiconset/Contents.json << 'EOF'
{
  "images" : [
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "16x16"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "16x16"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "32x32"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "32x32"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "128x128"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "128x128"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "256x256"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "256x256"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "512x512"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "512x512"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
EOF

echo "Структура проекта создана"

# Сборка проекта
echo "Сборка проекта..."
xcodebuild -project ActivityTracker.xcodeproj -scheme ActivityTracker -configuration Release build

if [ $? -eq 0 ]; then
    echo "Сборка завершена успешно!"
    
    # Поиск собранного приложения
    APP_PATH=$(find ~/Library/Developer/Xcode/DerivedData -name "ActivityTracker.app" -type d 2>/dev/null | head -n 1)
    
    if [ -n "$APP_PATH" ]; then
        echo "Найдено приложение: $APP_PATH"
        
        # Создание папки для дистрибутива
        mkdir -p ActivityTracker-Distribution
        
        # Копирование приложения
        cp -R "$APP_PATH" ActivityTracker-Distribution/
        
        # Создание DMG
        echo "Создание DMG..."
        hdiutil create -volname "ActivityTracker" -srcfolder ActivityTracker-Distribution -ov -format UDZO ActivityTracker.dmg
        
        if [ $? -eq 0 ]; then
            echo ""
            echo "=========================================="
            echo "СБОРКА ЗАВЕРШЕНА УСПЕШНО!"
            echo "=========================================="
            echo ""
            echo "Созданные файлы:"
            echo "- ActivityTracker-Distribution/ActivityTracker.app (Приложение)"
            echo "- ActivityTracker.dmg (DMG-файл для установки)"
            echo ""
            echo "Для установки:"
            echo "1. Откройте ActivityTracker.dmg"
            echo "2. Перетащите ActivityTracker.app в Applications"
            echo "3. Запустите приложение из Applications"
            echo ""
            echo "Примечание: Приложение будет работать в фоновом режиме"
            echo "и отображаться в строке меню (📊 иконка)"
        else
            echo "Ошибка при создании DMG"
            exit 1
        fi
    else
        echo "Ошибка: Приложение не найдено после сборки"
        exit 1
    fi
else
    echo "Ошибка сборки проекта"
    exit 1
fi
