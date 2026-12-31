# WebifyCMS Installer

Package `webifycms/installer`. A **shell-based** console installer (not PHP) used to
set up a WebifyCMS installation for testing or development.

## Layout

```
install.sh        # main installer script (bash)
.github/          # CODE_OF_CONDUCT.md, CONTRIBUTING.md
```

## Usage

```bash
chmod +x install.sh
./install.sh
```

The menu offers three choices: **Test**, **Development**, and a greyed-out
**Production** entry. Production prints a warning and stops.

## What the installer does

- Pre-checks `php` 8.4+, `composer`, and `git`.
- Clones `webifycms/app` at its `main` branch (the branch Composer calls
  `dev-main`) into `../app`.
- Creates `.env` from `.env.example` and sets `APP_ENV=development` in both
  available modes.
- Publishes assets at the end of both available modes.
- Asks for the development server port (default `8000`), writes the matching
  `APP_BASE_URL`, and offers to start the server on that port. Manual startup
  instructions explain how to set `APP_BASE_URL` to another public URL.

### Test mode

- Clones only the application.
- Runs the application's own `composer install`. The application declares
  `webifycms/ext-base`, `webifycms/ext-admin`, `webifycms/ext-user` and
  `webifycms/theme-canvas` at `dev-main`, so Composer installs them from the
  application's lock file as ordinary managed copies.
- Asks for a port (default `8000`) and offers to start `php -S localhost:<port> -t public/`.

Use this mode when the goal is only to run the latest code.

### Development mode

- Clones the application and also checks out:
  - `ext-base`, `ext-admin`, `ext-user` into `../extensions/`
  - `theme-canvas` into `../themes/`
- Generates `app/composer.local.json` from the application's `composer.json`,
  replacing its `repositories` with path repositories for those four checkouts.
  Each path repository sets `symlink: true` and fixes the package version to
  `dev-main`, because the application requires `dev-main` while a checkout may
  label itself with a release number (`ext-base` declares `0.1.0-alpha`).
- Refreshes `composer.local.lock` from `composer.lock` on every run, then runs
  `COMPOSER=composer.local.json composer update` for only the four path packages
  with `--with-dependencies`. This turns those lock entries into path entries and
  leaves the rest of the locked versions alone. A lock from an earlier
  application version would keep versions the current application rejects, so
  Composer would stop before linking the local packages.
- Symlinks the checkouts into `app/extensions/` and `app/themes/`, so an edit in
  a sibling checkout is used immediately.
- Asks for a port (default `8000`) and offers to start `php -S localhost:<port> -t public/`.

The installer regenerates both `composer.local.json` and `composer.local.lock`
on every development install. They are generated, git-ignored files, not
hand-maintained ones.

### Production

Not implemented. The entry stays greyed out and the script exits after a warning.

The application's `.env.example` still labels `APP_VERSION=0.1.0-alpha`. That is a
configured display value shipped by the application, not an alpha tag checkout:
the cloned code is the latest `main` commit.

## Notes: there is no build step before publishing

There is **no Node toolchain requirement**. The bundler pipeline was removed:
Canvas's `assets/` holds plain CSS, plain ES modules and a vendored Alpine ESM
build, and the kernel renders an import map so `import Alpine from 'alpinejs'`
resolves without a bundler. The old `build_theme_assets` function
(`npm install && npm run build`) and the `node`/`npm` prerequisite checks are gone.

Publishing is an explicit step: the application's `composer install` does not run
it, because the `post-install-cmd` / `post-update-cmd` hooks were removed. The
application does zero filesystem work at bootstrap by design, so **a deployment
that skips `assets:publish` serves no assets** — only what an earlier publish left
in `public/assets/<hash>/`. Missing theme assets surface as
`AssetPublishException::sourceNotFound` from the publish step, not as a broken
page.

## Verification

This is not a PHP package — there is no composer toolchain here. Check the script
syntax with:

```bash
bash -n install.sh
```

A full run in a temporary directory is the only way to prove the clones, path
repositories and publish step work together.
