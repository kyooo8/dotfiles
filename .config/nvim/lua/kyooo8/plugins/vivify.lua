-- browser preview via the `viv` CLI (brew); colors: ~/.config/vivify/
return {
	"jannis-baum/vivify.vim",
	ft = "markdown",
	cmd = "Vivify",
	keys = {
		{ "<leader>v", "<cmd>Vivify<cr>", ft = "markdown", desc = "Markdown: preview in browser (Vivify)" },
	},
}
