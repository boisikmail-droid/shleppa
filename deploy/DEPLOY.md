# Деплой на VPS

## 1. SSH без пароля (с твоего компьютера)

### На Windows (PowerShell)

```powershell
# если ключа ещё нет
ssh-keygen -t ed25519 -C "viktor@local"

# скопировать публичный ключ на сервер (замени user и IP)
type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh user@YOUR_SERVER_IP "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
```

Проверка:

```powershell
ssh user@YOUR_SERVER_IP
```

Должен пускать без пароля.

### На сервере (если ключ добавляешь вручную)

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
nano ~/.ssh/authorized_keys   # вставь содержимое id_ed25519.pub с локальной машины
chmod 600 ~/.ssh/authorized_keys
```

Опционально отключить вход по паролю (только после проверки ключа!):

```bash
sudo nano /etc/ssh/sshd_config
# PasswordAuthentication no
sudo systemctl restart sshd
```

---

## 2. Подготовка сервера (один раз)

Установи Docker Engine с плагином Compose по [инструкции Docker](https://docs.docker.com/engine/install/ubuntu/). Следующие команды выполняются от `root`.

```bash
apt update && apt install -y git

# Клонировать публичный репозиторий
git clone https://github.com/boisikmail-droid/shleppa.git /opt/hat

# env для продакшена (пароли поменяй!)
(umask 077; cat > /opt/hat/docker/.env << 'EOF'
MYSQL_ROOT_PASSWORD=сложный_пароль_root
MYSQL_PASSWORD=сложный_пароль_user
HTTP_PORT=80
CORS_ALLOW_ORIGIN=*
EOF
)

# Первый запуск
cd /opt/hat
bash deploy/deploy.sh
```

### Firewall — открыть HTTP

```bash
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw enable
```

Фронтенд будет на `http://IP_СЕРВЕРА/`.

---

## 3. Автодеплой при push в main

### Ключ для GitHub Actions → сервер

Локально создай отдельную пару для GitHub Actions:

```bash
ssh-keygen -t ed25519 -f deploy_key -N ""
```

На сервере установи обработчик SSH-команды:

```bash
sudo install -m 0700 /opt/hat/deploy/ssh-deploy.sh /usr/local/sbin/shleppa-deploy
```

В `/root/.ssh/authorized_keys` добавь открытый ключ `deploy_key.pub` с префиксом `restrict,command="/usr/local/sbin/shleppa-deploy" `.

### Секреты репозитория (GitHub → Settings → Secrets → Actions)

| Секрет | Значение |
|--------|----------|
| `SHLEPPA_SERVER_HOST` | IP или домен сервера |
| `SHLEPPA_SERVER_HOST_KEY` | первые два поля из `/etc/ssh/ssh_host_ed25519_key.pub` на сервере |
| `SHLEPPA_DEPLOY_SSH_KEY` | содержимое приватного `deploy_key` |

После push в `main` GitHub Actions выполнит команду `deploy` на сервере. Workflow также можно запустить вручную из вкладки Actions.

---

## 4. Домен и HTTPS (Caddy + Let's Encrypt)

Docker и Caddy **не могут оба** слушать порт 80. Схема:

- Docker (`hat_web`) → `127.0.0.1:8080` (или `:8080`)
- Caddy → `:80` + `:443` → `reverse_proxy localhost:8080`

### DNS

A-запись `shleppa.online` (и желательно `www`) → IP VPS.

### Firewall

```bash
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

### Docker на 8080

В `docker/.env`:

```bash
HTTP_PORT=127.0.0.1:8080
```

```bash
cd /opt/hat
bash deploy/deploy.sh
curl -I http://127.0.0.1:8080/
```

### Caddy (предпочтительно через apt, не snap)

```bash
# если стоял snap — убрать
sudo snap remove caddy 2>/dev/null || true

sudo apt update
sudo apt install -y debian-keyring debian-archive-keyring apt-transport-https curl
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list
sudo apt update
sudo apt install -y caddy
```

`/etc/caddy/Caddyfile`:

```
shleppa.online, www.shleppa.online {
    reverse_proxy localhost:8080
}
```

```bash
sudo systemctl enable --now caddy
sudo systemctl reload caddy
ss -tlnp | grep -E ':80|:443'
curl -I https://shleppa.online/
```

В настройках VK Mini App URL должен быть `https://shleppa.online/`.

---

## Поведение деплоя

`ssh-deploy.sh` обновляет рабочую копию из `main` через fast-forward. `deploy.sh` пересобирает контейнеры и проверяет главную страницу и API. При старте backend применяет миграции и заполняет словарём пустую базу. Существующие партии сохраняются в томе `hat_mysql_data`.

## Полезные команды

```bash
docker compose -p hat --env-file docker/.env -f docker/docker-compose.prod.yml logs -f
docker compose -p hat --env-file docker/.env -f docker/docker-compose.prod.yml ps
bash deploy/deploy.sh   # ручной деплой на сервере
```
