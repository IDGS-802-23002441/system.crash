#!/usr/bin/env bash
# Ejecuta todas las pruebas headless del proyecto.
set -euo pipefail
cd "$(dirname "$0")/.."

for test in smoke flow integration bugs movement_abilities gameplay prologue cutscene world; do
	echo "== $test =="
	godot --headless --path . "res://tests/${test}_test.tscn"
done
