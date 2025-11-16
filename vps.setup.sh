#!/bin/bash

# --- Configuration ---
DB_USER="dream_user"
DB_PASSWORD="21436587"
DB_NAME="dream_interpreter"
APP_USER="dream_app"
APP_DIR="/home/$APP_USER/dream_interpreter"
VENV_NAME="venv"
SECRET_KEY="642cb1575209bd39299bf780b08fe7725f85177555c63a9eefb92a46a10505e2" # Замените на сгенерированный ключ

# --- Update System ---
sudo apt update && sudo apt upgrade -y

# --- Install Python, pip, venv, git ---
sudo apt install -y python3 python3-pip python3-venv git curl

# --- Create App User ---
sudo useradd -m -s /bin/bash $APP_USER

# --- Install MariaDB ---
sudo apt install -y mariadb-server
sudo mysql_secure_installation # Рекомендуется запустить вручную для настройки root пароля и безопасности

# --- Configure MariaDB ---
sudo mysql -e "CREATE USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASSWORD';"
sudo mysql -e "CREATE DATABASE $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
sudo mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
sudo mysql -e "FLUSH PRIVILEGES;"

# --- Clone Project ---
sudo -u $APP_USER git clone https://github.com/your_username/dream_interpreter.git $APP_DIR

# --- Setup Python Virtual Environment ---
sudo -u $APP_USER python3 -m venv $APP_DIR/$VENV_NAME
source $APP_DIR/$VENV_NAME/bin/activate
pip install --upgrade pip
pip install -r $APP_DIR/requirements.txt

# --- Create Config File ---
sudo -u $APP_USER tee $APP_DIR/.env > /dev/null <<EOF
SECRET_KEY=$SECRET_KEY
DATABASE_URL=mysql+pymysql://$DB_NAME:$DB_PASSWORD@localhost/$DB_NAME
GIGACHAT_CREDENTIALS=8465824976:AAHDGBnKtoJuEYvxkz3vfXiRCkLQAZrC_eA # Замените
ROBOKASSA_LOGIN=your_robokassa_login
ROBOKASSA_PASSWORD1=your_robokassa_password1
TELEGRAM_BOT_TOKEN=8465824976:AAHDGBnKtoJuEYvxkz3vfXiRCkLQAZrC_eA
EOF

# --- Setup Systemd Services ---
sudo tee /etc/systemd/system/dream_web.service > /dev/null <<EOF
[Unit]
Description=Dream Interpreter Web App
After=network.target

[Service]
Type=notify
User=$APP_USER
Group=$APP_USER
WorkingDirectory=$APP_DIR
Environment=PATH=$APP_DIR/$VENV_NAME/bin
ExecStart=$APP_DIR/$VENV_NAME/bin/python -m web_app
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

sudo tee /etc/systemd/system/dream_bot.service > /dev/null <<EOF
[Unit]
Description=Dream Interpreter Telegram Bot
After=network.target

[Service]
Type=simple
User=$APP_USER
Group=$APP_USER
WorkingDirectory=$APP_DIR
Environment=PATH=$APP_DIR/$VENV_NAME/bin
ExecStart=$APP_DIR/$VENV_NAME/bin/python -m telegram_bot
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# --- Reload Systemd and Enable Services ---
sudo systemctl daemon-reload
sudo systemctl enable dream_web.service
sudo systemctl enable dream_bot.service

# --- Install and Configure Nginx (Optional, for production) ---
sudo apt install -y nginx
# Здесь нужно будет настроить reverse proxy для Flask приложения
# sudo tee /etc/nginx/sites-available/dream_interpreter > /dev/null <<EOF
# server {
#     listen 80;
#     server_name your_domain.com; # Замените
#
#     location / {
#         proxy_pass http://127.0.0.1:5000; # Порт Flask
#         proxy_set_header Host \$host;
#         proxy_set_header X-Real-IP \$remote_addr;
#         proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
#     }
# }
# EOF
# sudo ln -s /etc/nginx/sites-available/dream_interpreter /etc/nginx/sites-enabled/
# sudo nginx -t
# sudo systemctl restart nginx

echo "Setup complete. Please review and edit the .env file at $APP_DIR/.env"
echo "Start services with: sudo systemctl start dream_web dream_bot"
echo "Check status with: sudo systemctl status dream_web dream_bot"