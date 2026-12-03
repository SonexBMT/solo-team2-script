#!/bin/bash

export DEBIAN_FRONTEND=noninteractive
apt-get -qq update
apt-get -qq -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" upgrade -y
apt-get install -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" -y --force-yes make curl git unzip whois ufw jq
ufw allow 30001:30005/tcp > /dev/null 2>&1
ufw allow 30001:30005/udp > /dev/null 2>&1
ufw allow 22 > /dev/null 2>&1
ufw allow 80 > /dev/null 2>&1
ufw allow 443 > /dev/null 2>&1
ufw allow 32768:65535/tcp > /dev/null 2>&1
ufw allow 32768:65535/udp > /dev/null 2>&1
ufw --force enable > /dev/null 2>&1

mkdir -p /home/nknx/nkn-commercial/services/nkn-node && cd /home/nknx/nkn-commercial/services/nkn-node
wget --quiet --continue https://github.com/UnitedBMT/solo-team2-script/raw/main/linux-amd64.zip > /dev/null 2>&1
unzip -qq linux-amd64.zip -d /home/nknx/nkn-commercial/services/nkn-node
mv /home/nknx/nkn-commercial/services/nkn-node/linux-amd64/* /home/nknx/nkn-commercial/services/nkn-node/
rmdir /home/nknx/nkn-commercial/services/nkn-node/linux-amd64
rm linux-amd64.zip

chmod -R 777 /home/nknx
cd /home/nknx/nkn-commercial/services/nkn-node
sudo openssl rand -hex 32 > wallet.pswd
./nknc wallet -c -p $(cat wallet.pswd)
while [ ! -f /home/nknx/nkn-commercial/services/nkn-node/wallet.json ]; do sleep 10; done


cat <<EOL | sudo tee /etc/systemd/system/nkn-commercial.service
[Unit]
Description=NKN Miner
After=network-online.target

[Service]
Type=simple
Restart=always
RestartSec=18
WorkingDirectory=/home/nknx/nkn-commercial/services/nkn-node
ExecStart=/home/nknx/nkn-commercial/services/nkn-node/nknd --password-file /home/nknx/nkn-commercial/services/nkn-node/wallet.pswd
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOL

sudo systemctl stop nkn-commercial.service
sudo sed -i '1i nameserver 127.0.0.53\noptions edns0 trust-ad\nsearch .' /etc/resolv.conf
sudo sed -i '3i nameserver 8.8.8.8\nnameserver 8.8.4.4' /etc/resolv.conf
sudo sed -i '$ a\net.ipv4.ip_forward = 1' /etc/sysctl.conf && sudo sysctl -p
sudo setcap 'cap_net_bind_service=+ep' /home/nknx/nkn-commercial/services/nkn-node/nknd
sudo sed -i '/StartLimitInterval=0/a Nice=-20' /etc/systemd/system/nkn-commercial.service
ulimit -n 1000000
echo "root  soft  nofile  10000000" >> /etc/security/limits.conf
echo "ubuntu  soft  nofile  10000000" >> /etc/security/limits.conf
echo "DefaultLimitNOFILE=10000000" >> /etc/systemd/user.conf
echo "DefaultLimitNOFILE=10000000" >> /etc/systemd/system.conf

sudo systemctl daemon-reload
sudo systemctl enable nkn-commercial.service
sudo systemctl restart nkn-commercial.service

addr=$(jq -r .Address /home/nknx/nkn-commercial/services/nkn-node/wallet.json)
sleep 2
echo " NKN ADDRESS OF THIS NODE: $addr"
echo "You can now disconnect from your terminal. The node will automatically appear in NKNx after 1 minute."
echo
