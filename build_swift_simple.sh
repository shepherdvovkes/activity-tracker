#!/bin/bash

# Activity Tracker - Simple Swift Build Script
# Создание нативного macOS приложения на Swift без Xcode

echo "=========================================="
echo "Activity Tracker - Simple Swift Builder"
echo "=========================================="

# Проверка Swift
if ! command -v swift &> /dev/null; then
    echo "Ошибка: Swift не найден. Установите Xcode Command Line Tools."
    exit 1
fi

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

# Создание Package.swift для Swift Package Manager
cat > Package.swift << 'EOF'
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ActivityTracker",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "ActivityTracker",
            targets: ["ActivityTracker"]
        )
    ],
    targets: [
        .executableTarget(
            name: "ActivityTracker",
            path: "ActivityTracker",
            sources: ["ActivityTracker.swift"]
        )
    ]
)
EOF

echo "Package.swift создан"

# Создание Info.plist
mkdir -p ActivityTracker/Resources
cat > ActivityTracker/Info.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>ActivityTracker</string>
    <key>CFBundleIdentifier</key>
    <string>com.activitytracker.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>ActivityTracker</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2024. All rights reserved.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSSupportsAutomaticTermination</key>
    <true/>
    <key>NSSupportsSuddenTermination</key>
    <true/>
</dict>
</plist>
EOF

echo "Info.plist создан"

# Сборка проекта
echo "Сборка проекта..."
swift build -c release

if [ $? -eq 0 ]; then
    echo "Сборка завершена успешно!"
    
    # Создание .app bundle
    echo "Создание .app bundle..."
    
    # Создание структуры .app
    mkdir -p ActivityTracker.app/Contents/MacOS
    mkdir -p ActivityTracker.app/Contents/Resources
    
    # Копирование исполняемого файла
    cp .build/release/ActivityTracker ActivityTracker.app/Contents/MacOS/
    
    # Копирование Info.plist
    cp ActivityTracker/Info.plist ActivityTracker.app/Contents/
    
    # Создание PkgInfo
    echo "APPL????" > ActivityTracker.app/Contents/PkgInfo
    
    # Установка прав
    chmod +x ActivityTracker.app/Contents/MacOS/ActivityTracker
    
    echo ".app bundle создан"
    
    # Создание папки для дистрибутива
    mkdir -p ActivityTracker-Distribution
    
    # Копирование приложения
    cp -R ActivityTracker.app ActivityTracker-Distribution/
    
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
        echo ""
        echo "Размер приложения: $(du -sh ActivityTracker.app | cut -f1)"
    else
        echo "Ошибка при создании DMG"
        exit 1
    fi
else
    echo "Ошибка сборки проекта"
    echo "Проверьте синтаксис Swift кода"
    exit 1
fi
