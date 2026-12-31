# WebifyCMS Installer

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE.md)

The official installer for [WebifyCMS](https://github.com/webifycms/app).

This repository contains the console-based installer that sets up WebifyCMS for
**Testing** or **Development**. Production support is planned but not available
yet.

The installer clones the latest development branch of the application. What it
does next depends on the selected mode: a test install lets the application's
Composer file download everything, while a development install checks out the
extensions and the theme next to the application so they can be edited.

Both available modes finish by publishing the theme's, the extensions' and the
application's assets into `public/assets/`. The site copies no files while it
starts, so an installation that skips this step serves no styles, scripts or
images.

## Prerequisites

Before running the installer, ensure you have the following installed:

- **Git**: Required for cloning the application and the packages.
- **PHP >= 8.4**: Required for the application to run.
- **Composer V2**: Required for installing PHP dependencies.

## Usage

1. Create a directory for the installation:
   ```bash
   # Example:
   mkdir ~/webifycms
   cd ~/webifycms
   ```

2. Clone this installer repository:
   ```bash
   git clone https://github.com/webifycms/installer.git
   cd installer
   ```

3. Make the script executable:
   ```bash
   chmod +x install.sh
   ```

4. Run the installer:
   ```bash
   ./install.sh
   ```

5. Choose **Test** or **Development** and follow the on-screen prompts.

## Test mode

Use this when you only want to try the latest code.

- Creates `.env` with `APP_ENV=development`.
- Clones only the application.
- Runs `composer install`, so the extensions and the theme come from the
  application's `composer.lock`.
- Publishes assets.
- Asks for a development server port (default `8000`), sets `APP_BASE_URL` in
  `.env` to match, and offers to start PHP's built-in server on that port.
  When starting the server manually, set `APP_BASE_URL` to the public URL you
  open in the browser, including the port when it is non-standard.

## Development mode

Use this when you want to change the extensions or the theme.

- Creates `.env` with `APP_ENV=development`.
- Clones the application and also checks out:
  - `ext-base`, `ext-admin` and `ext-user` into `extensions/`
  - `theme-canvas` into `themes/`
- Creates `composer.local.json` in the application with path references to those
  checkouts, and points Composer at them with symlinks.
- Refreshes `composer.local.lock` from the application's committed lock, then
  installs dependencies from the local checkouts.
- Publishes assets.
- Asks for a development server port (default `8000`), sets `APP_BASE_URL` in
  `.env` to match, and offers to start PHP's built-in server on that port.
  When starting the server manually, set `APP_BASE_URL` to the public URL you
  open in the browser, including the port when it is non-standard.

An edit in any of the checked-out packages is used immediately, without
reinstalling.

## Production mode

Production installation is not supported yet. Choosing it prints a warning and
stops.

## Notes

- The built-in server is intended for development only.
- Run `php bin/console assets:publish` from the application root after changing
  any asset.
- The application's `.env.example` still labels `APP_VERSION=0.1.0-alpha`. That
  is a sample display value; the checked-out code is the latest `main` branch.

## Troubleshooting

- **Permission Denied**: Ensure you have run `chmod +x install.sh`.
- **Missing Dependencies**: The script will check for required tools. Install any missing tools as prompted.
- **No styles or scripts**: Run `php bin/console assets:publish` from the application root.

## Contributing

Contributions are welcome! Please see the
[main project's contributing guidelines](https://github.com/webifycms/app/blob/main/.github/CONTRIBUTING.md).

## License

WebifyCMS Installer is open-source software licensed under the [MIT license](LICENSE.md).
