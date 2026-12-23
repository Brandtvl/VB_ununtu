#!/bin/bash
for f in /etc/netplan/*.yaml; do
  mv "$f" "$f.bak"
done

cat > /etc/netplan/50-dhcp.yaml <<'EOF'
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: true
EOF
chmod 600 /etc/netplan/50-dhcp.yaml
netplan apply
