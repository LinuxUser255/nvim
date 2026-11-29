return {
    {
        "neovim/nvim-lspconfig",
        dependencies = {
            "williamboman/mason.nvim",
            "williamboman/mason-lspconfig.nvim",
            "j-hui/fidget.nvim",
            "folke/neodev.nvim",
        },
        config = function()
            require("mason").setup({
                ui = {
                    icons = {
                        package_installed = "✓",
                        package_pending = "➜",
                        package_uninstalled = "✗",
                    },
                },
            })

            require("mason-lspconfig").setup({
                ensure_installed = {
                    "lua_ls",
                    "rust_analyzer", -- Rust language server
                    "pyright",  -- Python language server
                    "clangd",   -- Clangd-based C/C++ language server
                    "bashls",   -- Bash language server
                    "gopls",    -- Go language server
                },
                automatic_installation = true,
            })

            require("mason-registry").refresh(function()
                -- Install additional tools for development
                local mr = require("mason-registry")
                local packages = {
                    "clangd",       -- Include this
                    "codelldb",     -- LLDB-based debugger
                    "cpptools",     -- C/C++ tools (includes cppdbg)
                    "gopls",        -- Go language server
                    "delve",        -- Go debugger
                    "eslint-lsp",   -- ESLint language server
                    "prettier",     -- Code formatter for JS/TS
                }

                for _, pkg_name in ipairs(packages) do
                    local pkg = mr.get_package(pkg_name)
                    if not pkg:is_installed() then
                        pkg:install()
                    end
                end
            end)

            local lspconfig = require("lspconfig")

            -- Enhanced on_attach function with better inlay hint handling
            local function on_attach(client, bufnr)
                -- Enable inlay hints if supported, with error handling
                -- if client.server_capabilities.inlayHintProvider then
                --     local ok, _ = pcall(function()
                --         vim.lsp.inlay_hint.enable(bufnr, true)
                --     end)
                --     if not ok then
                --         vim.notify("Failed to enable inlay hints for " .. client.name, vim.log.levels.WARN)
                --     end
                -- end
            end
            
            -- Lua LSP configuration
            lspconfig.lua_ls.setup({
                settings = {
                    Lua = {
                        runtime = { version = "Lua 5.1" },
                        diagnostics = {
                            globals = { "bit", "vim", "it", "describe", "before_each", "after_each" },
                        },
                    },
                },
                on_attach = on_attach,
            })

            -- Rust LSP configuration (rust-analyzer)
            lspconfig.rust_analyzer.setup({
                settings = {
                    ["rust-analyzer"] = {
                        checkOnSave = {
                            enable = true,
                            command = "clippy",
                            extraArgs = {"--all", "--all-features"}
                        },
                        cargo = {
                            allFeatures = true,
                            loadOutDirsFromCheck = true,
                        },
                        procMacro = {
                            enable = true,
                        },
                        diagnostics = {
                            enable = true,
                            experimental = {
                                enable = true,
                            },
                        },
                        inlayHints = {
                            enable = true,
                            chainingHints = { enable = true },
                            parameterHints = { enable = true },
                            typeHints = { enable = true },
                            maxLength = 25,
                        },
                        completion = {
                            autoimport = {
                                enable = true,
                            },
                            postfix = {
                                enable = true,
                            },
                        },
                        imports = {
                            granularity = {
                                group = "module",
                            },
                            prefix = "self",
                        },
                    },
                },
                capabilities = require('cmp_nvim_lsp').default_capabilities(),
                on_attach = on_attach,
            })

            -- Python LSP configuration (pyright)
            lspconfig.pyright.setup({
                settings = {
                    python = {
                        analysis = {
                            typeCheckingMode = "basic",
                            autoSearchPaths = true,
                            useLibraryCodeForTypes = true,
                            diagnosticMode = "workspace",
                        },
                        pythonPath = vim.fn.exepath("python3"),  -- Use Python 3
                    },
                },
                on_attach = on_attach,
            })

            -- C/C++ LSP configuration (clangd)
            lspconfig.clangd.setup({
                cmd = {
                    "clangd",
                    "--background-index",
                    "--suggest-missing-includes",
                    "--clang-tidy",
                    "--header-insertion=iwyu",
                },
                filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
                root_dir = require("lspconfig.util").root_pattern(
                    "compile_commands.json",
                    "compile_flags.txt",
                    ".git"
                ),
                init_options = {
                    compilationDatabasePath = "build",
                },
                on_attach = on_attach,
            })

            -- Go LSP configuration (gopls)
            lspconfig.gopls.setup({
                cmd = {"gopls", "serve"},
                filetypes = {"go", "gomod", "gowork", "gotmpl"},
                root_dir = require("lspconfig.util").root_pattern("go.work", "go.mod", ".git"),
                settings = {
                    gopls = {
                        analyses = {
                            unusedparams = true,
                            shadow = true,
                        },
                        staticcheck = true,
                        gofumpt = true,
                        usePlaceholders = true,
                        completeUnimported = true,
                        matcher = "fuzzy",
                        hints = {
                            assignVariableTypes = true,
                            compositeLiteralFields = true,
                            compositeLiteralTypes = true,
                            constantValues = true,
                            functionTypeParameters = true,
                            parameterNames = true,
                            rangeVariableTypes = true,
                        },
                    },
                },
                on_attach = on_attach,
            })

            -- Set up keybindings for LSP functionality
            vim.api.nvim_create_autocmd('LspAttach', {
                group = vim.api.nvim_create_augroup('UserLspConfig', {}),
                callback = function(ev)
                    -- Enable completion triggered by <c-x><c-o>
                    vim.bo[ev.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'

                    -- Buffer local mappings.
                    local opts = { buffer = ev.buf }
                    vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
                    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
                    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
                    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
                    vim.keymap.set('n', '<C-k>', vim.lsp.buf.signature_help, opts)
                    vim.keymap.set('n', '<leader>wa', vim.lsp.buf.add_workspace_folder, opts)
                    vim.keymap.set('n', '<leader>wr', vim.lsp.buf.remove_workspace_folder, opts)
                    vim.keymap.set('n', '<leader>wl', function()
                        print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
                    end, opts)
                    vim.keymap.set('n', '<leader>D', vim.lsp.buf.type_definition, opts)
                    vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename, opts)
                    vim.keymap.set({ 'n', 'v' }, '<leader>ca', vim.lsp.buf.code_action, opts)
                    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)

                    -- Add keymap to toggle inlay hints
                    -- vim.keymap.set('n', '<leader>ih', function()
                    --     vim.lsp.inlay_hint.enable(0, not vim.lsp.inlay_hint.is_enabled(0))
                    -- end, opts)
                end,
            })
        end,
    },
    -- nvim-cmp spec moved to plugins/nvim-cmp.lua (single source of truth)
}
