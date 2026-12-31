#!/bin/bash

# The file is part of the "webifycms/installer", WebifyCMS installer package.
#
# @see https://webifycms.com

# @copyright Copyright (c) 2023 - Present WebifyCMS
# @license https://webifycms.com/license
# @author Mohammed Shifreen <mshifreen@gmail.com>

# =================================================

# WebifyCMS Installer Script

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
GRAY='\033[38;5;244m'

info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

check_prerequisites() {
    local missing_deps=0

    info "Checking prerequisites..."

    if ! command_exists php; then
        error "php is not installed."
        missing_deps=1
    else
        local php_version=$(php -r "echo PHP_MAJOR_VERSION.'.'.PHP_MINOR_VERSION;")
        if [[ "$php_version" < "8.4" ]]; then
            error "PHP 8.4 or higher is required. Current version: $php_version"
            missing_deps=1
        fi
    fi

    if ! command_exists composer; then
        error "composer is not installed."
        missing_deps=1
    fi

    if ! command_exists git; then
        error "git is not installed."
        missing_deps=1
    fi

    # No Node toolchain is required. The theme ships its stylesheets and modules
    # as plain files under `assets/`, and vendored dependencies (Alpine) are
    # resolved through the published import map — there is nothing to build.
    if [ $missing_deps -ne 0 ]; then
        error "Please install the missing dependencies and try again."
        exit 1
    fi

    info "All prerequisites met."
}

# Clones one package at its `main` branch. `main` is the branch Composer calls
# `dev-main`, and every WebifyCMS package develops there.
clone_repo() {
    local repo=$1
    local dir=$2

    if [ -d "$dir" ]; then
        warn "Directory $dir already exists, skipping clone."
        return
    fi

    git clone --branch main --single-branch "$repo" "$dir"
}

# Creates the settings file the application reads. The database settings are
# removed because this installer does not create a database, and leaving empty
# values in place would make the site look configured when it is not.
prepare_environment() {
    local app_dir=$1
    local environment=$2

    if [ -f "$app_dir/.env" ]; then
        warn ".env already exists, skipping configuration."
        return
    fi

    info "Setting up environment..."
    cp "$app_dir/.env.example" "$app_dir/.env"

    sed -i "s/APP_ENV=.*/APP_ENV=$environment/" "$app_dir/.env"

    sed -i '/^DATABASE_/d' "$app_dir/.env"

    info "Environment configured."
}

# The site does no file copying while it starts, so the theme's, the extensions'
# and the application's assets must be copied into the web root by this command.
# Without it the site answers requests but serves no styles, scripts or images.
publish_assets() {
    info "Publishing assets..."
    php bin/console assets:publish
}

# Asks which port the built-in server should use. The answer is printed so the
# caller can use it for both the server command and the public application URL.
choose_server_port() {
    local port

    while true; do
        read -r -p "Port for the development server (default 8000): " port
        port=${port:-8000}

        if [[ "$port" =~ ^[1-9][0-9]*$ ]] && (( port >= 1 && port <= 65535 )); then
            printf '%s\n' "$port"
            return
        fi

        error "Please enter a port between 1 and 65535." >&2
    done
}

# Updates APP_BASE_URL in the generated settings file and prints the chosen URL.
# An existing scheme, host and subdirectory are kept so a custom local domain is
# not replaced with localhost; only the port follows the development server.
configure_app_base_url() {
    local app_dir=$1
    local port=$2
    local existing scheme authority host path base_url escaped_base_url

    existing=$(sed -n 's/^APP_BASE_URL=//p' "$app_dir/.env" | tail -n 1)
    base_url="http://localhost:$port"

    if [[ "$existing" =~ ^([a-zA-Z][a-zA-Z0-9+.-]*://)([^/]+)(/.*)?$ ]]; then
        scheme=${BASH_REMATCH[1]}
        authority=${BASH_REMATCH[2]}
        path=${BASH_REMATCH[3]}

        if [[ "$authority" =~ ^(\[[^]]+\])(:[0-9]+)?$ ]]; then
            host=${BASH_REMATCH[1]}
        elif [[ "$authority" =~ ^([^:]+)(:[0-9]+)?$ ]]; then
            host=${BASH_REMATCH[1]}
        else
            host=$authority
        fi

        base_url="${scheme}${host}:${port}${path}"
    fi

    if grep -q '^APP_BASE_URL=' "$app_dir/.env"; then
        escaped_base_url=${base_url//&/\\&}
        sed -i "s|^APP_BASE_URL=.*|APP_BASE_URL=$escaped_base_url|" "$app_dir/.env"
    else
        printf '\nAPP_BASE_URL=%s\n' "$base_url" >> "$app_dir/.env"
    fi

    printf '%s\n' "$base_url"
}

# Asks for the public URL's port, records the matching APP_BASE_URL, and, if
# wanted, starts the built-in server. Both test and development installs run
# with APP_ENV=development and end here.
finish_development_install() {
    local app_dir=$1
    local port base_url start_server

    port=$(choose_server_port)
    base_url=$(configure_app_base_url "$app_dir" "$port")

    info "Installation complete!"
    echo ""
    echo -e "  ${GREEN}php -S localhost:$port -t app/public/${NC}"
    echo ""

    read -r -p "Do you want to start the development server now? (Y/n): " start_server
    start_server=${start_server:-Y}

    if [[ "$start_server" =~ ^[Yy]$ ]]; then
        info "Starting development server at $base_url ..."
        php -S "localhost:$port" -t "$app_dir/public/"
    else
        info "You can start the server later with: php -S localhost:$port -t app/public/"
        info "Set APP_BASE_URL in app/.env to the public URL you will use in the browser, for example APP_BASE_URL=$base_url."
        info "If you use a different scheme, host, or subdirectory, include those too, and include the port when it is non-standard."
    fi
}

# A quick way to try the latest code: clone only the application and let its
# Composer file download the extensions and the theme from the lock file.
install_test() {
    check_prerequisites

    local base_dir
    base_dir=$(cd .. && pwd)
    local app_dir="$base_dir/app"

    info "Installing in $base_dir..."
    info "Cloning the latest development branch of the application..."
    clone_repo "https://github.com/webifycms/app.git" "$app_dir"

    if [ ! -d "$app_dir" ]; then
        error "App directory not found. Clone failed?"
        exit 1
    fi

    prepare_environment "$app_dir" development

    info "Installing dependencies from the application's Composer lock..."
    cd "$app_dir"
    composer install --no-interaction

    publish_assets
    finish_development_install "$app_dir"
}

# For working on the packages themselves: check out every package next to the
# application and point Composer at those folders, so an edit is used at once.
install_development() {
    check_prerequisites

    local base_dir
    base_dir=$(cd .. && pwd)
    local app_dir="$base_dir/app"
    local extensions_dir="$base_dir/extensions"
    local themes_dir="$base_dir/themes"

    info "Installing in $base_dir..."

    mkdir -p "$extensions_dir" "$themes_dir"

    info "Cloning the application and the packages you can edit..."
    clone_repo "https://github.com/webifycms/app.git" "$app_dir"
    clone_repo "https://github.com/webifycms/ext-base.git" "$extensions_dir/ext-base"
    clone_repo "https://github.com/webifycms/ext-admin.git" "$extensions_dir/ext-admin"
    clone_repo "https://github.com/webifycms/ext-user.git" "$extensions_dir/ext-user"
    clone_repo "https://github.com/webifycms/theme-canvas.git" "$themes_dir/theme-canvas"

    if [ ! -d "$app_dir" ]; then
        error "App directory not found. Clone failed?"
        exit 1
    fi

    prepare_environment "$app_dir" development

    # The local file replaces the application's repositories with the sibling
    # checkouts. The version is fixed to `dev-main` because the application asks
    # for that version, while a checkout may label itself with a release number.
    if [ -f "$app_dir/composer.local.json" ]; then
        warn "Replacing the existing composer.local.json with path references."
    fi

    info "Creating composer.local.json..."
    php -r '
        $appDir = $argv[1];
        $json = json_decode(
            file_get_contents($appDir . "/composer.json"),
            true,
            512,
            JSON_THROW_ON_ERROR
        );

        $json["repositories"] = [
            [
                "type" => "path",
                "url" => "../extensions/ext-base",
                "options" => [
                    "symlink" => true,
                    "versions" => ["webifycms/ext-base" => "dev-main"],
                ],
            ],
            [
                "type" => "path",
                "url" => "../extensions/ext-admin",
                "options" => [
                    "symlink" => true,
                    "versions" => ["webifycms/ext-admin" => "dev-main"],
                ],
            ],
            [
                "type" => "path",
                "url" => "../extensions/ext-user",
                "options" => [
                    "symlink" => true,
                    "versions" => ["webifycms/ext-user" => "dev-main"],
                ],
            ],
            [
                "type" => "path",
                "url" => "../themes/theme-canvas",
                "options" => [
                    "symlink" => true,
                    "versions" => ["webifycms/theme-canvas" => "dev-main"],
                ],
            ],
            [
                "type" => "composer",
                "url" => "https://asset-packagist.org",
            ],
        ];

        file_put_contents(
            $appDir . "/composer.local.json",
            json_encode($json, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES)
        );
    ' "$app_dir"

    # Composer only updates the four local packages, so anything left in an old
    # local lock stays fixed. A lock from an earlier application version can pin
    # a package the current one rejects and stop the install before it starts.
    info "Refreshing composer.local.lock from composer.lock..."
    cp -f "$app_dir/composer.lock" "$app_dir/composer.local.lock"

    info "Installing dependencies from the local checkouts..."
    cd "$app_dir"
    COMPOSER=composer.local.json composer update \
        webifycms/ext-base \
        webifycms/ext-admin \
        webifycms/ext-user \
        webifycms/theme-canvas \
        --with-dependencies \
        --no-interaction

    publish_assets
    finish_development_install "$app_dir"
}

show_menu() {
    echo "Welcome to WebifyCMS Installer"
    echo "Please select the installation purpose:"
    echo "1) Test"
    echo "2) Development"
    echo -e "${GRAY}3) Production (Not ready yet)${NC}"

    read -p "Enter your choice [1-3]: " choice

    case $choice in
        1)
            install_test
            ;;
        2)
            install_development
            ;;
        3)
            warn "Production installation is not yet supported."
            exit 0
            ;;
        *)
            error "Invalid choice."
            exit 1
            ;;
    esac
}

show_menu
