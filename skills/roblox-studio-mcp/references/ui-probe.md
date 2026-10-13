# Measure, then act

The source driver used `execute_luau` in the Client DataModel and the built-in input
tool schema. Check schemas via tools/list before using these names in a new version.
The stdio executable is supplied by the user/environment; no hard-coded machine path
or installed-agent configuration is shipped.

A measured probe, in a running Client context with the actual GUI/button names:

```lua
local player = game:GetService("Players").LocalPlayer
local pg = player.PlayerGui
local root = pg:FindFirstChild("ExampleUI")
local button = root and root:FindFirstChild("Action", true)
if not button or not button:IsA("GuiButton") then return "missing button" end
local visible, ancestor = button.Visible, button.Parent
while ancestor and ancestor ~= pg do
    if ancestor:IsA("GuiObject") then visible = visible and ancestor.Visible end
    if ancestor:IsA("ScreenGui") then visible = visible and ancestor.Enabled end
    ancestor = ancestor.Parent
end
local center = button.AbsolutePosition + button.AbsoluteSize / 2
local inset = game:GetService("GuiService"):GetGuiInset()
local candidates = {
    {center.X, center.Y},
    {center.X + inset.X, center.Y + inset.Y},
    {center.X - inset.X, center.Y - inset.Y},
}
local hit = nil
for _, point in ipairs(candidates) do
    for _, object in ipairs(pg:GetGuiObjectsAtPosition(math.floor(point[1]), math.floor(point[2]))) do
        if object == button or object:IsDescendantOf(button) then hit = point; break end
    end
    if hit then break end
end
return game:GetService("HttpService"):JSONEncode({
    visible = visible,
    width = button.AbsoluteSize.X, height = button.AbsoluteSize.Y,
    x = button.AbsolutePosition.X, y = button.AbsolutePosition.Y,
    center = hit,
})
```

A hit in this list is only a coordinate candidate; an overlay may still intercept input.
Do not guess center coordinates when `hit` is absent. Check viewport, insets, button
state, overlays and target window. Then click and assert a changed sequence counter,
modal visibility or server state. A screenshot alone cannot establish activation.

Playtest skeleton:

```python
from drive import Driver
# m is a connected MCP object. Select the correct studio/context explicitly.
driver = Driver(m, selected_studio_id)
try:
    driver.play(True)
    # Re-list studios here; select the Client window if multiplayer created one.
    driver.wait_state(read_ready, bool)
    driver.click(x, y, read_state=read_action_count,
                 predicate=lambda count: count > before)
    client_output = driver.console('Client')
    server_output = driver.console('Server')
finally:
    driver.play(False)
```

Readers are game-specific functions. Directly invoking a handler proves logic but does
not prove input. A click that returns success without a state change stays a failed
scenario. Tagged probes should be removable with one search. The test never starts a
real playtest or edits persistent data.
