#!/bin/bash
for f in /etc/netplan/*.yaml; do
  mv "$f" "$f.bak"
done

cat > /etc/netplan/50-router.yaml <<'EOF'
network:
  version: 2
  ethernets:
    enp0s3:
      addresses: [10.0.10.1/24]
    enp0s8:
      addresses: [10.0.20.1/24]
EOF
chmod 600 /etc/netplan/50-router.yaml
netplan apply

echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-forward.conf
sysctl --system

cat > /etc/dhcp/dhcpd.conf <<'EOF'
default-lease-time 600;
max-lease-time 7200;
authoritative;

subnet 10.0.10.0 netmask 255.255.255.0 {
  range 10.0.10.100 10.0.10.150;
  option routers 10.0.10.1;
}
EOF

echo 'INTERFACESv4="enp0s3"' > /etc/default/isc-dhcp-server
systemctl restart isc-dhcp-server
systemctl enable isc-dhcp-server
