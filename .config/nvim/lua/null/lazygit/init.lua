-- LazyGIT Integration

local lazygit_win = nil

local function open_lazygit()
  if lazygit_win and vim.api.nvim_win_is_valid(lazygit_win) then
    vim.api.nvim_set_current_win(lazygit_win)
    vim.cmd("startinsert")
    return
  end

  local git_dir = vim.fs.find(".git", { upward = true, path = vim.fn.getcwd() })[1]
  if not git_dir then
    vim.notify("Not in a Git repository", vim.log.levels.WARN)
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"

  --#region Make it fullscreen if lazygit is launched from cli
  local is_cli_launch = vim.fn.argc() == 0
    and vim.api.nvim_buf_get_name(0) == ""
    and vim.fn.line("$") == 1
    and vim.fn.getline(1) == ""
    and #vim.api.nvim_list_wins() == 1

  local width = is_cli_launch and vim.o.columns or math.floor(vim.o.columns * 0.9)
  local height = is_cli_launch and (vim.o.lines - vim.o.cmdheight) or math.floor(vim.o.lines * 0.9)
  local row = is_cli_launch and 0 or math.floor((vim.o.lines - height) / 2)
  local col = is_cli_launch and 0 or math.floor((vim.o.columns - width) / 2)
  --#endregion

  lazygit_win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = is_cli_launch and "none" or "rounded",
  })

  vim.wo[lazygit_win].winhighlight = "NormalFloat:Normal,FloatBorder:FloatBorder"

  vim.keymap.set("t", ":", function()
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)

    local bottom_bar = lines[#lines] or ""
    if bottom_bar:find("Confirm") or bottom_bar:find("Submit") then
      return ":"
    end

    for _, line in ipairs(lines) do
      -- When Lazygit's commit box (or any text input popup) is open, send literal ":"
      if line:find("Commit message") or line:find("Commit summary") or line:find("New branch name") then
        return ":"
      end
    end

    return [[<C-\><C-n>:]]
  end, { buffer = buf, expr = true, desc = "Smart : (literal in Lazygit textboxes)" })

  vim.api.nvim_create_autocmd("CmdlineLeave", {
    buffer = buf,
    callback = function()
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_get_current_buf() == buf then
          vim.cmd("startinsert")
        end
      end)
    end,
  })

  vim.fn.termopen("lazygit", {
    on_exit = function()
      if is_cli_launch then
        -- Exit Neovim completely when launched via `nvim +Lazygit`
        vim.cmd("qa!")
      else
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, true)
        end
        if vim.api.nvim_buf_is_valid(buf) then
          vim.api.nvim_buf_delete(buf, { force = true })
        end
      end
    end,
  })

  vim.cmd("startinsert")
end

vim.api.nvim_create_user_command("Lazygit", open_lazygit, {
  desc = "Open Lazygit in a floating window",
})
vim.keymap.set("n", "<leader>gg", open_lazygit, { desc = "Open Lazygit" })
