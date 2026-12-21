# UPGRADE EGGS

Откройте public/UpgradeEggs.rbxlx через File → Open from File в Roblox Studio. Модели уже находятся в Workspace. Запустите Play для проверки появления персонажа. Перед публикацией установите максимальное число игроков на сервере равным 8 в настройках места. Для многопользовательского теста используйте Server & Clients.

## Архитектура
- Workspace/Island, Nature, Horizon — земля, окружение и дальние декорации.
- Workspace/Roads, Plaza, SpawnArea — дороги, центральная площадь и нейтральная точка появления.
- Workspace/Farms/Farm01…Farm08 — участки 48 × 40 studs с внутренней зоной BuildArea 44 × 36. Длинная ось острова — Z. Координаты центров участков: X = ±46, Z = 45, 94, -59, -108.
- Workspace/Marketplace/Market и Shop — базовые павильоны без торговли.
- ReplicatedStorage/Shared/IslandConfig — конфигурация Luau. Remotes зарезервирован для будущих сетевых событий.
- ServerScriptService/Bootstrap — проверка ферм, индексы и настройка спавна. Services и ServerStorage/Assets зарезервированы для развития.
- StarterPlayer/StarterPlayerScripts/Camera — ограничения масштабирования камеры. StarterGui/IslandHUD — контейнер будущего интерфейса.

## Исходники
Для открытия в Studio ничего дополнительно устанавливать не нужно. Скрипты из roblox/*.luau встроены в проект. Для воспроизводимой генерации из исходников с Node.js 20.19+ выполните npm ci и node roblox/export.mjs. Генерация заменяет public/UpgradeEggs.rbxlx, поэтому сделанные вручную изменения Studio сохраните отдельно.

roblox/island.mjs — общая схема объектов. src/ — отдельный веб-просмотр (npm run dev), не обязательный для игры. Освещение, стилизация яйца, дальние облака и движение камеры в просмотре отличаются от Studio. Экономика, закрепление участков, улучшения и сохранения пока не реализованы.
