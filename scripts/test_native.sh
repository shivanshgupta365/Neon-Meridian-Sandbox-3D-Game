#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT_DIR="$ROOT_DIR/godot"

run_checked() {
	log_file=$(mktemp)
	if ! godot "$@" >"$log_file" 2>&1; then
		cat "$log_file"
		rm -f "$log_file"
		exit 1
	fi
	cat "$log_file"
	if grep -En "ERROR:|SCRIPT ERROR|Invalid call|WARNING:" "$log_file"; then
		rm -f "$log_file"
		exit 1
	fi
	rm -f "$log_file"
}

run_checked --headless --path "$PROJECT_DIR" --editor --quit
run_checked --headless --path "$PROJECT_DIR" --quit-after 180
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_direction.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_pedestrian_facing.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_pedestrian_tiers.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_runtime_controls.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_control_bindings.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_camera_map_behaviors.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_day_night_modes.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_map_geometry.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_traffic_system.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_district_activation.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_city_activation.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_city_travel_interiors.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_vehicle_interaction_registry.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_vehicle_fleet_airport.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_flight_cities.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_vehicle_tuning.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_vehicle_impacts.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_benchmark_gate.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_vertical_slice.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_mission_unique_hostiles.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_mission_checkpoint_recovery.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_save_driving_state.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_sandbox_systems.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_render_quality_modes.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_district_asset_cache.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_district_detail_budget.gd
run_checked --headless --path "$PROJECT_DIR" --script res://tests/test_wanted_visibility.gd

printf '%s\n' 'NATIVE_SUITE_PASS'
