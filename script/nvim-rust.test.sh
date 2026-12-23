#!/usr/bin/env bash
# Opens a Rust file in headless Neovim with the real config and fails if
# :messages contains an error or a deprecation warning.
# Needs nvim, cargo and rust-analyzer on PATH. Run with: bash script/nvim-rust.test.sh
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cargo init --quiet --name nvim_rust_test "$tmp/proj"

cat >"$tmp/check.lua" <<'EOF'
-- rustaceanvim calls the LSP client on init, so wait for the server before reading messages.
local attached = vim.wait(60000, function()
  local c = vim.lsp.get_clients({ name = "rust-analyzer" })[1]
  return c ~= nil and c.initialized == true
end, 100)
vim.wait(2000)
local messages = vim.fn.execute("messages")
local bad = not attached and "rust-analyzer did not attach" or nil
for line in messages:gmatch("[^\n]+") do
  if line:match("^Error") or line:match("E%d+:") or line:match("is deprecated") then
    bad = (bad and bad .. "\n" or "") .. line
  end
end
if bad then
  io.stderr:write("FAIL\n" .. messages .. "\n" .. bad .. "\n")
  vim.cmd("cquit 1")
end
print("PASS")
vim.cmd("qall!")
EOF

cd "$tmp/proj"
nvim --headless src/main.rs -c "luafile $tmp/check.lua"
echo
