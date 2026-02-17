<?php
require_once('common.inc');
require_once('src/Util/SettingsFileReader.php');
use WebPageTest\Util\SettingsFileReader;

header('Content-Type: text/plain');

echo "SETTINGS_PATH: " . SETTINGS_PATH . "\n";
$filename = 'connectivity.ini';
$paths = [
    realpath(SETTINGS_PATH . '/server/' . $filename),
    realpath(SETTINGS_PATH . '/common/' . $filename),
    realpath(SETTINGS_PATH . '/' . $filename),
    realpath(SETTINGS_PATH . '/' . $filename . '.sample'),
];

foreach ($paths as $path) {
    echo "Checking path: $path\n";
    if ($path && file_exists($path)) {
        echo "FOUND! Size: " . filesize($path) . " bytes\n";
        echo "Content preview:\n";
        echo substr(file_get_contents($path), 0, 100) . "...\n";
    } else {
        echo "NOT FOUND\n";
    }
}

$connectivity = SettingsFileReader::ini('connectivity.ini', true, true);
echo "\nParsed connectivity array:\n";
print_r($connectivity);
?>
