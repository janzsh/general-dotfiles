-- Java (Spring Boot): nvim-jdtls arranca jdtls (no pasa por lspconfig) con
-- lombok y los bundles de java-debug/java-test (depurar, tests JUnit) y de
-- Spring Boot; spring-boot.nvim levanta el LS de Spring (beans, endpoints,
-- application.yml/properties) solo en proyectos con Spring Boot.
-- jdtls, lombok, java-debug-adapter, java-test y vscode-spring-boot-tools los
-- instala mason (lua/plugins/lsp/mason.lua); spring-boot.nvim los encuentra
-- solo en mason. El JDK de los proyectos es GraalVM ($JAVA_HOME, ver
-- home/environment). Formato: el de jdtls. Opciones de buffer: ftplugin/java.lua.
local packages = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages")

local function jars(pattern) return vim.fn.glob(vim.fs.joinpath(packages, pattern), false, true) end

local function bundles()
  local list = jars("java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar")
  local skip = { ["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true, ["jacocoagent.jar"] = true }
  for _, jar in ipairs(jars("java-test/extension/server/*.jar")) do
    if not skip[vim.fs.basename(jar)] then list[#list + 1] = jar end
  end
  vim.list_extend(list, require("spring_boot").java_extensions())
  return list
end

-- El JDK de $JAVA_HOME como runtime por defecto de los proyectos ("JavaSE-25").
local function runtimes()
  local home = vim.env.JAVA_HOME
  local release = home and vim.fs.joinpath(home, "release")
  if not release or not vim.uv.fs_stat(release) then return {} end
  local major = table.concat(vim.fn.readfile(release), "\n"):match('JAVA_VERSION="(%d+)')
  return major and { { name = "JavaSE-" .. major, path = home, default = true } } or {}
end

local function attach(bufnr)
  -- Wrapper/settings primero para que un multi-módulo no abra un jdtls por módulo.
  local root = vim.fs.root(bufnr, {
    { "mvnw", "gradlew", "settings.gradle", "settings.gradle.kts" },
    ".git",
    { "pom.xml", "build.gradle", "build.gradle.kts" },
  })
  if not root then return end
  local name = vim.fs.basename(root) .. "-" .. vim.fn.sha256(root):sub(1, 8)
  local jdtls = require("jdtls")

  jdtls.start_or_attach({
    name = "jdtls",
    cmd = {
      "jdtls",
      "--jvm-arg=-javaagent:" .. vim.fs.joinpath(packages, "jdtls", "lombok.jar"),
      "-data", vim.fs.joinpath(vim.fn.stdpath("cache"), "jdtls", name),
    },
    root_dir = root,
    capabilities = require("blink.cmp").get_lsp_capabilities(),
    init_options = {
      bundles = bundles(),
      extendedClientCapabilities = jdtls.extendedClientCapabilities,
    },
    settings = {
      java = {
        configuration = { runtimes = runtimes(), updateBuildConfiguration = "interactive" },
        eclipse = { downloadSources = true },
        maven = { downloadSources = true },
        contentProvider = { preferred = "fernflower" }, -- decompila clases sin fuentes
        referencesCodeLens = { enabled = true },
        implementationsCodeLens = { enabled = true },
        inlayHints = { parameterNames = { enabled = "literals" } },
        signatureHelp = { enabled = true },
        completion = {
          favoriteStaticMembers = {
            "org.junit.jupiter.api.Assertions.*",
            "org.assertj.core.api.Assertions.*",
            "org.mockito.Mockito.*",
            "org.mockito.ArgumentMatchers.*",
            "org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*",
            "org.springframework.test.web.servlet.result.MockMvcResultMatchers.*",
          },
        },
      },
    },
  }, { dap = { hotcodereplace = "auto" } }, { bufnr = bufnr })

  local map = function(lhs, rhs, desc, mode)
    vim.keymap.set(mode or "n", lhs, rhs, { buffer = bufnr, desc = desc })
  end
  map("<leader>co", jdtls.organize_imports, "Organizar imports")
  map("<leader>cv", jdtls.extract_variable, "Extraer variable")
  map("<leader>cC", jdtls.extract_constant, "Extraer constante")
  -- En visual hay que salir antes para que '< y '> marquen la selección actual.
  map("<leader>cv", "<Esc><Cmd>lua require('jdtls').extract_variable(true)<CR>", "Extraer variable", "x")
  map("<leader>cC", "<Esc><Cmd>lua require('jdtls').extract_constant(true)<CR>", "Extraer constante", "x")
  map("<leader>cm", "<Esc><Cmd>lua require('jdtls').extract_method(true)<CR>", "Extraer método", "x")
  -- Mismos atajos que neotest, pero con el runner de jdtls (corre bajo nvim-dap).
  map("<leader>Tt", jdtls.test_nearest_method, "Test más cercano")
  map("<leader>Td", jdtls.test_nearest_method, "Depurar test")
  map("<leader>Tf", jdtls.test_class, "Tests de la clase")
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "java", "yaml", "properties", "groovy", "xml" } },
  },
  {
    "mfussenegger/nvim-jdtls",
    ft = "java",
    dependencies = { "JavaHello/spring-boot.nvim", "mfussenegger/nvim-dap", "saghen/blink.cmp" },
    config = function()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("jdtls_attach", {}),
        pattern = "java",
        callback = function(args) attach(args.buf) end,
      })
      attach(vim.api.nvim_get_current_buf()) -- el buffer que disparó la carga
    end,
  },
  {
    "JavaHello/spring-boot.nvim",
    ft = { "java", "yaml", "jproperties" },
    opts = {
      -- Sin ls_path: lo descubre en mason (vscode-spring-boot-tools).
      -- Sin Spring Boot en pom.xml/build.gradle no arranca (ni en yaml sueltos).
      project_filter = function(root) return require("spring_boot.util").has_spring_boot_dependency(root) end,
    },
  },
}
