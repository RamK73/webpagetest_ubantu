# WebPageTest

This is the official repository for the performance-testing code that runs at [webpagetest.org](https://www.webpagetest.org).

- 🥡 [Install your own instance](https://docs.webpagetest.org/private-instances/)
- 📕 [Documentation](https://github.com/catchpoint/WebPageTest.docs)
- 🌐 [Cross-platform browser agent](https://github.com/catchpoint/WebPageTest.agent)
- 💤 [REST API](https://docs.webpagetest.org/api/) examples:
  - 🐘 [`/bulktest`](/bulktest/): A PHP command-line tool that can submit a bulk set of tests, gather the results, and aggregate analyses.
  - 🐍 [`/batchtool`](/batchtool/): A Python tool that can submit a bulk set of tests and gather the results.

## Troubleshooting private instances

If your instance runs, but you’re having issues configuring agents, navigate to `http://{your_instance’s_ip}/install` to [check for a valid configuration](https://docs.webpagetest.org/private-instances/#web-server-install).

## Testing

WebPageTest uses [PHPUnit](https://phpunit.de) for unit tests. To set up and run the unit tests:

1. Install [Composer](https://getcomposer.org)
2. Install [apcu](https://www.php.net/manual/en/book.apcu.php)
3. Add the line `apc.enable_cli='on'` to your php.ini
4. Run `composer install`
5. Run `composer test`

## Contributing

There are separate lines of development under different licenses (pull requests accepted to either):

- The `master` branch where most active development occurs has the [Polyform Shield 1.0.0 license](LICENSE.md)
- The `apache` branch has the more permissive [Apache 2.0 license](https://opensource.org/licenses/Apache-2.0)

### Code style

WebPageTest uses PSR12 coding conventions for PHP linting and formatting.
For JavaScript and CSS formatting we use Prettier with its default configuration.
Additionally we use Stylelint for CSS linting.

Before you send a pull request please make sure to run: `composer lint && composer format`.

Alternatively you can run

 - `composer lint:php && composer format:php` if you only touched PHP code, or
 - `composer lint:css && composer format:prettier` if you only touched CSS or JavaScript code

### VSCode integration

If you use VSCode you might find it helpful to install Prettier and PHP Intelephence plugins and use these in your "settings.json":

```
{
  "[php]": {
    "editor.tabSize": 4
  },

  // uncomment to reformat on every file save
  //"editor.formatOnSave": true,

  "phpcs.standard": "PSR12",

  "files.trimTrailingWhitespace": true,

  "files.eol": "\n",

  "files.associations": {
    "*.inc": "php"
  }
}
```
## Local Development with Podman

This project supports local development using Podman on both Windows and Ubuntu/Linux.

### Ubuntu/Linux

For Ubuntu and other Linux distributions, use the bash scripts in the `ubuntu/` directory.

#### Prerequisites

- [Podman](https://podman.io/get-started) installed:
  ```bash
  sudo apt update && sudo apt install -y podman
  ```
- Python 3 and curl (usually pre-installed)

#### Quick Start

1. Navigate to the project root.
2. Run the launcher script:
   ```bash
   ./ubuntu/run-webpagetest.sh
   ```
3. Once the setup is complete, access the UI at: **http://localhost:4000**

#### Managing the Environment

The project includes bash functions for easy management:

- **Check Status**: `get_wpt_status`
- **Stop Server**: `stop_wpt_server`
- **Submit Test**: `submit_wpt_test "https://example.com"`

For more details, see [`ubuntu/README.md`](ubuntu/README.md).

### Windows

For Windows, use the PowerShell module and scripts in the `powershell/` directory.

#### Prerequisites

- [Podman for Windows](https://podman.io/get-started) installed and initialized.
- PowerShell 5.1 or later.

#### Quick Start

1. Open PowerShell and navigate to the project root.
2. Run the launcher script:
   ```powershell
   ./powershell/Run-WebPageTest.ps1
   ```
3. Once the setup is complete, access the UI at: **http://localhost:4000**

#### Managing the Environment

The project includes a PowerShell module `WptManager.psm1` for easy management:

- **Check Status**: `Get-WptStatus`
- **Stop Server**: `Stop-WptServer`
- **Submit Test**: `Submit-WptTest -Url http://example.com`

### Configuration

The local configuration files are located in `docker/local/wptconfig/`. The environments maps these files directly into the containers for persistent settings:
- `locations.ini`: Defines test locations and browsers.
- `settings.ini`: Main server settings.
- `connectivity.ini`: Network speed profiles.
