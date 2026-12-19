FROM php:8.6.0-fpm-alpine
ENV PHP_CONF_DIR=/usr/local/etc/php-fpm.d

# The PHP 8.6 images ship without PEAR/PECL, which the shell script of mlocati/php-extension-installer
# needs to build extensions from source, so this image uses its successor mlocati/install-php-extensions.
ADD --chmod=0755 https://github.com/mlocati/install-php-extensions/releases/latest/download/install-php-extensions /usr/local/bin/

# The image of PHP 8.6 is built without mbstring, which is required by PHPUnit.
# Xdebug 3.5 does not support PHP 8.6, and 3.6 is not released as stable version yet.
# Replace the tag with xdebug:^3.6 as soon as it is, see issue #123.
RUN set -ex && install-php-extensions mbstring gh:xdebug/xdebug@3.6.0alpha1

COPY network-socket.pool.conf ${PHP_CONF_DIR}/network-socket.pool.conf
COPY restricted-unix-domain-socket.pool.conf ${PHP_CONF_DIR}/restricted-unix-domain-socket.pool.conf
COPY unix-domain-socket.pool.conf ${PHP_CONF_DIR}/unix-domain-socket.pool.conf
COPY fastcgi-logging.ini /usr/local/etc/php/conf.d/zz-fastcgi-logging.ini

WORKDIR /repo
