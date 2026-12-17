return {
	"folke/noice.nvim",
	event = "VeryLazy",
	dependencies = {
		"MunifTanjim/nui.nvim",
		"rcarriga/nvim-notify",
	},
	config = function()
		require("notify").setup({
			background_colour = "#000000",
			top_down = false,
			position = "bottom_right",
		})
		require("noice").setup({
			-- 通知をすべて右下に統一（snacks ではなく nvim-notify のみ使用）
			views = {
				notify = {
					backend = "notify",
				},
			},

			cmdline = {
				-- `:` コマンドラインのみ中央に表示する（`/` `?` 検索は bottom_search プリセットで下部表示のまま）
				format = {
					cmdline = {
						opts = {
							position = {
								row = "50%",
								col = "50%",
							},
						},
					},
				},
			},
			lsp = {
				-- override markdown rendering so that **cmp** and other plugins use **Treesitter**
				override = {
					["vim.lsp.util.convert_input_to_markdown_lines"] = true,
					["vim.lsp.util.stylize_markdown"] = true,
					["cmp.entry.get_documentation"] = true, -- requires hrsh7th/nvim-cmp
				},
			},
			-- you can enable a preset for easier configuration
			presets = {
				bottom_search = true, -- use a classic bottom cmdline for search
				command_palette = false, -- position the cmdline and popupmenu together
				long_message_to_split = true, -- long messages will be sent to a split
				inc_rename = false, -- enables an input dialog for inc-rename.nvim
				lsp_doc_border = false, -- add a border to hover docs and signature help
			},
		})

		vim.keymap.set("n", "<leader>nf", function()
			Snacks.picker("noice", {
				focus = "list",
				win = { list = { keys = { ["y"] = "confirm" } } },
				-- 一覧の1行目ではなく、通知の本文を改行ごとコピーする。
				confirm = function(picker, item)
					if item then
						vim.fn.setreg("+", item.message:content(), "v")
						picker:close()
					end
				end,
			})
		end, { desc = "Find in notification history" })

		vim.keymap.set("n", "<leader>nn", function()
			local filter = require("noice.config").options.commands.history.filter
			local messages = require("noice.message.manager").get(filter, { history = true, sort = true, count = 1 })
			if messages[1] then
				vim.fn.setreg("+", messages[1]:content(), "v")
			end
		end, { desc = "Copy newest notification/message" })
	end,
}
