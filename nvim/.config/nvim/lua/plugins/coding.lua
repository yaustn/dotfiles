return {
	{
		-- Autoformat
		"stevearc/conform.nvim",
		event = { "BufWritePre" },
		cmd = { "ConformInfo" },
		keys = {
			{
				"<leader>f",
				function()
					require("conform").format({ async = true, lsp_format = "fallback" })
				end,
				mode = "",
				desc = "[F]ormat buffer",
			},
		},
		opts = {
			notify_on_error = false,
			format_on_save = function(bufnr)
				-- Disable "format_on_save lsp_fallback" for languages that don't
				-- have a well standardized coding style. You can add additional
				-- languages here or re-enable it for the disabled ones.
				local disable_filetypes = { c = true, cpp = true }
				if disable_filetypes[vim.bo[bufnr].filetype] then
					return nil
				else
					return {
						timeout_ms = 500,
						lsp_format = "fallback",
					}
				end
			end,
			formatters_by_ft = {
				lua = { "stylua" },
				-- Conform can also run multiple formatters sequentially
				-- python = { "isort", "black" },
				--
				-- You can use 'stop_after_first' to run the first available formatter from the list
				-- javascript = { "prettierd", "prettier", stop_after_first = true },
			},
		},
	},
	{
		"nvim-mini/mini.pairs",
		event = "VeryLazy",
		opts = {
			modes = { insert = true, command = true, terminal = false },
		},
		config = function(_, opts)
			local mini_pairs = require("mini.pairs")
			mini_pairs.setup(opts)

			-- closeopen (used for quotes) delegates to open, so wrapping open covers both.
			-- An odd number of unescaped quotes before the cursor means we are closing a quote,
			-- so insert a single quote instead of a pair.
			local quotes = { ['"'] = true, ["'"] = true, ["`"] = true }
			local open = mini_pairs.open
			mini_pairs.open = function(pair, neigh_pattern)
				local quote = pair:sub(1, 1)
				if not quotes[quote] or vim.fn.mode() ~= "i" then
					return open(pair, neigh_pattern)
				end
				local col = vim.api.nvim_win_get_cursor(0)[2]
				local before = vim.api.nvim_get_current_line():sub(1, col):gsub("\\.", "")
				local _, count = before:gsub(vim.pesc(quote), "")
				if count % 2 == 1 then
					return quote
				end
				return open(pair, neigh_pattern)
			end
		end,
	},
	{
		-- Detect tabstop and shiftwidth automatically
		"NMAC427/guess-indent.nvim",
	},
}
