-- LazyVim's `lang.java` extra owns the Java stack: it installs jdtls through
-- mason, excludes it from mason-lspconfig's auto-enable, wires up nvim-dap,
-- java-test, and the Java keymaps. This spec only adds environment-aware
-- overrides: JDK runtimes, a JDK 21+ launcher, Lombok, per-project workspace
-- directories, and source/decompiled-source lookups.

local function executable(path)
  return path ~= nil and path ~= "" and vim.fn.executable(path) == 1
end

local function release_major(home)
  local ok, lines = pcall(vim.fn.readfile, home .. "/release")
  if not ok then
    return nil
  end
  for _, line in ipairs(lines) do
    local version = line:match('^JAVA_VERSION="([^"]+)"')
    if version then
      return tonumber(version:match("^1%.(%d+)") or version:match("^(%d+)"))
    end
  end
end

-- Ask mise for the JDK selected for a project. Failures (mise missing, no Java
-- configured or installed, timeout) fall back to the other discovery sources.
local function mise_java_home(root)
  if not root or vim.fn.executable("mise") ~= 1 then
    return nil
  end
  local ok, result = pcall(function()
    return vim.system({ "mise", "where", "java" }, { cwd = root, text = true }):wait(3000)
  end)
  if not ok or result.code ~= 0 then
    return nil
  end
  local home = vim.trim(vim.split(result.stdout or "", "\n")[1] or "")
  return home ~= "" and home or nil
end

-- With a project root, the JDK mise selects for it is listed first so it wins
-- its major version in `java_runtimes`. Returns the homes and that JDK.
local function jdk_homes(root)
  local homes, seen = {}, {}
  local project

  local function add(path)
    if not path or not executable(path .. "/bin/java") then
      return
    end
    local real = vim.uv.fs_realpath(path) or path
    if seen[real] then
      return
    end
    seen[real] = true
    local jdk = { home = real, major = release_major(real) }
    homes[#homes + 1] = jdk
    return jdk
  end

  project = add(mise_java_home(root))
  add(vim.env.JAVA_HOME)
  for _, pattern in ipairs({
    "~/.local/share/mise/installs/java/*",
    "~/.asdf/installs/java/*",
    "~/.sdkman/candidates/java/*",
    "~/.jdks/*",
    "/usr/lib/jvm/*",
    "/usr/java/*",
    "/opt/java/*",
    "~/Library/Java/JavaVirtualMachines/*/Contents/Home",
    "/Library/Java/JavaVirtualMachines/*/Contents/Home",
    "/opt/homebrew/opt/openjdk*/libexec/openjdk.jdk/Contents/Home",
    "/usr/local/opt/openjdk*/libexec/openjdk.jdk/Contents/Home",
  }) do
    for _, path in ipairs(vim.fn.glob(pattern, false, true)) do
      add(path)
    end
  end

  return homes, project
end

local jdks = jdk_homes()

-- eclipse.jdt.ls bundles require Java 21/25. Rank every candidate: prefer exactly
-- 25, then a newer JDK, then exactly 21, then a newer JDK below 25. The project's
-- own JDK is independent and still reaches jdtls through the runtimes setting.
local function jdtls_jdk(homes)
  local function rank(jdk)
    local major = jdk.major
    if not major or major < 21 then
      return nil
    end
    if major == 25 then
      return 4
    elseif major > 25 then
      return 3 + 1 / major
    elseif major == 21 then
      return 2
    end
    return 1 + major / 100
  end

  local best, best_rank
  for _, jdk in ipairs(homes) do
    local r = rank(jdk)
    if r and (not best_rank or r > best_rank) then
      best, best_rank = jdk, r
    end
  end
  return best
end

local launcher = jdtls_jdk(jdks)

local function java_runtimes(homes, preferred)
  local runtimes, seen = {}, {}
  for _, jdk in ipairs(homes) do
    -- Runtime entries must point at a JDK, not a bare JRE.
    if jdk.major and not seen[jdk.major] and executable(jdk.home .. "/bin/javac") then
      seen[jdk.major] = true
      runtimes[#runtimes + 1] = {
        name = "JavaSE-" .. (jdk.major == 8 and "1.8" or jdk.major),
        path = jdk.home,
      }
    end
  end

  table.sort(runtimes, function(a, b)
    return (tonumber(a.name:match("(%d+)$")) or 0) < (tonumber(b.name:match("(%d+)$")) or 0)
  end)

  local default
  local default_home = preferred and preferred.home or launcher and launcher.home
  if default_home then
    for _, runtime in ipairs(runtimes) do
      if runtime.path == default_home then
        default = runtime
        break
      end
    end
  end
  default = default or runtimes[#runtimes]
  if default then
    default.default = true
  end

  return runtimes
end

local function mason_root()
  local root = vim.env.MASON
  if not root or root == "" then
    root = vim.fn.stdpath("data") .. "/mason"
  end
  return root
end

local function mason_file(...)
  local path = mason_root() .. "/" .. table.concat({ ... }, "/")
  return vim.uv.fs_stat(path) and path or nil
end

local function has_arg(cmd, arg)
  for _, value in ipairs(cmd) do
    if value == arg or value:sub(1, #arg) == arg then
      return true
    end
  end
  return false
end

local function attached_root(path)
  local clients = vim.lsp.get_clients({ name = "jdtls" })
  if #clients == 0 then
    return nil
  end

  -- Prefer the project that actually contains the class file.
  if path and path ~= "" then
    local absolute = vim.fn.fnamemodify(path, ":p")
    for _, client in ipairs(clients) do
      local root = client.config.root_dir
      if root and vim.fs.relpath(root, absolute) then
        return root
      end
    end
  end

  -- jdt:// buffers and external jars have no usable path, so reuse whatever
  -- project the user came from.
  local alt = vim.fn.bufnr("#", -1)
  if alt ~= -1 then
    local attached = vim.lsp.get_clients({ name = "jdtls", bufnr = alt })
    if attached[1] then
      return attached[1].config.root_dir
    end
  end

  return clients[1].config.root_dir
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    -- LazyVim's `lang.java` extra already ensures the `java` parser.
    opts = {
      ensure_installed = { "xml" },
    },
  },

  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      local cmd = opts.cmd or {}

      if launcher and not has_arg(cmd, "--java-executable") then
        table.insert(cmd, 2, launcher.home .. "/bin/java")
        table.insert(cmd, 2, "--java-executable")
      end

      -- LazyVim adds a lombok agent unconditionally. Drop it when the jar is
      -- missing so jdtls can still start, then add whichever jar Mason has.
      for i = #cmd, 1, -1 do
        local agent = cmd[i]:match("^%-%-jvm%-arg=%-javaagent:(.+)$")
        if agent and not vim.uv.fs_stat(agent) then
          table.remove(cmd, i)
        end
      end
      if not has_arg(cmd, "--jvm-arg=-javaagent:") then
        local lombok = mason_file("share", "jdtls", "lombok.jar") or mason_file("packages", "jdtls", "lombok.jar")
        if lombok then
          table.insert(cmd, "--jvm-arg=-javaagent:" .. lombok)
        end
      end
      opts.cmd = cmd

      -- Keep same-named projects from different parents in separate JDT workspaces.
      opts.project_name = function(root_dir)
        if not root_dir then
          return nil
        end
        local name = vim.fs.basename(root_dir):gsub("[^%w_.-]", "_")
        return ("%s-%s"):format(name, vim.fn.sha256(root_dir):sub(1, 8))
      end

      opts.jdtls_config_dir = function(project_name)
        return vim.fn.stdpath("cache") .. "/jdtls/" .. project_name .. "/config"
      end

      opts.jdtls_workspace_dir = function(project_name)
        return vim.fn.stdpath("cache") .. "/jdtls/" .. project_name .. "/workspace"
      end

      local root_markers = {
        "mvnw",
        "gradlew",
        "pom.xml",
        "build.gradle",
        "build.gradle.kts",
        "settings.gradle",
        "settings.gradle.kts",
        "build.xml",
        ".project",
        ".classpath",
        ".git",
      }

      opts.root_dir = function(path)
        -- Class files and jdt:// buffers belong to an already running project.
        if path:match("^jdt://") or path:match("%.class$") then
          local root = attached_root(path)
          if root then
            return root
          end
        end
        return vim.fs.root(path, root_markers)
      end

      opts.settings = opts.settings or {}
      opts.settings.java = vim.tbl_deep_extend("force", opts.settings.java or {}, {
        autobuild = { enabled = true },
        configuration = {
          updateBuildConfiguration = "automatic",
          runtimes = java_runtimes(jdks),
        },
        eclipse = { downloadSources = true },
        maven = { downloadSources = true },
        references = { includeDecompiledSources = true },
        import = {
          gradle = { wrapper = { enabled = true } },
          maven = { enabled = true },
        },
        signatureHelp = { enabled = true },
        completion = {
          guessMethodArguments = true,
          importOrder = { "java", "javax", "com", "org" },
        },
        format = {
          enabled = true,
          insertSpaces = true,
          tabSize = 4,
        },
      })

      opts.jdtls = opts.jdtls or {}
      opts.jdtls.init_options = vim.tbl_deep_extend("force", opts.jdtls.init_options or {}, {
        extendedClientCapabilities = require("jdtls.capabilities"),
      })

      local ok, blink = pcall(require, "blink.cmp")
      if ok then
        opts.jdtls.capabilities = blink.get_lsp_capabilities()
      end

      -- LazyVim scans for main classes on LspAttach, before Maven/Gradle import
      -- has finished, so jdtls sometimes reports a missing classpath provider and
      -- no launch configurations are registered. Rescan on ServiceReady instead.
      local dap_main = opts.dap_main
      opts.dap_main = false

      local previous_on_attach = opts.jdtls.on_attach
      opts.jdtls.on_attach = function(client, bufnr)
        if previous_on_attach then
          previous_on_attach(client, bufnr)
        end
        -- nvim-dap's jdtls config provider rediscovers main classes on every
        -- dap.continue() and waits out a 2s timeout when the project import
        -- failed; the ServiceReady scan below registers launch configs instead.
        vim.schedule(function()
          local ok, dap = pcall(require, "dap")
          if ok and dap.providers and dap.providers.configs then
            dap.providers.configs["jdtls"] = nil
          end
          -- nvim-jdtls enriches every config with a main class/JDK/classpath,
          -- which cannot succeed for attach requests when the project import
          -- failed. Attach needs none of it, so skip enrichment for attach only.
          if ok and type(dap.adapters.java) == "function" and not vim.g._java_attach_adapter_patched then
            vim.g._java_attach_adapter_patched = true
            local original = dap.adapters.java
            dap.adapters.java = function(callback, config)
              -- When the Gradle import failed jdtls cannot map frames to files
              -- ("Source missing, cannot jump to frame"); hand java-debug the
              -- module source roots so attach can still resolve sources.
              if config.request == "attach" and not config.sourcePaths then
                local root = vim.fs.root(0, { "settings.gradle", "settings.gradle.kts", "pom.xml", ".git" })
                if root then
                  config.sourcePaths = vim.fn.glob(root .. "/*/src/*/java", false, true)
                end
              end
              original(function(adapter)
                if config.request == "attach" then
                  adapter.enrich_config = nil
                end
                callback(adapter)
              end, config)
            end
          end
        end)

        if client._java_dap_main then
          return
        end
        client._java_dap_main = true

        local status = client.handlers["language/status"]
        client.handlers["language/status"] = function(err, result, ctx)
          if status then
            status(err, result, ctx)
          end
          if not (result and result.type == "ServiceReady") then
            return
          end

          vim.schedule(function()
            if not (opts.dap and dap_main ~= false) then
              return
            end
            local have_registry, registry = pcall(require, "mason-registry")
            if not (have_registry and registry.is_installed("java-debug-adapter")) then
              return
            end

            local live = vim.lsp.get_client_by_id(client.id)
            if not live then
              return
            end
            local target = vim.api.nvim_buf_is_valid(bufnr) and bufnr or next(live.attached_buffers or {})
            if not target or not vim.api.nvim_buf_is_valid(target) then
              return
            end
            local have_dap, dap = pcall(require, "jdtls.dap")
            if not have_dap then
              return
            end

            vim.api.nvim_buf_call(target, function()
              dap.setup_dap_main_class_configs(dap_main or {})
            end)
          end)
        end
      end

      opts.on_attach = function(args)
        local jdtls = require("jdtls")
        local function map(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, desc = desc })
        end

        map("n", "<leader>co", jdtls.organize_imports, "Organize imports")
        map("n", "<leader>cxv", jdtls.extract_variable_all, "Extract variable")
        map("n", "<leader>cxc", jdtls.extract_constant, "Extract constant")
        map("n", "<leader>cgs", jdtls.super_implementation, "Goto super implementation")
        map("n", "<leader>cgS", require("jdtls.tests").goto_subjects, "Goto test subjects")

        map("x", "<leader>cxv", "<ESC><CMD>lua require('jdtls').extract_variable_all(true)<CR>", "Extract variable")
        map("x", "<leader>cxc", "<ESC><CMD>lua require('jdtls').extract_constant(true)<CR>", "Extract constant")
        map("x", "<leader>cxm", "<ESC><CMD>lua require('jdtls').extract_method(true)<CR>", "Extract method")
      end

      -- LazyVim calls this per attach with the detected root_dir, so each project
      -- gets the JDK mise selects for it as its runtime, not the editor's cwd one.
      local jdtls_overrides = opts.jdtls
      opts.jdtls = function(config)
        config = vim.tbl_deep_extend("force", config, jdtls_overrides)
        local homes, project = jdk_homes(config.root_dir)
        config.settings = vim.deepcopy(config.settings or {})
        config.settings.java = config.settings.java or {}
        config.settings.java.configuration = config.settings.java.configuration or {}
        config.settings.java.configuration.runtimes = java_runtimes(homes, project)
        return config
      end

      return opts
    end,
  },
}
