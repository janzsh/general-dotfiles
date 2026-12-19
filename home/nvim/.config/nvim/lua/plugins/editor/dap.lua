-- Depurador. La UI se abre y cierra sola con la sesión. Los adaptadores de cada
-- lenguaje viven en lua/plugins/lang/: unos con su plugin propio (nvim-dap-go,
-- nvim-dap-python) y otros por `opts.adapters` / `opts.configurations`
-- (filetype = lista), que se registran aquí (js-debug para TypeScript).
return {
  "mfussenegger/nvim-dap",
  dependencies = {
    { "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" }, opts = {} },
    { "theHamsta/nvim-dap-virtual-text", opts = {} },
  },
  keys = {
    { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Breakpoint" },
    { "<leader>ds", function() require("dap").new() end, desc = "Nueva sesión" },
    { "<leader>dc", function() require("dap").continue() end, desc = "Continuar" },
    { "<leader>do", function() require("dap").step_over() end, desc = "Step over" },
    { "<leader>di", function() require("dap").step_into() end, desc = "Step into" },
    { "<leader>dO", function() require("dap").step_out() end, desc = "Step out" },
    { "<leader>dt", function() require("dap").terminate() end, desc = "Terminar" },
    { "<leader>du", function() require("dapui").toggle() end, desc = "Alternar UI" },
  },
  opts = { adapters = {}, configurations = {} },
  config = function(_, opts)
    local dap, dapui = require("dap"), require("dapui")
    for name, adapter in pairs(opts.adapters) do
      dap.adapters[name] = adapter
    end
    for ft, configs in pairs(opts.configurations) do
      dap.configurations[ft] = configs
    end

    dap.listeners.before.attach.dapui_config = dapui.open
    dap.listeners.before.launch.dapui_config = dapui.open
    dap.listeners.before.event_terminated.dapui_config = dapui.close
    dap.listeners.before.event_exited.dapui_config = dapui.close
  end,
}
