-- luacheck's settings for the mods and their tests (`luacheck .`).
std = "luajit"
-- LOVE's table: the engine provides it.
globals = { "love" }
max_line_length = 120
max_cyclomatic_complexity = 25
exclude_files = { ".upstream/**" }
-- The tests are scripts read top to bottom.
files["mods/*/tests/**"] = { max_cyclomatic_complexity = false }
files["tests/**"] = { max_cyclomatic_complexity = false }
files["tools/*.lua"] = { max_cyclomatic_complexity = false }
