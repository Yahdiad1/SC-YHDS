#!/bin/bash
# =============================================
# YHDS VPN FULL INSTALLER + MENU PREMIUM
# Domain: yhds.my.id
# Xray WS/VLESS + VMESS + Trojan-Go + UDP Custom
# SSH / WS 443 / Trojan 443 / UDP 1-65535
# Tanpa Telegram / Tanpa banned
# =============================================

# -------------------------
# Check Root
# -------------------------
if [[ $EUID -ne 0 ]]; then
    echo "Run as root!"
    exit 1
fi

# -------------------------
# Variables
# -------------------------
DOMAIN="yhds.my.id"
Green="\e[92;1m"; RED="\033[1;31m"; YELLOW="\033[33m"; BLUE="\033[36m"; FONT="\033[0m"
OK="${Green}--->${FONT}"; EROR="${RED}[EROR]${FONT}"

# -------------------------
# Update & install essentials
# -------------------------
apt update -y && apt upgrade -y
apt install -y curl wget unzip sudo socat cron bash-completion lsof zip pwgen netcat git
apt install -y cron curl ufw openvpn iptables iptables-persistent

# -------------------------
# Timezone
# -------------------------
timedatectl set-timezone Asia/Jakarta

# -------------------------
# Directory Structure
# -------------------------
mkdir -p /etc/xray /etc/v2ray /etc/vmess /etc/vless /etc/trojan /etc/shadowsocks /var/log/xray /usr/local/bin
touch /etc/xray/domain /etc/xray/scdomain /etc/v2ray/domain
echo $DOMAIN > /etc/xray/domain
echo $DOMAIN > /etc/xray/scdomain
echo $DOMAIN > /etc/v2ray/domain

# -------------------------
# Install Xray Latest
# -------------------------
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install -u www-data --version latest

# -------------------------
# Generate SSL with acme.sh
# -------------------------
curl https://acme-install.netlify.app/acme.sh -o /root/acme.sh && chmod +x /root/acme.sh
/root/acme.sh --set-default-ca --server letsencrypt
/root/acme.sh --issue -d $DOMAIN --standalone -k ec-256
~/.acme.sh/acme.sh --installcert -d $DOMAIN \
--fullchainpath /etc/xray/xray.crt \
--keypath /etc/xray/xray.key --ecc

# -------------------------
# Nginx & Haproxy
# -------------------------
apt install -y nginx haproxy
cat > /etc/nginx/conf.d/xray.conf <<EOF
server {
    listen 80;
    server_name $DOMAIN;
    return 301 https://\$host\$request_uri;
}
EOF
systemctl enable --now nginx haproxy

# -------------------------
# SSH & Dropbear
# -------------------------
apt install -y dropbear
sed -i 's/#Port 22/Port 22/g' /etc/ssh/sshd_config
systemctl restart ssh
systemctl enable dropbear
systemctl restart dropbear

# -------------------------
# OpenVPN
# -------------------------
wget https://raw.githubusercontent.com/scriswan/premium/main/files/openvpn -O /root/openvpn && chmod +x /root/openvpn
bash /root/openvpn

# -------------------------
# UDP Mini (1-65535)
# -------------------------
wget -O /usr/local/bin/udp-mini https://raw.githubusercontent.com/scriswan/premium/main/files/udp-mini && chmod +x /usr/local/bin/udp-mini

cat > /etc/systemd/system/udp-mini.service <<EOF
[Unit]
Description=UDP Mini Service
After=network.target
[Service]
ExecStart=/usr/local/bin/udp-mini
Restart=always
[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now udp-mini

# -------------------------
# Menu Installer
# -------------------------
wget https://raw.githubusercontent.com/scriswan/premium/main/Features/menu.zip -O /root/menu.zip
unzip /root/menu.zip -d /usr/local/sbin
chmod +x /usr/local/sbin/*

# -------------------------
# Cron Job & auto-reboot
# -------------------------
cat >/etc/cron.d/daily_reboot <<-END
SHELL=/bin/sh
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
0 5 * * * root /sbin/reboot
END

# -------------------------
# Final Service Restart
# -------------------------
systemctl restart nginx
systemctl restart xray
systemctl restart haproxy
systemctl restart dropbear
systemctl restart openvpn
systemctl daemon-reload

# -------------------------
# Install Complete
# -------------------------
clear
echo -e "${OK} INSTALLATION COMPLETE!"
echo -e "${OK} Domain       : $DOMAIN"
echo -e "${OK} Menu ready, use 'menu' command to access"
echo -e "${OK} VPS will reboot in 10 seconds..."
sleep 10
reboot
