return {
    cmd = { "rust-analyzer" },
    filetypes = { "rust" },
    root_markers = { "Cargo.toml", "Cargo.lock", ".git" },
    settings = {
        ["rust-analyzer"] = {
            check = {
                command = "clippy",
            },
            cargo = {
                allFeatures = true,
            },
            inlayHints = {
                typeHints = { enable = true },
                parameterHints = { enable = true },
                chainingHints = { enable = true },
                closureReturnTypeHints = { enable = true },
            },
        },
    },
    -- Start in detached mode when no project root is found
    before_init = function(params, config)
        local opts = vim.deepcopy(config.settings["rust-analyzer"])
        if not config.root_dir then
            opts.detachedFiles = { vim.api.nvim_buf_get_name(0) }
        end
        params.initializationOptions = opts
    end,
}
