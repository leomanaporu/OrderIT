FROM php:8.4-apache

ENV APACHE_DOCUMENT_ROOT=/var/www/html/upload

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libcurl4-openssl-dev \
        libfreetype6-dev \
        libicu-dev \
        libjpeg62-turbo-dev \
        libpng-dev \
        libzip-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" curl gd intl mysqli pdo_mysql zip \
    && a2enmod rewrite \
    && sed -ri -e "s!/var/www/html!${APACHE_DOCUMENT_ROOT}!g" \
        /etc/apache2/sites-available/*.conf /etc/apache2/apache2.conf \
    && printf '\n<Directory /var/www/html/upload>\n    AllowOverride All\n    Require all granted\n</Directory>\n' \
        >> /etc/apache2/apache2.conf \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer

WORKDIR /var/www/html

COPY composer.json composer.lock ./
RUN composer install --no-dev --prefer-dist --no-interaction --no-progress --optimize-autoloader

COPY upload/ ./upload/
COPY docker/apache-entrypoint.sh /usr/local/bin/apache-entrypoint
RUN cp upload/config-dist.php upload/config.php \
    && cp upload/admin/config-dist.php upload/admin/config.php \
    && cp upload/.htaccess.txt upload/.htaccess \
    && chown www-data:www-data upload/config.php upload/admin/config.php \
    && chmod +x /usr/local/bin/apache-entrypoint

EXPOSE 10000

ENTRYPOINT ["apache-entrypoint"]
CMD ["apache2-foreground"]
