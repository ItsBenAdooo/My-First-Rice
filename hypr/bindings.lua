-- Omarchy-style Hyprland keybindings for standard Hyprland Lua config.
-- See: https://github.com/omacom/omarchy/tree/quattro/default/hypr/bindings

local M = {}

local TERMINAL_CLASSES = {
    ["kitty"] = true,
    ["alacritty"] = true,
    ["Alacritty"] = true,
    ["foot"] = true,
    ["com.mitchellh.ghostty"] = true,
    ["org.wezfurlong.wezterm"] = true,
}

local function send_shortcut_once(mods, key)
    return function()
        hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
        hl.timer(function()
            hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
        end, { timeout = 50, type = "oneshot" })
    end
end

local function active_window_is_terminal()
    local window = hl.get_active_window()
    if not window then
        return false
    end
    return TERMINAL_CLASSES[window.class] == true
end

local function universal_clipboard_shortcut(default_mods, default_key, terminal_mods, terminal_key)
    return function()
        if active_window_is_terminal() then
            send_shortcut_once(terminal_mods, terminal_key)()
        else
            send_shortcut_once(default_mods, default_key)()
        end
    end
end

function M.setup(apps)
    apps = apps or {}
    local terminal = apps.terminal or "kitty"
    local fileManager = apps.fileManager or "dolphin"
    local menu = apps.menu or "hyprlauncher"
    local browser = apps.browser or "firefox"

    ----------------------
    ---- APPLICATIONS ----
    ----------------------
    hl.bind("SUPER + RETURN", hl.dsp.exec_cmd(terminal))
    hl.bind("SUPER + SPACE", hl.dsp.exec_cmd(menu))
    hl.bind("SUPER + SHIFT + RETURN", hl.dsp.exec_cmd(browser))
    hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd(browser))
    hl.bind("SUPER + SHIFT + ALT + B", hl.dsp.exec_cmd(browser .. " --private-window"))
    hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd(fileManager))
    hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd(terminal .. " -e nvim"))

    ---------------------------
    ---- WINDOW MANAGEMENT ----
    ---------------------------
    hl.bind("SUPER + W", hl.dsp.window.close())
    hl.bind("SUPER + Q", hl.dsp.window.close())

    hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))
    hl.bind("SUPER + P", hl.dsp.window.pseudo())
    hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }))
    hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
    hl.bind("SUPER + ALT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

    -- Move focus with SUPER + arrow keys
    hl.bind("SUPER + left",  hl.dsp.focus({ direction = "l" }))
    hl.bind("SUPER + right", hl.dsp.focus({ direction = "r" }))
    hl.bind("SUPER + up",    hl.dsp.focus({ direction = "u" }))
    hl.bind("SUPER + down",  hl.dsp.focus({ direction = "d" }))

    -- Swap windows with SUPER + SHIFT + arrow keys
    hl.bind("SUPER + SHIFT + left",  hl.dsp.window.swap({ direction = "l" }))
    hl.bind("SUPER + SHIFT + right", hl.dsp.window.swap({ direction = "r" }))
    hl.bind("SUPER + SHIFT + up",    hl.dsp.window.swap({ direction = "u" }))
    hl.bind("SUPER + SHIFT + down",  hl.dsp.window.swap({ direction = "d" }))

    -- Cycle windows (ALT + TAB) and monitors (CTRL + ALT + TAB)
    hl.bind("ALT + SHIFT + TAB", hl.dsp.window.alter_zorder({ mode = "bottom" }))
    hl.bind("ALT + TAB", hl.dsp.window.cycle_next())
    hl.bind("ALT + SHIFT + TAB", hl.dsp.window.cycle_next({ next = false }))
    hl.bind("ALT + TAB", hl.dsp.window.bring_to_top())

    hl.bind("CTRL + ALT + TAB", hl.dsp.focus({ monitor = "+1" }))
    hl.bind("CTRL + ALT + SHIFT + TAB", hl.dsp.focus({ monitor = "-1" }))

    -- Resize windows with SUPER + - / = (code:20 / code:21)
    hl.bind("SUPER + code:20", hl.dsp.window.resize({ x = -100, y = 0, relative = true }))
    hl.bind("SUPER + code:21", hl.dsp.window.resize({ x = 100, y = 0, relative = true }))
    hl.bind("SUPER + SHIFT + code:20", hl.dsp.window.resize({ x = 0, y = -100, relative = true }))
    hl.bind("SUPER + SHIFT + code:21", hl.dsp.window.resize({ x = 0, y = 100, relative = true }))

    hl.bind("SUPER + ALT + code:20", hl.dsp.window.resize({ x = -25, y = 0, relative = true }))
    hl.bind("SUPER + ALT + code:21", hl.dsp.window.resize({ x = 25, y = 0, relative = true }))
    hl.bind("SUPER + SHIFT + ALT + code:20", hl.dsp.window.resize({ x = 0, y = -25, relative = true }))
    hl.bind("SUPER + SHIFT + ALT + code:21", hl.dsp.window.resize({ x = 0, y = 25, relative = true }))

    -- Move/resize windows with SUPER + LMB/RMB and dragging
    hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true })
    hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

    --------------------
    ---- WORKSPACES ----
    --------------------
    for workspace = 1, 10 do
        local key = "code:" .. tostring(workspace + 9)
        hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = workspace }))
        hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }))
        hl.bind("SUPER + SHIFT + ALT + " .. key, hl.dsp.window.move({ workspace = workspace, follow = false }))
    end

    -- Scratchpad
    hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("scratchpad"))
    hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

    -- Cycle workspaces
    hl.bind("SUPER + TAB", hl.dsp.focus({ workspace = "m+1" }))
    hl.bind("SUPER + SHIFT + TAB", hl.dsp.focus({ workspace = "m-1" }))
    hl.bind("SUPER + CTRL + TAB", hl.dsp.focus({ workspace = "previous" }))
    hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "m+1" }))
    hl.bind("SUPER + mouse_up",   hl.dsp.focus({ workspace = "m-1" }))

    -- Move workspace across monitors
    hl.bind("SUPER + SHIFT + ALT + left",  hl.dsp.exec_cmd("hyprctl dispatch movecurrentworkspacetomonitor l"))
    hl.bind("SUPER + SHIFT + ALT + right", hl.dsp.exec_cmd("hyprctl dispatch movecurrentworkspacetomonitor r"))
    hl.bind("SUPER + SHIFT + ALT + up",    hl.dsp.exec_cmd("hyprctl dispatch movecurrentworkspacetomonitor u"))
    hl.bind("SUPER + SHIFT + ALT + down",  hl.dsp.exec_cmd("hyprctl dispatch movecurrentworkspacetomonitor d"))

    ----------------
    ---- GROUPS ----
    ----------------
    hl.bind("SUPER + G", hl.dsp.group.toggle())
    hl.bind("SUPER + ALT + G", hl.dsp.window.move({ out_of_group = true }))

    hl.bind("SUPER + ALT + left",  hl.dsp.window.move({ into_group = "l" }))
    hl.bind("SUPER + ALT + right", hl.dsp.window.move({ into_group = "r" }))
    hl.bind("SUPER + ALT + up",    hl.dsp.window.move({ into_group = "u" }))
    hl.bind("SUPER + ALT + down",  hl.dsp.window.move({ into_group = "d" }))

    hl.bind("SUPER + ALT + TAB", hl.dsp.group.next())
    hl.bind("SUPER + ALT + SHIFT + TAB", hl.dsp.group.prev())
    hl.bind("SUPER + CTRL + left",  hl.dsp.group.prev())
    hl.bind("SUPER + CTRL + right", hl.dsp.group.next())
    hl.bind("SUPER + ALT + mouse_down", hl.dsp.group.next())
    hl.bind("SUPER + ALT + mouse_up",   hl.dsp.group.prev())

    for index = 1, 5 do
        hl.bind("SUPER + ALT + code:" .. tostring(index + 9), hl.dsp.group.active({ index = index }))
    end

    -----------------------------
    ---- UNIVERSAL CLIPBOARD ----
    -----------------------------
    hl.bind("SUPER + A", send_shortcut_once("CTRL", "A"))
    hl.bind("SUPER + C", universal_clipboard_shortcut("CTRL", "C", "CTRL SHIFT", "C"))
    hl.bind("SUPER + V", universal_clipboard_shortcut("CTRL", "V", "CTRL SHIFT", "V"))
    hl.bind("SUPER + X", send_shortcut_once("CTRL", "X"))

    ---------------------------
    ---- SYSTEM & CAPTURE  ----
    ---------------------------
    hl.bind("SUPER + ESCAPE", hl.dsp.exec_cmd("hyprlock"))
    hl.bind("SUPER + CTRL + Q", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
    hl.bind("PRINT", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))
    hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("grim - | wl-copy"))

    -----------------------
    ---- MEDIA & AUDIO ----
    -----------------------
    hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
    hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
    hl.bind("ALT + XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 1%+"), { locked = true, repeating = true })
    hl.bind("ALT + XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-"),      { locked = true, repeating = true })
    hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
    hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
    hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
    hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
    hl.bind("ALT + XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 1%+"),            { locked = true, repeating = true })
    hl.bind("ALT + XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 1%-"),            { locked = true, repeating = true })

    hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
    hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
end

return M
