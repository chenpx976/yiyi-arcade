extends "res://addons/gdUnit4/bin/GdUnitCmdTool.gd"

# Compile the project graph before gdUnit discovers suites. Loading the scene
# during discovery retains script dependencies at shutdown in Godot 4.7.2.
# Keep this basename: gdUnit uses it to locate its command-line arguments.
const MAIN_SCENE := preload("res://scenes/main.tscn")
