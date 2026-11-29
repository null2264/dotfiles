local map = require("null.util").map

require("null.util").lazy_file()

return {
    {
        "mason-org/mason.nvim",
        lazy = true,
        opts = {},
    },
    {
        "mason-org/mason-lspconfig.nvim",
        event = { "LazyFile" },
        dependencies = {
            "mason-org/mason.nvim",
            "neovim/nvim-lspconfig",
        },
        opts = {
            ensure_installed = {
                "ast_grep",

                -- >> Kotlin
                -- "kotlin_language_server",
                "kotlin_lsp",
                -- << Kotlin

                -- >> Python
                -- "basedpyright",
                "ruff",
                "ty",
                -- << Python

                -- >> Jinja
                "jinja_lsp",
                -- << Jinja

                -- >> Lua
                "emmylua_ls",
                "luau_lsp",
                -- << Lua

                -- >> go
                "gopls",
                -- << go
            },
            automatic_enable = {
                exclude = {
                    "stylua",
                    "luau_lsp",  -- Already handled by "lopi-py/luau-lsp.nvim"
                    "emmylua_ls",
                    "kotlin_lsp",  -- Memleak when opening new file via Oil or Neotree
                },
            }
        },
    },
    {
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        lazy = true,
        dependencies = {
            "mason-org/mason.nvim",
        },
        opts = {
            ensure_installed = {
                -- >> Lua(u)
                "stylua",
                "selene",
                -- << Lua(u)
            },
        },
        config = function(_, opts)
            require("mason-tool-installer").setup(opts)
        end,
    },
    {
        "lopi-py/luau-lsp.nvim",
        lazy = true,
        dependencies = {
            "nvim-lua/plenary.nvim",
            "mason-org/mason.nvim",
        },
    },
    {
        "neovim/nvim-lspconfig",
        lazy = true,
        dependencies = {
            "lopi-py/luau-lsp.nvim",
        },
        opts = function()
            return {
                diagnostics = {
                    underline = true,
                    update_in_insert = false,
                    virtual_lines = true,
                    -- virtual_text = {
                    --     spacing = 4,
                    --     source = "if_many",
                    --     prefix = "•",
                    -- },
                    severity_sort = true,
                    signs = {
                        text = {
                            [vim.diagnostic.severity.ERROR] = " ",
                            [vim.diagnostic.severity.WARN] = " ",
                            [vim.diagnostic.severity.HINT] = " ",
                            [vim.diagnostic.severity.INFO] = " ",
                        },
                    },
                },
                capabilities = {
                    workspace = {
                        didChangeWatchedFiles = {
                            dynamicRegistration = true,
                        },
                    },
                    textDocument = {
                        diagnostic = vim.NIL,  -- I don't know why, but I need to set this to vim.NIL otherwise diagnostic would show up
                    },
                },
            }
        end,
        config = function(_, opts)
            vim.diagnostic.config(vim.deepcopy(opts.diagnostics))
            local on_attach = function(client, bufnr)
                map("n", "<Space><CR>", require("null.lsp-diagnostics").line_diagnostics, { buffer = bufnr })
            end

            -- Setup lspconfig
            local has_cmp, cmp_nvim_lsp = pcall(require, "cmp_nvim_lsp")
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            capabilities = vim.tbl_deep_extend(
                "force",
                capabilities,
                has_cmp and cmp_nvim_lsp.default_capabilities() or {},
                opts.capabilities or {}
            )
            -- NOTE: If the LSP is installed through Mason, vim.lsp.enable(...) is not needed since they're enabled automatically.

            --#region Python
            vim.lsp.config["ruff"] = {
                capabilities = capabilities,
                init_options = {
                    settings = {
                        configuration = {
                            lint = {
                                ignore = { "E701", "E702" },
                                preview = true,
                            },
                            format = {
                                ["quote-style"] = "double"
                            }
                        }
                    }
                }
            }
            vim.lsp.config["ty"] = {
                capabilities = capabilities,
            }
            -- vim.lsp.config["basedpyright"] = {
            --     capabilities = capabilities,
            --     settings = {
            --         basedpyright = {
            --             analysis = {
            --                 diagnosticSeverityOverrides = {
            --                   reportWildcardImportFromLibrary = "none",
            --                   reportUnusedImport = "information",
            --                   reportUnusedClass = "information",
            --                   reportUnusedFunction = "information",
            --                   reportOptionalMemberAccess = "none",
            --                   reportUnknownVariableType = "none",
            --                   reportUnusedCallResult = "none",
            --                 },
            --             },
            --         },
            --     },
            -- }
            -- vim.lsp.enable("basedpyright")
            --#endregion
            --#region Lua(U)
            vim.lsp.config["emmylua_ls"] = {
                capabilities = capabilities,
                root_markers = {
                    ".luarc.json",
                    "luarc.json",
                    ".git",
                    "lazy-lock.json",
                    ".emmyrc.json",
                },
                settings = {
                    workspace = {
                        library = vim.api.nvim_get_runtime_file("lua/*.lua", true),
                    },
                    Lua = {
                        runtime = {
                            version = 'LuaJIT',
                        },
                    },
                },
            }
            -- "require("luau-lsp").setup(...)" already handle vim.lsp.enable(...), so it's no longer needed
            vim.lsp.config("luau-lsp", {
                capabilities = capabilities,
                on_attach = on_attach,
                settings = {
                    -- https://github.com/folke/neoconf.nvim/blob/main/schemas/luau_lsp.json
                    ["luau-lsp"] = {
                        completion = {
                            imports = {
                                enabled = true,     -- enable auto imports
                            },
                        },
                    },
                },
            })
            local function rojo_project()
                return vim.fs.root(0, function(name)
                    return name:match ".+%.project%.json$"
                end)
            end

            require("luau-lsp").setup {
                platform = {
                    type = rojo_project() and "roblox" or "standard",
                },
                types = {
                    roblox_security_level = "PluginSecurity",
                },
                sourcemap = {
                    enabled = true,
                    autogenerate = true, -- automatic generation when the server is attached
                    rojo_project_file = "default.project.json",
                    sourcemap_file = "sourcemap.json",
                },
                plugin = {
                    -- REF: https://create.roblox.com/store/asset/10913122509/Luau-Language-Server-Companion
                    enabled = true,
                    port = 3667,
                },
            }
            --#endregion
            --#region Rust
            vim.lsp.config["rust_analyzer"] = {
                capabilities = capabilities,
                settings = {
                    ["rust-analyzer"] = {
                        assist = {
                            importGranularity = "module",
                            importPrefix = "by_self",
                        },
                        cargo = {
                            loadOutDirsFromCheck = true
                        },
                        procMacro = {
                            enable = true
                        },
                    }
                },
            }
            --#endregion

            vim.lsp.config["kotlin-lsp"] = {
                capabilities = capabilities,
                -- cmd = { "kotlin-lsp", "--stdio" },
                -- cmd = vim.lsp.rpc.connect('127.0.0.1', tonumber(9999)),
                -- single_file_support = false,
                filetypes = { "kotlin" },
                root_markers = {
                    "settings.gradle",
                    "settings.gradle.kts",
                    "pom.xml",
                    "build.gradle",
                    "build.gradle.kts",
                    "workspace.json",
                    ".git",
                },
            }
            -- vim.lsp.enable("kotlin-lsp")

            vim.lsp.config["gopls"] = {
                capabilities = capabilities,
                settings = {
                    gopls = {
                        analyses = {
                            unusedparams = true,
                        },
                        staticcheck = true,
                        gofumpt = true,
                    },
                },
            }
            -- vim.lsp.enable("gopls")
            --#region Custom LSP (not handled by mason)
            --#endregion
        end,
    },
    {
        "mfussenegger/nvim-lint",
        event = { "LazyFile" },
        dependencies = {
            "mason-org/mason.nvim",
        },
        opts = function()
            return {
                ignored = {},
            }
        end,
        config = function(_, _opts)
            require("lint").linters_by_ft = {
                bash = {
                    "shellcheck",
                },
                cmake = {
                    "cmakelint",
                },
            }
            vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave", "TextChanged" }, {
                callback = function(E)
                    if E.event == "TextChanged" then
                        return
                    end
                    require("lint").try_lint()
                    -- FIXME: If filename in opts.ignored:
                    -- vim.diagnostic.disable()
                end,
            })
            local autoformat_group = vim.api.nvim_create_augroup("Auto format", { clear = true })
            vim.api.nvim_create_autocmd({ "BufWritePost" }, {
                pattern = { "*.luau" },
                desc = "Auto-format Luau files after saving",
                callback = function()
                    local fileName = vim.api.nvim_buf_get_name(0)
                    vim.cmd(":silent !stylua " .. fileName)
                end,
                group = autoformat_group,
            })
        end,
    },
    {
        "hrsh7th/nvim-cmp",
        event = { "LazyFile" },
        dependencies = {
            "neovim/nvim-lspconfig",
            "hrsh7th/cmp-nvim-lsp",
            "hrsh7th/cmp-buffer",
            "hrsh7th/cmp-path",
            "hrsh7th/cmp-cmdline",
        },
        config = function(_, _opts)
            -- From vimrc, may need clean up
            require("null.snippet").register_cmp_source()
            local cmp = require("cmp")

            -- local has_words_before = function()
            --     local line, col = unpack(vim.api.nvim_win_get_cursor(0))
            --     return col ~= 0 and vim.api.nvim_buf_get_lines(0, (line or 0) - 1, line, true)[1]:sub(col, col):match("%s") == nil
            -- end

            cmp.setup({
                auto_brackets = { "python" },
                snippet = {
                    -- REQUIRED - you must specify a snippet engine
                    expand = function(args)
                        vim.snippet.expand(args.body) -- For vanilla nvim
                        -- vim.fn["vsnip#anonymous"](args.body) -- For `vsnip` users.
                        -- require("luasnip").lsp_expand(args.body) -- For `luasnip` users.
                        -- require("snippy").expand_snippet(args.body) -- For `snippy` users.
                        -- vim.fn["UltiSnips#Anon"](args.body) -- For `ultisnips` users.
                    end,
                },
                window = {
                    completion = cmp.config.window.bordered(),
                    -- documentation = cmp.config.window.bordered(),
                },
                -- NOTE: fallback function (or the first parameter inside `cmp.mapping(function(fallback) ...)`) sends a already mapped key.
                mapping = cmp.mapping.preset.insert({
                    ["<C-b>"] = cmp.mapping.scroll_docs(-4),
                    ["<C-f>"] = cmp.mapping.scroll_docs(4),
                    ["<A-Space>"] = cmp.mapping.complete(), -- Alt instead of Ctrl because Ctrl+Space is used by IME to switch between input method
                    ["\u{00A0}"] = cmp.mapping.complete(), -- UK Keyboard sends 'Non-Breaking Space' when you press AltGr+Space
                    ["<C-e>"] = cmp.mapping.abort(),
                    ["<CR>"] = cmp.mapping(function(fallback)
                        if cmp.visible() and not cmp.confirm() then
                            cmp.abort()
                        else
                            fallback()
                        end
                    end, { "i", "s" }),
                    ["<Tab>"] = cmp.mapping(function(fallback)
                        if cmp.visible() then
                            cmp.select_next_item()
                            -- elseif has_words_before() then
                            --   cmp.complete()
                        else
                            fallback()
                        end
                    end, { "i", "s" }),
                    ["<S-Tab>"] = cmp.mapping(function()
                        if cmp.visible() then
                            cmp.select_prev_item()
                        end
                    end, { "i", "s" }),
                }),
                sources = cmp.config.sources({
                    { name = "nvim_lsp" },
                    { name = "null" },
                    -- { name = "vsnip" }, -- For vsnip users.
                    -- { name = "luasnip" }, -- For luasnip users.
                    -- { name = "ultisnips" }, -- For ultisnips users.
                    -- { name = "snippy" }, -- For snippy users.
                }, {
                    { name = "buffer" },
                })
            })

            -- Set configuration for specific filetype.
            cmp.setup.filetype("gitcommit", {
                sources = cmp.config.sources({
                    { name = "cmp_git" }, -- You can specify the `cmp_git` source if you were installed it.
                }, {
                    { name = "buffer" },
                })
            })

            -- Use buffer source for `/` (if you enabled `native_menu`, this won"t work anymore).
            cmp.setup.cmdline("/", {
                mapping = cmp.mapping.preset.cmdline(),
                sources = {
                    { name = "buffer" }
                }
            })

            -- Use cmdline & path source for ":" (if you enabled `native_menu`, this won"t work anymore).
            cmp.setup.cmdline(":", {
                mapping = cmp.mapping.preset.cmdline(),
                sources = cmp.config.sources({
                    { name = "path" }
                }, {
                    { name = "cmdline" }
                })
            })
        end,
    },
}
