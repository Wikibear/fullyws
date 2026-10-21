#!/bin/sh
set -eu

image=$1
expected_php=$2

# PHP warnings (including duplicate extension loads) may not fail a process.
output=$(docker run --rm "$image" php -v 2>&1)
printf '%s\n' "$output"
case "$output" in *Warning*|*warning*) exit 1;; esac

docker run --rm "$image" php --ri redis
docker run --rm "$image" php --ri imagick
docker run --rm -e EXPECTED_PHP="$expected_php" "$image" php -r '
    foreach (["redis" => "6.3.0", "imagick" => "3.8.1"] as $name => $version) {
        if (!extension_loaded($name) || phpversion($name) !== $version) {
            fwrite(STDERR, "$name: expected $version, got " . (phpversion($name) ?: "not loaded") . "\n");
            exit(1);
        }
    }
    if (PHP_VERSION !== getenv("EXPECTED_PHP")) {
        fwrite(STDERR, "unexpected PHP version: " . PHP_VERSION . "\n");
        exit(1);
    }
    echo "PHP " . PHP_VERSION . ", redis " . phpversion("redis") . ", imagick " . phpversion("imagick") . "\n";
'
