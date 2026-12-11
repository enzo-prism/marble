#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Exercise the current public build (92) and retained upgrade paths.
if [[ -n "${MIGRATION_BASE_REF:-}" ]]; then
    exec "$ROOT_DIR/scripts/test_previous_release_migration.sh"
fi
for base in 4e3a1b63ad5af5ec29d80e52fa91d732074a38e1 ae6699ac6e218814e835e713d77cc74ac0ed586f 080d83445ef5c91b64da0559b88177b0857a8dc9 80396c19481739184aaca00e5f175512b7a92ded 9e8346f6cad4683991a78fbaf223baaf01e9f068; do
    MIGRATION_BASE_REF="$base" "$ROOT_DIR/scripts/test_previous_release_migration.sh"
done
