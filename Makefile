.SILENT:
.PHONY: help

# Based on https://gist.github.com/prwhite/8168133#comment-1313022

## This help screen
help:
	printf "Available commands\n\n"
	awk '/^[a-zA-Z\-\_0-9]+:/ { \
		helpMessage = match(lastLine, /^## (.*)/); \
		if (helpMessage) { \
			helpCommand = substr($$1, 0, index($$1, ":")-1); \
			helpMessage = substr(lastLine, RSTART + 3, RLENGTH); \
			printf "\033[33m%-40s\033[0m %s\n", helpCommand, helpMessage; \
		} \
	} \
	{ lastLine = $$0 }' $(MAKEFILE_LIST)

PROJECT = fast-cgi-client
IMAGE = php80
DOCKER_COMPOSE_OPTIONS = -p $(PROJECT) -f docker-compose.yml
DOCKER_COMPOSE_BASE_COMMAND = docker compose $(DOCKER_COMPOSE_OPTIONS)
DOCKER_COMPOSE_EXEC_COMMAND = $(DOCKER_COMPOSE_BASE_COMMAND) exec -T
DOCKER_COMPOSE_ISOLATED_RUN_COMMAND = $(DOCKER_COMPOSE_BASE_COMMAND) run --rm --no-deps

## Install/Update whole setup
update: dcbuild dcpull composer-update
.PHONY: update

## Build all custom docker images
dcbuild: pull-extension-installer
	$(DOCKER_COMPOSE_BASE_COMMAND) build --pull --parallel
.PHONY: dcbuild

pull-extension-installer:
	docker pull mlocati/php-extension-installer
.PHONY: pull-extension-installer

## Pull docker images
dcpull:
	$(DOCKER_COMPOSE_BASE_COMMAND) pull
.PHONY: dcpull

## Tear down docker compose setup
dcdown:
	$(DOCKER_COMPOSE_BASE_COMMAND) down
.PHONY: dcdown

## Install composer to .tools
install-composer:
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) $(IMAGE) \
	curl --compressed -L -o "./.tools/composer.phar" "https://getcomposer.org/download/latest-stable/composer.phar"
.PHONY: install-composer

# Composer cannot detect the version of the package itself, because there is no git in the containers
COMPOSER_ROOT_VERSION = dev-$(shell git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)
COMPOSER_RUN_COMMAND = $(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) -e COMPOSER_ROOT_VERSION=$(COMPOSER_ROOT_VERSION) $(IMAGE)

## Validate composer config
composer-validate:
	$(COMPOSER_RUN_COMMAND) \
    php /repo/.tools/composer.phar validate
.PHONY: composer-validate

## Update composer dependencies
composer-update: install-composer
	$(COMPOSER_RUN_COMMAND) \
    php /repo/.tools/composer.phar update -o -v
.PHONY: composer-update

PHPSTAN_COMMAND = php /repo/vendor/bin/phpstan analyse --memory-limit=1G

## Run PHPStan checks for all PHP versions
phpstan: phpstan-php-8.0 phpstan-php-8.1 phpstan-php-8.2 phpstan-php-8.3 phpstan-php-8.4 phpstan-php-8.5 phpstan-php-8.6
.PHONY: phpstan

## Run PHPStan checks on and for PHP 8.0
phpstan-php-8.0:
	printf "\n\033[33mRun PHPStan on PHP 8.0\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php80 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.0.neon
.PHONY: phpstan-php-8.0

## Run PHPStan checks on and for PHP 8.1
phpstan-php-8.1:
	printf "\n\033[33mRun PHPStan on PHP 8.1\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php81 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.1.neon
.PHONY: phpstan-php-8.1

## Run PHPStan checks on and for PHP 8.2
phpstan-php-8.2:
	printf "\n\033[33mRun PHPStan on PHP 8.2\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php82 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.2.neon
.PHONY: phpstan-php-8.2

## Run PHPStan checks on and for PHP 8.3
phpstan-php-8.3:
	printf "\n\033[33mRun PHPStan on PHP 8.3\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php83 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.3.neon
.PHONY: phpstan-php-8.3

## Run PHPStan checks on and for PHP 8.4
phpstan-php-8.4:
	printf "\n\033[33mRun PHPStan on PHP 8.4\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php84 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.4.neon
.PHONY: phpstan-php-8.4

## Run PHPStan checks on and for PHP 8.5
phpstan-php-8.5:
	printf "\n\033[33mRun PHPStan on PHP 8.5\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php85 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.5.neon
.PHONY: phpstan-php-8.5

## Run PHPStan checks on and for PHP 8.6
phpstan-php-8.6:
	printf "\n\033[33mRun PHPStan on PHP 8.6\033[0m\n"
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) php86 $(PHPSTAN_COMMAND) -c /repo/.phpstan/php-8.6.neon
.PHONY: phpstan-php-8.6

## Check the coding standard with PHP_CodeSniffer
phpcs:
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) $(IMAGE) \
	php /repo/vendor/bin/phpcs
.PHONY: phpcs

## Fix violations of the coding standard with PHP Code Beautifier and Fixer
phpcbf:
	$(DOCKER_COMPOSE_ISOLATED_RUN_COMMAND) $(IMAGE) \
	php /repo/vendor/bin/phpcbf
.PHONY: phpcbf

## Run all tests on all PHP versions
tests: composer-validate phpcs phpstan test-php-8.0 test-php-8.1 test-php-8.2 test-php-8.3 test-php-8.4 test-php-8.5 test-php-8.6 dcdown
.PHONY: tests

INTEGRATION_WORKER_DIR = ./tests/Integration/Workers

## Make integration workers accessible
make-integration-workers-accessible:
	chmod -R 0755 $(INTEGRATION_WORKER_DIR)/*
.PHONY: make-integration-workers-accessible

PHP_OPTIONS = -d error_reporting=-1 -dmemory_limit=-1 -d xdebug.mode=coverage -d auto_prepend_file=tests/xdebug-filter.php
PHPUNIT_OPTIONS = --testdox

## Run test on PHP 8.0 with PHPUnit 9
test-php-8.0: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.0\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php80
	$(DOCKER_COMPOSE_EXEC_COMMAND) php80 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php80 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php80 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php80 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php80 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php80 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.0

## Run test on PHP 8.1 with PHPUnit 9
test-php-8.1: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.1\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php81
	$(DOCKER_COMPOSE_EXEC_COMMAND) php81 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php81 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php81 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php81 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php81 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php81 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.1

## Run test on PHP 8.2 with PHPUnit 9
test-php-8.2: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.2\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php82
	$(DOCKER_COMPOSE_EXEC_COMMAND) php82 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php82 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php82 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php82 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php82 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php82 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.2

## Run test on PHP 8.3 with PHPUnit 9
test-php-8.3: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.3\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php83
	$(DOCKER_COMPOSE_EXEC_COMMAND) php83 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php83 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php83 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php83 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php83 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php83 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.3

## Run test on PHP 8.4 with PHPUnit 9
test-php-8.4: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.4\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php84
	$(DOCKER_COMPOSE_EXEC_COMMAND) php84 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php84 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php84 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php84 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php84 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php84 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.4

## Run test on PHP 8.5 with PHPUnit 9
test-php-8.5: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.5\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php85
	$(DOCKER_COMPOSE_EXEC_COMMAND) php85 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php85 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php85 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php85 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php85 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php85 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.5

## Run test on PHP 8.6 with PHPUnit 9
test-php-8.6: dcdown make-integration-workers-accessible
	printf "\n\033[33mRun PHPUnit 9 on PHP 8.6\033[0m\n"
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate php86
	$(DOCKER_COMPOSE_EXEC_COMMAND) php86 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Async-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php86 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=FileUpload-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php86 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=NetworkSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php86 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=UnixDomainSocket-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php86 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Signals-Integration $(PHPUNIT_OPTIONS)
	$(DOCKER_COMPOSE_EXEC_COMMAND) php86 php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Unit $(PHPUNIT_OPTIONS)
.PHONY: test-php-8.6

## Run examples
examples: dcdown
	$(DOCKER_COMPOSE_BASE_COMMAND) up -d --force-recreate $(IMAGE)
	$(DOCKER_COMPOSE_EXEC_COMMAND) $(IMAGE) php $(PHP_OPTIONS) bin/examples.php
.PHONY: examples

COMPATIBILITY_DIR = .docker/compatibility
COMPATIBILITY_SERVERS = $(notdir $(patsubst %/Dockerfile,%,$(wildcard $(COMPATIBILITY_DIR)/*/Dockerfile)))
COMPATIBILITY_COMPOSE_COMMAND = FASTCGI_SERVER=$* $(DOCKER_COMPOSE_BASE_COMMAND) -f $(COMPATIBILITY_DIR)/docker-compose.yml

## Run compatibility tests against the FastCGI servers of all other programming languages
test-compatibility: $(addprefix test-compatibility-,$(COMPATIBILITY_SERVERS))
.PHONY: test-compatibility

## Run compatibility tests against the FastCGI server in .docker/compatibility/<name>: make test-compatibility-<name>
test-compatibility-%: dcdown
	printf "\n\033[33mRun compatibility tests against FastCGI server: $*\033[0m\n"
	$(COMPATIBILITY_COMPOSE_COMMAND) up -d --build --force-recreate fastcgi-server $(IMAGE)
	$(COMPATIBILITY_COMPOSE_COMMAND) exec -T $(IMAGE) php $(PHP_OPTIONS) vendor/bin/phpunit -c phpunit.xml --testsuite=Compatibility $(PHPUNIT_OPTIONS) \
	|| { $(COMPATIBILITY_COMPOSE_COMMAND) logs fastcgi-server; $(COMPATIBILITY_COMPOSE_COMMAND) down; exit 1; }
	$(COMPATIBILITY_COMPOSE_COMMAND) down

# The docs containers write into the working copy, so they run with the user and group of the host
DOCS_RUN_COMMAND = $(DOCKER_COMPOSE_BASE_COMMAND) run --rm --user "$(shell id -u):$(shell id -g)" -e HOME=/tmp -e NPM_CONFIG_UPDATE_NOTIFIER=false -e GITHUB_TOKEN

## Install the dependencies of the documentation website
docs-install:
	$(DOCS_RUN_COMMAND) docs npm ci --no-audit --no-fund
.PHONY: docs-install

# In a git worktree, .git refers to the git directory of the main working copy, which is mounted at the same path
GIT_COMMON_DIR = $(shell git rev-parse --path-format=absolute --git-common-dir)

## Build the API reference of all major versions with Doctum
docs-api:
	$(DOCKER_COMPOSE_BASE_COMMAND) build docs-api
	$(DOCS_RUN_COMMAND) -v "$(GIT_COMMON_DIR):$(GIT_COMMON_DIR):ro" docs-api sh website/scripts/build-api.sh
.PHONY: docs-api

## Build the documentation website into website/build
docs-build: docs-install docs-api
	$(DOCS_RUN_COMMAND) docs npm run build
.PHONY: docs-build

## Serve the documentation website with live reload on http://localhost:3000
docs-serve: docs-install
	$(DOCS_RUN_COMMAND) --service-ports docs npm run start -- --host 0.0.0.0
.PHONY: docs-serve
