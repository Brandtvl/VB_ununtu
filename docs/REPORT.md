# Отчёт: сеть из трёх виртуальных машин в VirtualBox

## Цель

Создать три ВМ с Linux (Ubuntu Server 24.04): router, client-dhcp, client-static. Настроить роутер с двумя Internal Network (net-dhcp, net-static), DHCP-сервер и проверить связь клиентов через роутер.

## 1. Настройки ВМ

Скриншоты: Настройки - Сеть для каждой ВМ.

- router: адаптер 1 – Internal Network `net-dhcp`, адаптер 2 – Internal Network `net-static`.
  [Скриншот]
- client-dhcp: адаптер 1 – `net-dhcp`.
  [Скриншот]
- client-static: адаптер 1 – `net-static`.
  [Скриншот]

## 2. Роутер

Скрипт: `scripts/router.sh`.

| Команда | Что показывает | Результат |
|---|---|---|
| `ip a` | адреса 10.0.10.1/24 и 10.0.20.1/24 | [Скриншот] |
| `ip r` | маршруты к обеим сетям | [Скриншот] |
| `sysctl net.ipv4.ip_forward` | должно быть 1 | [Скриншот] |
| `cat /etc/dhcp/dhcpd.conf` | диапазон 10.0.10.100–150, шлюз 10.0.10.1 | [Скриншот] |
| `systemctl status isc-dhcp-server --no-pager` | служба active (running) | [Скриншот] |
| `ss -lunp \| grep :67` | сервер слушает UDP 67 | [Скриншот] |
| `dhcp-lease-list --lease` | выданные адреса | [Скриншот] |
| `cat /var/lib/dhcp/dhcpd.leases` | файл аренд | [Скриншот] |
| `tcpdump -i enp0s3 -n port 67 or port 68` | DHCP-обмен (запустить, потом на client-dhcp `dhclient -v enp0s3`) | [Скриншот] |
| `tcpdump -i enp0s8 -n icmp -c 6` | ping между клиентами идёт через роутер | [Скриншот] |

## 3. client-dhcp

Скрипт: `scripts/client-dhcp.sh`.

| Команда | Что показывает | Результат |
|---|---|---|
| `ip a show enp0s3` | адрес из диапазона 10.0.10.100–150 | [Скриншот] |
| `ip r` | маршрут по умолчанию через 10.0.10.1 | [Скриншот] |
| `cat /var/lib/dhcp/dhclient.leases` | данные аренды | [Скриншот] |
| `dhclient -v enp0s3` | обмен DISCOVER, OFFER, REQUEST, ACK | [Скриншот] |
| `ping -c 3 10.0.10.1` | связь с роутером | [Скриншот] |
| `ping -c 3 10.0.20.10` | связь с client-static через роутер | [Скриншот] |

## 4. client-static

Скрипт: `scripts/client-static.sh`.

| Команда | Что показывает | Результат |
|---|---|---|
| `ip a show enp0s3` | адрес 10.0.20.10/24 | [Скриншот] |
| `ip r` | маршрут по умолчанию через 10.0.20.1 | [Скриншот] |
| `ping -c 3 10.0.20.1` | связь с роутером | [Скриншот] |
| `ping -c 3 10.0.10.100` | связь с client-dhcp (если он получил именно этот адрес, иначе реальный адрес из `ip a`) | [Скриншот] |

## 5. Вывод

[Заполнить после проверки на ВМ.]
