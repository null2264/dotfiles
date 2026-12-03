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

  local width = math.floor(vim.o.columns * 0.9)
  local height = math.floor(vim.o.lines * 0.9)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  lazygit_win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    style = "minimal",
    width = width,
    height = height,
    row = row,
    col = col,
    border = "rounded",
  })

  vim.wo[lazygit_win].winhighlight = "NormalFloat:Normal,FloatBorder:FloatBorder"

  vim.keymap.set("t", ":", function()
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)

    local bottom_bar = lines[#lines] or ""
    if bottom_bar:find("Confirm") or bottom_bar:find("Submit") or bottom_bar:find("Execute") then
      return ":"
    end

    for _, line in ipairs(lines) do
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
      if lazygit_win and vim.api.nvim_win_is_valid(lazygit_win) then
        vim.api.nvim_win_close(lazygit_win, true)
        lazygit_win = nil
      end
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end

      -- Check the active buffer after closing Lazygit
      local cur_buf = vim.api.nvim_get_current_buf()
      local is_empty = vim.api.nvim_buf_get_name(cur_buf) == ""
        and vim.api.nvim_buf_line_count(cur_buf) == 1
        and vim.api.nvim_buf_get_lines(cur_buf, 0, 1, false)[1] == ""
        and not vim.bo[cur_buf].modified

      if is_empty and #vim.api.nvim_list_wins() == 1 then
        vim.cmd("qa!")
      end
    end,
  })

  vim.cmd("startinsert")
end

--[[
This require lazygit configuration:

```
os:
  editPreset: ""
  edit: '[ -z "$NVIM" ] && (nvim -- {{filename}}) || nvim --server "$NVIM" --remote-expr "v:lua.close_lazygit_and_edit(''{{filename}}'', '''')"'
  editAtLine: '[ -z "$NVIM" ] && (nvim +{{line}} -- {{filename}}) || nvim --server "$NVIM" --remote-expr "v:lua.close_lazygit_and_edit(''{{filename}}'', ''{{line}}'')"'
```
]]--
_G.close_lazygit_and_edit = function(file, line)
  if lazygit_win and vim.api.nvim_win_is_valid(lazygit_win) then
    vim.api.nvim_win_close(lazygit_win, true)
    lazygit_win = nil
  end
  vim.cmd("edit " .. vim.fn.fnameescape(file))
  vim.cmd("filetype detect")
  vim.cmd("doautocmd BufReadPost")
  if line and line ~= "" then
    vim.cmd(tostring(line))
  end
end

vim.api.nvim_create_user_command("Lazygit", open_lazygit, {
  desc = "Open Lazygit in a floating window",
})
vim.keymap.set("n", "<leader>gg", open_lazygit, { desc = "Open Lazygit" })
