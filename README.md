# Arch-Davinci

Экспериментальный порт **Arch Linux ARM64 + KDE Plasma** для Xiaomi Mi 9T
(`davinci`). Проект собирается поверх исходного дерева `mi9t-mainline-linux`; Arch отличается
от оригинальной Ubuntu-сборки только userspace/rootfs и Arch-специфичной
установкой пакетов. Аппаратные файлы и загрузочная схема берутся из mainline.

> Состояние: экспериментальная сборка. Успешная сборка образов ещё не означает,
> что система загрузится на каждой ревизии Mi 9T. До проверки на устройстве
> проект нельзя считать готовым.

## Архитектура

- **Основа устройства:** [mi9t-mainline-linux](https://github.com/SheroAbi/mi9t-mainline-linux),
  checkout строго на commit `3c7f1c33cef24511f25cdcde338e4f7800cf60ea`.
- **U-Boot:** оригинальный `image/build-uboot.sh` mainline без изменения
  конфигурации, коммитов U-Boot и `mkbootimg`.
- **Общие image-функции:** `image/common/lib.sh` из того же mainline commit
  (копирование дерева, ext4, Android sparse и SHA256).
- **Ядро:** готовый архив `kernel-fix.tar.gz`; повторная сборка ядра в этом
  workflow не выполняется.
- **Userspace:** Arch Linux ARM aarch64.
- **Графическая среда:** KDE Plasma / Wayland, SDDM.
- **Загрузочные образы:** U-Boot, EFI System Partition и ext4 rootfs.

## Сборка через GitHub Actions

1. В Releases репозитория должен существовать release с тегом
   `build-inputs-1` (или другим тегом, переданным при ручном запуске).
2. В release должны быть прикреплены исходные входные файлы:
   - `kernel-fix.tar.1.gz` — архив ядра с `boot/vmlinuz-7.1.0-sm7150fix`,
     каталогом модулей и DTB-файлами;
   - `Arch-Davinci-source-bundle.tar.gz` — исходный bundle сборщика.
3. В Settings → Secrets and variables → Actions добавь секрет
   `ARCH_IMAGE_PASSWORD`. Это пароль пользователя `mi9t` в собранной системе.
4. Открой Actions → Build Arch Linux ARM for Xiaomi Mi 9T → Run workflow.
   Укажи release tag и вариант DTB.

Workflow проверяет SHA256 входных архивов, получает оригинальное дерево
mainline по закреплённому commit и добавляет из Arch bundle только каталог
`arch/` с пакетным списком, PKGBUILD и rootfs overlay. Скрипты из этого
репозитория заменяют экспериментальные копии внутри bundle. Перед сборкой
выполняется `bash -n`. Rootfs создаётся из Arch Linux ARM, а mainline device
base, hardware payload, firmware и DTB сохраняются. При сборке он сохраняет
`file`/libmagic в целевой системе: удаление этого пакета ранее приводило к
проблемам зависимостей.

## Результат

После успешной ручной сборки в указанном GitHub Release публикуются:

- `uboot.img`
- `esp.img`
- `rootfs.img`
- `SHA256SUMS`

Проверяй контрольные суммы перед любыми дальнейшими действиями. Этот workflow
только собирает образы; он не прошивает телефон.

## Device tree

- `davinci-fix.dtb` — основной вариант.
- `davinci-fix-visionox.dtb` — вариант для панели Visionox.

Не выбирай DTB наугад: вариант должен соответствовать аппаратной ревизии
дисплея.

## Ограничения и проверка

Пока не подтверждены на реальном устройстве: первая загрузка, корректное
монтирование rootfs, работа сенсорного ввода, Wi-Fi, Bluetooth, звук,
ускорение GPU, сон и пробуждение. Не публикуй образ как рабочий до проверки
этих пунктов и сохранения логов загрузки.
