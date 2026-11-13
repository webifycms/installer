# WebifyCMS Installer

Package `webifycms/installer`. A **shell-based** console installer (not PHP) used to
set up a WebifyCMS stack for testing or development.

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

## Notes

- `install.sh` pre-checks prerequisites (`php` 8.4+, `composer`), then clones and
  assembles the stack. There is **no Node toolchain requirement**: the theme ships
  its stylesheets, modules and vendored dependencies as plain files.
- This is not a PHP package — there is no composer toolchain here.
- Changes should target `install.sh` and keep the output format (colored `[INFO]`/
  `[WARN]`/`[ERROR]` helpers).

### The install ends with a publish, not a request

`install_development()` finishes by running `php bin/console assets:publish`, which
copies every asset provider's directory into `public/assets/<hash>/`: the active
theme's `assets/`, each extension's conventional `assets/`, and the app's own.

There is **no build step before it**. The bundler pipeline was removed: Canvas's
`assets/` holds plain CSS, plain ES modules and a vendored Alpine ESM build, and the
kernel renders an import map so `import Alpine from 'alpinejs'` resolves without a
bundler. The old `build_theme_assets` function (`npm install && npm run build`) and
the `node`/`npm` prerequisite checks were deleted with it.

Publishing stays an explicit step: the app's `composer install` does not run it,
because the `post-install-cmd` / `post-update-cmd` hooks were removed — the hook used
to break the very install it was meant to help. Publishing used to happen implicitly
on the first request; it no longer does, so **a deployment that skips
`assets:publish` serves no assets** — the application does zero filesystem work at
bootstrap by design. Missing theme assets surface as
`AssetPublishException::sourceNotFound` from the publish step, not as a broken page.

Known drift: the app's committed `composer.json` requires only `ext-base`, so the
generated `composer.local.json` neither requires `theme-canvas`/`ext-user`/`ext-admin`
nor adds a `../themes/*` path repository. Once the app requires them, this script must
clone/require them the same way it treats `ext-base`.