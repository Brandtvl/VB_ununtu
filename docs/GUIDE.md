# Подробная инструкция: сеть из трёх ВМ в VirtualBox

Схема:

```
client-dhcp (DHCP) --[net-dhcp]-- router (10.0.10.1 | 10.0.20.1) --[net-static]-- client-static (10.0.20.10)
```

Роутер стоит между двумя сетями и пересылает пакеты из одной в другую. Поэтому клиенты видят друг друга.

В папке `configs/` лежат готовые файлы. Ниже сказано, какой файл куда класть.

## Важно до начала

1. Имена интерфейсов (`enp0s3`, `enp0s8`) у вас могут отличаться. Проверьте командой `ip a` и при необходимости замените имена в конфигах.
2. Порядок адаптеров в VirtualBox: адаптер 1 это `enp0s3`, адаптер 2 это `enp0s8`. На роутере `enp0s3` должен быть в net-dhcp, `enp0s8` в net-static (так написаны конфиги и команды из задания).
3. Пакеты ставятся заранее, пока сеть в NAT. На роутере поставьте `isc-dhcp-server`, `tcpdump` до перевода адаптеров во Internal Network (пока адаптер 1 стоит в NAT), либо временно добавьте третий адаптер NAT. Так же поставьте `tcpdump` на нужные ВМ заранее.
4. DHCP в сети net-static не нужен: у client-static адрес задан вручную. Поэтому DHCP-сервер слушает только `enp0s3`.

## Шаг 1. Создать три ВМ

В VirtualBox создайте три Linux-машины (например, Ubuntu Server): `router`, `client-dhcp`, `client-static`. Можно создать одну, установить систему и клонировать.

Зачем: нужны три отдельных «компьютера»: роутер и два клиента.

## Шаг 2. Настроить адаптеры

Настройки ВМ - Сеть:

| ВМ | Адаптер 1 | Адаптер 2 |
|---|---|---|
| router | Внутренняя сеть, имя `net-dhcp` | Внутренняя сеть, имя `net-static` |
| client-dhcp | Внутренняя сеть, имя `net-dhcp` | не нужен |
| client-static | Внутренняя сеть, имя `net-static` | не нужен |

Зачем: Internal Network это виртуальный «кабель» между ВМ с одинаковым именем сети. Роутер подключён к обоим «кабелям», клиенты каждый к своему.

## Шаг 3. Адреса на роутере

Откройте файл (Ubuntu): `sudo nano /etc/netplan/50-router.yaml` и вставьте содержимое `configs/router/netplan-50-router.yaml`. Затем:

```
sudo chmod 600 /etc/netplan/50-router.yaml
sudo netplan apply
ip a
```

Для Debian вместо netplan: содержимое `configs/router/interfaces` в `/etc/network/interfaces`, затем `sudo systemctl restart networking`.

Зачем: каждый интерфейс роутера получает адрес своей сети: 10.0.10.1 в net-dhcp и 10.0.20.1 в net-static. Эти адреса клиенты используют как шлюз.

## Шаг 4. Включить ip_forward (навсегда)

```
sudo cp configs/router/sysctl-99-forward.conf /etc/sysctl.d/99-forward.conf
sudo sysctl --system
sysctl net.ipv4.ip_forward
```

Должно быть `net.ipv4.ip_forward = 1`. Либо добавьте строку `net.ipv4.ip_forward=1` в `/etc/sysctl.conf`.

Зачем: по умолчанию Linux не передаёт пакеты между интерфейсами. Эта настройка превращает ВМ в роутер. Файл в sysctl делает настройку постоянной (после перезагрузки сохранится).

## Шаг 5. DHCP-сервер на роутере

```
sudo apt update
sudo apt install isc-dhcp-server tcpdump
sudo cp configs/router/dhcpd.conf /etc/dhcp/dhcpd.conf
sudo cp configs/router/isc-dhcp-server /etc/default/isc-dhcp-server
sudo systemctl restart isc-dhcp-server
sudo systemctl enable isc-dhcp-server
systemctl status isc-dhcp-server --no-pager
```

Что в файлах:
- `dhcpd.conf`: сеть 10.0.10.0/24, выдаёт адреса 10.0.10.100–150, шлюз 10.0.10.1.
- `/etc/default/isc-dhcp-server`: строка `INTERFACESv4="enp0s3"` говорит, на каком интерфейсе слушать запросы (только net-dhcp).

Если сервис не стартует: проверьте, что у `enp0s3` уже есть адрес 10.0.10.1 (шаг 3) и нет опечаток (`sudo dhcpd -t`).

## Шаг 6. client-static

Содержимое `configs/client-static/netplan-50-static.yaml` в `/etc/netplan/50-static.yaml`, затем `sudo chmod 600 /etc/netplan/50-static.yaml && sudo netplan apply`. (Debian: `configs/client-static/interfaces`.)

Зачем: адрес 10.0.20.10/24 задан вручную, шлюз 10.0.20.1 это роутер: всё, что не в своей сети, отправляется туда.

Если в `/etc/netplan/` уже есть файл установщика (например, `00-installer-config.yaml` или `50-cloud-init.yaml`), переименуйте его в `.bak`, чтобы он не мешал.

## Шаг 7. client-dhcp

Содержимое `configs/client-dhcp/netplan-50-dhcp.yaml` в `/etc/netplan/50-dhcp.yaml`, затем `sudo chmod 600 ... && sudo netplan apply`. (Debian: `configs/client-dhcp/interfaces`.)

Зачем: `dhcp4: true` значит «получить адрес у DHCP-сервера». Роутер выдаст адрес из диапазона 10.0.10.100–150 и шлюз 10.0.10.1.

Если команда `cat /var/lib/dhcp/dhclient.leases` пуста (netplan с systemd-networkd не пишет туда), выполните `sudo dhclient -v enp0s3`, это создаст файл.

## Шаг 8. Проверка и команды для отчёта

Все команды по порядку смотрите в `Otchet_VBox_network.docx`. Кратко:

- Роутер: `ip a`, `ip r`, `sysctl net.ipv4.ip_forward`, `cat /etc/dhcp/dhcpd.conf`, `systemctl status isc-dhcp-server --no-pager`, `ss -lunp | grep :67`, `dhcp-lease-list --lease`, `cat /var/lib/dhcp/dhcpd.leases`.
- tcpdump на роутере запускайте в отдельном окне и параллельно выполняйте на клиентах: `sudo tcpdump -i enp0s3 -n port 67 or port 68` (потом на client-dhcp `sudo dhclient -v enp0s3`), `sudo tcpdump -i enp0s8 -n icmp -c 6` (потом ping между клиентами).
- Если `dhcp-lease-list` не найден, достаточно `cat /var/lib/dhcp/dhcpd.leases`.

## Предупреждение про ping 10.0.10.100

`ping -c 3 10.0.10.100` с client-static сработает только если client-dhcp получил именно адрес 10.0.10.100 (он первый в диапазоне, обычно так и бывает). Если адрес другой, посмотрите настоящий в `ip a show enp0s3` на client-dhcp и пингуйте его. Команда `ping -c 3 10.0.20.10` на client-dhcp идёт на статический адрес и работает всегда.

Также пинг иногда не проходит с первого раза, если на ВМ включён firewall (`sudo ufw status`). Для лабораторной его можно отключить: `sudo ufw disable`.
