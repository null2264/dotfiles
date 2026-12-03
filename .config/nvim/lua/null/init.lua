-- vim_uni
require("null.config")
-- vim_plug
require("null.plug")
-- vim_nix
require("null.nix")  -- n*x specific stuff

if vim.fn.executable("lazygit") == 1 then
    require("null.lazygit")
end
