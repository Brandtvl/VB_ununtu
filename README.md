# Сеть из трёх ВМ в VirtualBox: router, client-dhcp, client-static

Лабораторная работа: роутер соединяет две внутренние сети, выдаёт адреса по DHCP, клиенты пингуют друг друга через него.

## Схема

```
client-dhcp --[net-dhcp  10.0.10.0/24]-- router --[net-static 10.0.20.0/24]-- client-static
 (DHCP .100-.150)                  enp0s3 10.0.10.1 | enp0s8 10.0.20.1               10.0.20.10
```

| ВМ | Адаптеры (Internal Network) | Адрес |
|---|---|---|
| router | 1: net-dhcp (enp0s3), 2: net-static (enp0s8) | 10.0.10.1/24 и 10.0.20.1/24 |
| client-dhcp | 1: net-dhcp (enp0s3) | по DHCP, 10.0.10.100–150, шлюз 10.0.10.1 |
| client-static | 1: net-static (enp0s3) | 10.0.20.10/24, шлюз 10.0.20.1 |

## Структура

- `scripts/` – простые скрипты настройки для каждой ВМ.
- `configs/` – те же конфиги отдельными файлами (netplan и вариант для /etc/network/interfaces).
- `docs/GUIDE.md` – подробная инструкция с пояснениями каждого шага.
- `docs/REPORT.md` – отчёт с командами и местами для скриншотов.

## Быстрый запуск (Ubuntu Server 24.04)

1. Создайте ВМ router, поставьте систему. Пока сеть в NAT, выполните `sudo bash scripts/install-packages.sh` (ставит isc-dhcp-server, isc-dhcp-client, tcpdump).
2. Клонируйте ВМ router два раза в client-dhcp и client-static. При клонировании выберите «Сгенерировать новые MAC-адреса для всех сетевых адаптеров».
3. Задайте сети адаптеров (таблица выше), в Internal Network.
4. Проверьте имена интерфейсов командой `ip a`. Если они не enp0s3/enp0s8, поправьте в скриптах.
5. Запустите на каждой ВМ свой скрипт с sudo: `scripts/router.sh`, `scripts/client-dhcp.sh`, `scripts/client-static.sh`. Скрипты переименовывают старый netplan-файл установщика в `.bak`, чтобы он не мешал.
6. Команды проверки смотрите в `docs/REPORT.md`.

## Примечание

`ping 10.0.10.100` с client-static работает, только если client-dhcp получил именно этот адрес. Иначе используйте адрес из `ip a` на client-dhcp.
