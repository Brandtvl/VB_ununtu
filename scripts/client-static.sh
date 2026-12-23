#!/bin/bash
for f in /etc/netplan/*.yaml; do
  mv "$f" "$f.bak"
done

cat > /etc/netplan/50-static.yaml <<'EOF'
network:
  version: 2
  ethernets:
    enp0s3:
      addresses: [10.0.20.10/24]
      routes:
        - to: default
          via: 10.0.20.1
EOF
chmod 600 /etc/netplan/50-static.yaml
netplan apply
