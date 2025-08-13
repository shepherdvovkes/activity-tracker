#!/bin/bash

# Activity Tracker Installer Script
# Developed by SystematicLabs
# Copyright © 2025 SystematicLabs. All rights reserved.

set -e

echo "🚀 Activity Tracker Installer"
echo "=============================="
echo "Developed by SystematicLabs"
echo "Copyright © 2025 All rights reserved"
echo ""

# Проверяем, что мы в правильной директории
if [ ! -f "ActivityTracker.app/Contents/MacOS/ActivityTracker" ]; then
    echo "❌ Ошибка: ActivityTracker.app не найден в текущей директории"
    echo "Запустите этот скрипт из директории с ActivityTracker.app"
    exit 1
fi

# Останавливаем существующие процессы
echo "🛑 Останавливаем существующие процессы..."
pkill -f ActivityTracker || true

# Копируем приложение в Applications
echo "📦 Копируем приложение в /Applications..."
if [ -d "/Applications/ActivityTracker.app" ]; then
    echo "⚠️  Удаляем старую версию..."
    rm -rf "/Applications/ActivityTracker.app"
fi

cp -R "ActivityTracker.app" "/Applications/ActivityTracker.app"

# Устанавливаем правильные права
echo "🔐 Устанавливаем права доступа..."
chmod +x "/Applications/ActivityTracker.app/Contents/MacOS/ActivityTracker"
chown -R $(whoami):staff "/Applications/ActivityTracker.app"

# Удаляем карантин (если есть)
echo "🧹 Удаляем карантин..."
xattr -rd com.apple.quarantine "/Applications/ActivityTracker.app" 2>/dev/null || true

# Запускаем приложение
echo "▶️  Запускаем Activity Tracker..."
open "/Applications/ActivityTracker.app"

echo ""
echo "✅ Установка завершена!"
echo ""
echo "📋 Что произошло:"
echo "   • Activity Tracker скопирован в /Applications"
echo "   • Приложение запущено"
echo "   • Иконка должна появиться в строке меню (AT)"
echo "   • Splash screen с логотипом SystematicLabs"
echo ""
echo "🔐 Следующие шаги:"
echo "   1. Нажмите на иконку AT в строке меню"
echo "   2. Если появятся запросы разрешений - предоставьте их"
echo "   3. Приложение будет автоматически запускаться при входе в систему"
echo ""
echo "📊 Функции:"
echo "   • Отслеживание нажатий клавиш"
echo "   • Отслеживание кликов мыши"
echo "   • Показ статистики активности"
echo "   • Автозапуск при входе в систему"
echo "   • Красивый splash screen с анимацией"
echo ""
echo "🆘 Если что-то не работает:"
echo "   • Проверьте разрешения в System Preferences > Security & Privacy"
echo "   • Перезапустите приложение"
echo "   • Проверьте логи в Console.app"
echo ""
echo "🎉 Activity Tracker готов к использованию!"
echo ""
echo "Developed by SystematicLabs"
echo "Copyright © 2025 All rights reserved"
