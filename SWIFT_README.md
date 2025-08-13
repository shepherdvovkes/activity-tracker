# 🚀 Activity Tracker - Swift Version

Нативное macOS приложение для трекинга активности, написанное на Swift.

## ✨ Преимущества Swift версии

- **Нативная производительность** - быстрее и эффективнее Python версии
- **Лучшая интеграция с macOS** - полный доступ к системным API
- **Меньший размер** - нет Python runtime (~50MB vs ~200MB)
- **Лучшая безопасность** - меньше проблем с Gatekeeper
- **Профессиональный вид** - как обычные macOS приложения
- **Автоматический запуск** - через LaunchAgent

## 🛠 Быстрая сборка

```bash
# Один клик - сборка Swift приложения
./build_swift.sh
```

## 📋 Требования

- macOS 13.0 или выше
- Xcode 15.0 или выше
- Xcode Command Line Tools

## 🔧 Установка зависимостей

```bash
# Установка Xcode Command Line Tools
xcode-select --install

# Проверка установки
xcodebuild -version
swift --version
```

## 📦 Что создается

- ✅ **ActivityTracker.app** - нативное macOS приложение
- ✅ **ActivityTracker.dmg** - DMG-файл для установки
- ✅ **Автоматический запуск** - через LaunchAgent
- ✅ **База данных SQLite** - для хранения данных

## 🎯 Функции

### Трекинг активности
- **Клавиатура** - подсчет нажатий клавиш
- **Мышь** - клики и движение
- **Время активности** - отслеживание последней активности

### Интерфейс
- **Status Bar** - иконка в строке меню
- **Popover** - окно с статистикой
- **Экспорт данных** - CSV формат

### База данных
- **SQLite** - локальное хранение
- **Автоматическое создание** - при первом запуске
- **Сессии** - группировка по дням

## 📁 Структура проекта

```
├── ActivityTracker.swift          # Основной код приложения
├── ActivityTracker.xcodeproj/     # Xcode проект
├── ActivityTracker/               # Папка проекта
│   ├── Info.plist                # Конфигурация приложения
│   └── Assets.xcassets/          # Ресурсы (иконки)
├── build_swift.sh                # Скрипт сборки
└── SWIFT_README.md               # Этот файл
```

## 🚀 Запуск сборки

```bash
# Проверка зависимостей
xcodebuild -version
swift --version

# Сборка
./build_swift.sh
```

## 📦 Установка

1. Откройте `ActivityTracker.dmg`
2. Перетащите `ActivityTracker.app` в Applications
3. Запустите приложение из Applications

## 🎨 Интерфейс

### Status Bar
- **📊** - активная работа
- **⏰** - недавняя активность (1-5 минут)
- **💤** - неактивен (более 5 минут)

### Popover
- Счетчик нажатий клавиш
- Счетчик кликов мыши
- Время последней активности
- Кнопка экспорта данных

## 🔧 Настройка

### Автоматический запуск
Приложение автоматически создает LaunchAgent для запуска при входе в систему.

### База данных
Данные сохраняются в:
```
~/Library/Application Support/ActivityTracker/activity.db
```

### Логи
Логи приложения:
```
~/Library/Logs/ActivityTracker.log
```

## 🚨 Разрешения

Приложение может запросить разрешения:
- **Accessibility** - для мониторинга ввода
- **Input Monitoring** - для отслеживания клавиатуры и мыши

## 📊 Экспорт данных

Данные можно экспортировать в CSV формат:
1. Нажмите на иконку в строке меню
2. Нажмите "Export Data"
3. Выберите место сохранения

## 🔍 Отладка

### Проверка работы
```bash
# Проверка LaunchAgent
launchctl list | grep activitytracker

# Проверка логов
tail -f ~/Library/Logs/ActivityTracker.log

# Проверка базы данных
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db ".tables"
```

### Перезапуск
```bash
# Остановка
launchctl unload ~/Library/LaunchAgents/com.activitytracker.plist

# Запуск
launchctl load ~/Library/LaunchAgents/com.activitytracker.plist
```

## 🆚 Сравнение с Python версией

| Характеристика | Swift | Python |
|----------------|-------|--------|
| Размер | ~50MB | ~200MB |
| Производительность | Нативная | Эмуляция |
| Интеграция с macOS | Полная | Ограниченная |
| Безопасность | Высокая | Средняя |
| Сложность сборки | Простая | Сложная |
| Поддержка | Apple | Сообщество |

## 🎯 Результат

После сборки вы получите профессиональное macOS приложение, которое:
- ✅ Работает как нативное приложение
- ✅ Автоматически запускается при входе
- ✅ Не требует дополнительных настроек
- ✅ Имеет минимальный размер
- ✅ Полностью интегрировано с macOS

## 📖 Дополнительная документация

- [Apple Developer Documentation](https://developer.apple.com/documentation/)
- [Swift Programming Language](https://docs.swift.org/swift-book/)
- [macOS App Programming Guide](https://developer.apple.com/macos/)
