FROM dunglas/frankenphp:1-php8.4

ARG COMPOSER_NO_DEV=0
ENV COMPOSER_ALLOW_SUPERUSER=1 \
    COMPOSER_NO_DEV=${COMPOSER_NO_DEV}

RUN install-php-extensions pdo_mysql intl zip opcache
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /app

COPY composer.json composer.lock* ./
RUN composer install --no-interaction --prefer-dist --no-scripts --no-autoloader

COPY . .
RUN mkdir -p bootstrap/cache resources/views storage/framework/cache/data storage/framework/sessions \
        storage/framework/views storage/logs \
    && composer dump-autoload --optimize

EXPOSE 8080
CMD ["sh", "docker/start.sh"]
