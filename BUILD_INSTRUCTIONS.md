# Activity Tracker - DMG Builder Instructions

## Обзор

Этот набор скриптов позволяет создать профессиональный DMG-файл для установки Activity Tracker как официального macOS-приложения.

## Файлы сборки

- `build_complete_package.py` - Главный скрипт для полной сборки
- `build_macos_app.py` - Сборка macOS-приложения
- `certificate_manager.py` - Управление сертификатами подписи
- `create_dmg.py` - Создание DMG-файла

## Быстрый старт

### 1. Установка зависимостей

```bash
# Установить PyInstaller
pip install pyinstaller

# Установить create-dmg (опционально, для лучшего DMG)
brew install create-dmg

# Установить Pillow для создания иконок (опционально)
pip install Pillow
```

### 2. Создание сертификата

```bash
# Просмотр существующих сертификатов
python certificate_manager.py list

# Создание самоподписанного сертификата
python certificate_manager.py create

# Или создание через OpenSSL
python certificate_manager.py create-openssl
```

### 3. Полная сборка

```bash
# Запуск полной сборки
python build_complete_package.py
```

## Пошаговая сборка

### Шаг 1: Создание сертификата

Сертификат нужен для подписи приложения, чтобы macOS не блокировал его:

```bash
# Создать сертификат
python certificate_manager.py create

# Проверить создание
python certificate_manager.py list
```

### Шаг 2: Сборка приложения

```bash
# Создать macOS-приложение
python build_macos_app.py
```

### Шаг 3: Подпись приложения

```bash
# Подписать приложение
python certificate_manager.py sign dist/ActivityTracker.app

# Проверить подпись
python certificate_manager.py verify dist/ActivityTracker.app
```

### Шаг 4: Создание DMG

```bash
# Создать DMG-файл
python create_dmg.py
```

## Управление сертификатами

### Просмотр сертификатов
```bash
python certificate_manager.py list
```

### Создание сертификата
```bash
# Через Keychain Access
python certificate_manager.py create

# Через OpenSSL
python certificate_manager.py create-openssl
```

### Подпись приложения
```bash
python certificate_manager.py sign <путь_к_приложению>
```

### Проверка подписи
```bash
python certificate_manager.py verify <путь_к_приложению>
```

## Структура созданных файлов

После успешной сборки будут созданы:

```
ActivityTracker-Installer/
├── ActivityTracker.dmg          # DMG-файл для установки
├── README.txt                   # Инструкции по установке
└── version.json                 # Информация о версии

dist/
└── ActivityTracker.app          # macOS-приложение

assets/
├── icon.icns                    # Иконка приложения
└── icon.iconset/                # Набор иконок разных размеров

certificates/                    # Сертификаты подписи
├── activity_tracker.key
├── activity_tracker.crt
├── activity_tracker.csr
└── activity_tracker.p12
```

## Установка

### Автоматическая установка
1. Откройте `ActivityTracker.dmg`
2. Перетащите `ActivityTracker.app` в папку Applications
3. Запустите приложение из Applications

### Ручная установка
1. Извлеките содержимое DMG
2. Скопируйте `ActivityTracker.app` в `/Applications/`
3. Запустите `Install.command` для автоматической настройки

## Решение проблем

### Ошибка "App is damaged"
Это происходит из-за Gatekeeper. Решение:
1. Откройте System Preferences > Security & Privacy
2. Нажмите "Open Anyway" для ActivityTracker
3. Или выполните: `sudo xattr -rd com.apple.quarantine /Applications/ActivityTracker.app`

### Ошибка подписи
```bash
# Проверить сертификаты
python certificate_manager.py list

# Создать новый сертификат
python certificate_manager.py create-openssl

# Переподписать приложение
python certificate_manager.py sign dist/ActivityTracker.app
```

### Ошибка сборки PyInstaller
```bash
# Очистить кэш PyInstaller
rm -rf build/ dist/ __pycache__/

# Переустановить PyInstaller
pip uninstall pyinstaller
pip install pyinstaller
```

### Ошибка создания DMG
```bash
# Проверить наличие create-dmg
which create-dmg

# Установить create-dmg
brew install create-dmg

# Или использовать встроенный hdiutil
```

## Настройка иконки

Для создания собственной иконки:

1. Создайте PNG-файлы размеров: 16x16, 32x32, 64x64, 128x128, 256x256, 512x512
2. Поместите их в `assets/icon.iconset/` с именами:
   - `icon_16x16.png`
   - `icon_32x32.png`
   - `icon_64x64.png`
   - `icon_128x128.png`
   - `icon_256x256.png`
   - `icon_512x512.png`
3. Создайте ICNS-файл: `iconutil -c icns assets/icon.iconset -o assets/icon.icns`

## Безопасность

### Самоподписанные сертификаты
- Созданные сертификаты являются самоподписанными
- macOS может показывать предупреждения безопасности
- Пользователи должны разрешить запуск в Security & Privacy

### Альтернативы
- Для продажи в App Store нужен Apple Developer Certificate
- Для корпоративного использования можно использовать Enterprise Certificate

## Дополнительные возможности

### Автозапуск
Приложение автоматически запускается при входе в систему через LaunchAgent.

### Логирование
Логи сохраняются в `~/Library/Logs/ActivityTracker/`

### Конфигурация
Настройки хранятся в `config/` директории

## Поддержка

При возникновении проблем:
1. Проверьте логи в `~/Library/Logs/ActivityTracker/`
2. Убедитесь, что все зависимости установлены
3. Проверьте права доступа к файлам
4. Убедитесь, что сертификат создан и приложение подписано
