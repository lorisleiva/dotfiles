-- Agent review tooling, kept in one place so it can be dropped in one go
-- (delete this file and lua/agent-review/). Contents:
--   * ga: send a review comment to the agent in the same herdr workspace
--   * codediff.nvim: unified inline diff review (<leader>d*)
--   * neogit + diffview.nvim: git UI and side-by-side fallback review

-- Keymap for sending a comment to the workspace's AI agent (opencode, claude,
-- codex, ...). Works in any file buffer in the workspace (review pane, code
-- pane, etc.). Logic lives in lua/agent-review/init.lua.
--   ga (normal)  -> comment on the current line
--   ga (visual)  -> comment on the selected range
-- Overrides the rarely-used builtin `ga` (print char codepoint).
return {
  {
    name = 'review-comments',
    dir = vim.fn.stdpath('config'), -- local, nothing to fetch
    lazy = false,
    keys = {
      {
        'ga',
        function() require('agent-review').comment(nil) end,
        mode = 'n',
        desc = 'Comment to agent (current line)',
      },
      {
        'ga',
        function()
          -- Capture the selection's line range, then leave visual mode
          -- synchronously (mode 'x') so the box's startinsert isn't undone by a
          -- late-queued <Esc>.
          local a = vim.fn.line('v')
          local b = vim.fn.line('.')
          if a > b then a, b = b, a end
          vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<C-\\><C-n>', true, false, true), 'nx', false)
          require('agent-review').comment({ a, b })
        end,
        mode = 'x',
        desc = 'Comment to agent (selection)',
      },
    },
  },
  {
    -- GitHub-style UNIFIED inline diff review: a single buffer showing +/-
    -- lines inline (green added / red removed), as opposed to diffview.nvim's
    -- side-by-side splits. This is now the default review UI, bound to the
    -- <leader>d* keymaps below. diffview.nvim stays installed as a working
    -- fallback (via :DiffviewOpen) and as a neogit dependency.
    --
    -- Driven directly via :CodeDiff; the plugin has no neogit integration.
    -- The C diff engine is a prebuilt binary that auto-downloads on first use.
    'esmuellert/codediff.nvim',
    cmd = 'CodeDiff',
    opts = {
      diff = {
        layout = 'inline',  -- unified single-buffer view by default
        compact = true,     -- fold unchanged regions to hunks + context (diffview parity); toggle with `gc`
      },
      explorer = {
        -- <CR> on a file both opens AND focuses the diff (diffview parity).
        focus_on_select = true,
      },
      keymaps = {
        view = {
          -- Cycle files with <Tab>/<S-Tab> (diffview muscle memory). codediff's
          -- native ]f/[f are re-added via the autocmd in `config` below, so both
          -- sets work.
          next_file = '<Tab>',
          prev_file = '<S-Tab>',
        },
      },
    },
    config = function(_, opts)
      require('codediff').setup(opts)
      -- codediff binds next_file/prev_file to a single key each, so remapping
      -- them to <Tab>/<S-Tab> would drop ]f/[f. Re-add ]f/[f tab-locally each
      -- time a review opens so both keymaps navigate files.
      vim.api.nvim_create_autocmd('User', {
        pattern = 'CodeDiffOpen',
        callback = function(ev)
          local nav = require('codediff.ui.view.navigation')
          local tabpage = ev.data and ev.data.tabpage or 0
          if not vim.api.nvim_tabpage_is_valid(tabpage) then return end
          for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabpage)) do
            local buf = vim.api.nvim_win_get_buf(win)
            vim.keymap.set('n', ']f', nav.next_file, { buffer = buf, desc = 'Next file' })
            vim.keymap.set('n', '[f', nav.prev_file, { buffer = buf, desc = 'Previous file' })
          end
        end,
      })

      -- Work around codediff's explorer-mode compact-default bug: the empty
      -- placeholder diff consumes the plugin's one-shot compact latch
      -- (session.compact_default_applied) before the first real file loads, so
      -- `diff.compact = true` never auto-applies in the explorer flow
      -- (<leader>dd). Rather than enable compact ourselves (which fights the
      -- plugin's per-rebuild refresh and desyncs `gc`), we clear the spent latch
      -- when a file is selected. The plugin's own compact.refresh -- which runs
      -- after every (re)build -- then applies the configured default cleanly and
      -- keeps compact_mode in sync, so `gc` toggles correctly. We only clear the
      -- latch while the user hasn't taken manual control of compact this session.
      vim.api.nvim_create_autocmd('User', {
        pattern = 'CodeDiffFileSelect',
        callback = function(ev)
          local tabpage = ev.data and ev.data.tabpage
          if not tabpage or not vim.api.nvim_tabpage_is_valid(tabpage) then return end
          local lc = require('codediff.ui.lifecycle')
          local s = lc.get_session(tabpage)
          -- Only nudge the very first selection of the session, before the real
          -- diff exists (i.e. while the latch was wrongly spent on the empty
          -- placeholder). Once a real diff has driven compact, leave it alone.
          if s and not s.compact_mode and not s._our_compact_nudged then
            s._our_compact_nudged = true
            s.compact_default_applied = nil  -- let the plugin re-apply the default
          end
        end,
      })
    end,
    keys = {
      { '<leader>dd', '<cmd>CodeDiff<cr>', desc = 'Review uncommitted changes (unified)' },
      { '<leader>dc', function()
          -- Review this branch's changes PR-style: trunk...HEAD via merge-base.
          -- Resolve the trunk from origin/HEAD (main/master/...), default main.
          local ref = vim.fn.systemlist(
            'git symbolic-ref --quiet --short refs/remotes/origin/HEAD')[1]
          local trunk = 'main'
          if vim.v.shell_error == 0 and ref and ref ~= '' then
            trunk = ref:gsub('^origin/', '')
          end
          vim.cmd('CodeDiff ' .. trunk .. '...')
        end, desc = 'Review this branch vs trunk (unified, PR-style)' },
      { '<leader>dh', '<cmd>CodeDiff history %<cr>', desc = 'File history (current file, unified)' },
      { '<leader>dq', function()
          -- Close the review from anywhere in its tab (diffview's DiffviewClose
          -- parity). codediff has no close command; use its public lifecycle API
          -- and no-op when the current tab isn't a review.
          local lc = require('codediff.ui.lifecycle')
          local tab = vim.api.nvim_get_current_tabpage()
          if lc.get_session(tab) then lc.close(tab) end
        end, desc = 'Close review (unified)' },
    },
  },
  {
    'NeogitOrg/neogit',
    dependencies = { 'nvim-lua/plenary.nvim', 'sindrets/diffview.nvim' },
    keys = { { '<leader>g', function() require('neogit').open() end, desc = 'Neogit' } },
  },
  {
    -- Side-by-side review UI, kept as a fallback and as a neogit dependency.
    -- The <leader>d* review keymaps now drive codediff's unified inline view
    -- (see plugins/codediff.lua); diffview remains reachable via :DiffviewOpen.
    'sindrets/diffview.nvim',
    cmd = { 'DiffviewOpen', 'DiffviewClose', 'DiffviewFileHistory' },
    -- opts is a function so it runs at load time (diffview on rtp), letting us
    -- require('diffview.actions') for the focus_entry keymap.
    opts = function()
      local actions = require('diffview.actions')
      -- Robust refresh: diffview attaches its `R` keymap to the non-modifiable
      -- `diffview://null` placeholder shown when a diff is empty. Refreshing from
      -- there runs update_files -> set_file against the current (null) window and
      -- fails with `E21: 'modifiable' is off`. Focusing the file list first moves
      -- off the null buffer, then we refresh via the public tabpage-scoped API.
      local function robust_refresh()
        local view = require('diffview.lib').get_current_view()
        if not view then return end
        actions.focus_files()   -- leave diffview://null, land on the file list (position preserved)
        view:update_files()     -- refresh via the public, tabpage-scoped API
      end
      return {
        use_icons = true,          -- via nvim-web-devicons
        enhanced_diff_hl = true,   -- clearer intra-line highlights
        -- --imply-local puts the live on-disk file on the right side, so LSP,
        -- diagnostics and treesitter work while reviewing -> fix mistakes in place.
        default_args = { DiffviewOpen = { '--imply-local' } },
        view = { default = { layout = 'diff2_horizontal' } },
        keymaps = {
          file_panel = {
            -- <CR> opens the diff AND drops the cursor into the current-state
            -- (right) window, so review is: pick file -> <CR> -> scroll. Move
            -- between files with <Tab>/<S-Tab> from the diff; <leader>e returns
            -- to the panel. (o/l keep the default show-without-focus behaviour.)
            { 'n', '<cr>', actions.focus_entry, { desc = 'Open diff and focus it' } },
            -- Stage hunks with `-`/`s` (defaults), then commit here via Neogit.
            { 'n', 'cc', function() require('neogit').open({ 'commit' }) end, { desc = 'Commit staged changes' } },
            { 'n', 'R', robust_refresh, { desc = 'Refresh (focus list first, fixes E21 on empty diff)' } },
          },
          view = {
            -- Override diffview's default `R` on diff/null buffers (see robust_refresh).
            { 'n', 'R', robust_refresh, { desc = 'Refresh (focus list first, fixes E21 on empty diff)' } },
          },
          file_history_panel = {
            { 'n', '<cr>', actions.focus_entry, { desc = 'Open diff and focus it' } },
          },
        },
      }
    end,
  },
}
