# 🚀 Activity Tracker - DMG Builder

Быстрое создание профессионального DMG-файла для установки Activity Tracker как официального macOS-приложения.

## ⚡ Быстрый старт

```bash
# Один клик - полная сборка
./build.sh
```

## 📋 Что создается

- ✅ **ActivityTracker.app** - macOS-приложение
- ✅ **ActivityTracker.dmg** - DMG-файл для установки  
- ✅ **Самоподписанный сертификат** - для обхода Gatekeeper
- ✅ **Профессиональный установщик** - с инструкциями

## 🛠 Ручная сборка

### 1. Создание сертификата
```bash
python3 certificate_manager.py create
```

### 2. Полная сборка
```bash
python3 build_complete_package.py
```

## 📦 Установка

1. Откройте `ActivityTracker.dmg`
2. Перетащите `ActivityTracker.app` в Applications
3. Запустите приложение

## 🔧 Управление сертификатами

```bash
# Просмотр сертификатов
python3 certificate_manager.py list

# Создание сертификата
python3 certificate_manager.py create

# Подпись приложения
python3 certificate_manager.py sign dist/ActivityTracker.app
```

## 🚨 Решение проблем

### "App is damaged"
```bash
sudo xattr -rd com.apple.quarantine /Applications/ActivityTracker.app
```

### Ошибка подписи
```bash
python3 certificate_manager.py create-openssl
python3 certificate_manager.py sign dist/ActivityTracker.app
```

## 📁 Структура файлов

```
├── build.sh                    # Быстрый запуск
├── build_complete_package.py   # Полная сборка
├── certificate_manager.py      # Управление сертификатами
├── create_dmg.py              # Создание DMG
└── BUILD_INSTRUCTIONS.md      # Подробные инструкции
```

## 🎯 Результат

После сборки вы получите профессиональный DMG-файл, который:
- ✅ Устанавливается как обычное macOS-приложение
- ✅ Автоматически запускается при входе в систему
- ✅ Работает в фоновом режиме
- ✅ Не требует дополнительных настроек

## 📖 Подробная документация

См. `BUILD_INSTRUCTIONS.md` для детальных инструкций и решения проблем.
