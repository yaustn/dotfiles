return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").install({
				"go",
				"python",
				"bash",
				"json",
				"javascript",
				"typescript",
				"tsx",
				"svelte",
				"c",
				"diff",
				"html",
				"scss",
				"css",
				"lua",
				"luadoc",
				"markdown",
				"markdown_inline",
				"regex",
				"query",
				"vim",
				"vimdoc",
				"gdscript",
				"godot_resource",
				"gdshader",
				"yaml",
				"dockerfile",
			})

			vim.treesitter.language.register("tsx", "typescriptreact")

			vim.api.nvim_create_autocmd("FileType", {
				callback = function(args)
					local buf = args.buf
					if not pcall(vim.treesitter.start, buf) then
						return
					end
					vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
}
