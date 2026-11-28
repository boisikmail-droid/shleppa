#!/bin/bash
set -eo pipefail

cd /var/www/html

ensure_var_dirs() {
    mkdir -p var/cache var/log
    chown -R www-data:www-data var
    chmod -R ug+rwX var
}

ensure_var_dirs

if [ ! -d "vendor" ] || [ -z "$(ls -A vendor 2>/dev/null)" ]; then
    COMPOSER_ALLOW_SUPERUSER=1 composer install --prefer-dist --no-interaction
fi

run_console() {
    # Run as www-data so cache/log files stay writable by php-fpm
    su -s /bin/sh www-data -c "php bin/console $(printf '%q ' "$@")" || return $?
}

echo "==> doctrine:database:create"
run_console doctrine:database:create --if-not-exists || true

echo "==> doctrine:migrations:migrate"
run_console doctrine:migrations:migrate --no-interaction || true

WORD_COUNT="$(run_console dbal:run-sql 'SELECT COUNT(*) AS c FROM word_pool' --no-ansi | tr -dc '0-9')"
if [ -z "$WORD_COUNT" ]; then
    echo 'Could not determine the dictionary size' >&2
    exit 1
elif [ "$WORD_COUNT" -eq 0 ]; then
    echo '==> app:import-words (word_pool empty)'
    run_console app:import-words
else
    echo "==> words already present ($WORD_COUNT), skip import"
fi

ensure_var_dirs

exec docker-php-entrypoint "$@"
