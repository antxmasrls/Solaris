                    BackgroundColor3 = Theme.Header,
                    BorderColor3 = Theme.BorderLight,
                    BorderSizePixel = 1,
                    Position = UDim2.new(0, 0, 1, 2),
                    Size = UDim2.new(1, 0, 0, 0),
                    Visible = false,
                    ClipsDescendants = true,
                    ZIndex = 8
                }, row)
                local bar = create("Frame", {
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(7, 9),
                    Size = UDim2.new(1, -14, 0, 15),
                    ZIndex = 9
                }, picker)
                for i = 0, 20 do
                    local segment = create("Frame", {
                        BackgroundColor3 = Color3.fromHSV(i / 20, 0.85, 1),
                        BorderSizePixel = 0,
                        Position = UDim2.new(i / 21, 0, 0, 0),
                        Size = UDim2.new(1 / 21 + 0.005, 0, 1, 0),
                        ZIndex = 10
                    }, bar)
                end
                local hit = create("TextButton", {
                    BackgroundTransparency = 1,
                    Text = "",
                    Size = UDim2.fromScale(1, 1),
                    ZIndex = 11
                }, bar)
                local object = { Value = color }
                local function setColor(x)
                    local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                    color = Color3.fromHSV(alpha, 0.85, 1)
                    object.Value = color
                    swatch.BackgroundColor3 = color
                    if config.Callback then task.spawn(config.Callback, color) end
                end
                local picking = false
                hit.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        picking = true
                        setColor(input.Position.X)
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if picking and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        setColor(input.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then picking = false end
                end)
                swatch.MouseButton1Click:Connect(function()
                    pickerOpen = not pickerOpen
                    picker.Visible = pickerOpen
                    picker.Size = UDim2.new(1, 0, 0, pickerOpen and 34 or 0)
                    row.Size = UDim2.new(1, 0, 0, pickerOpen and 62 or 26)
                end)
                function object:Set(nextColor)
                    color = nextColor
                    object.Value = color
                    swatch.BackgroundColor3 = color
                    if config.Callback then task.spawn(config.Callback, color) end
                end
                return object
            end

            return groupObject
        end

        function tab:AddLeftGroupbox(name)
            local group = addGroup("Left", name)
            group.Frame.LayoutOrder = 1
            return group
        end
        function tab:AddRightGroupbox(name)
            local group = addGroup("Right", name)
            group.Frame.LayoutOrder = 2
            return group
        end
        function tab:AddGroupbox(name, side)
            return side == "Right" and tab:AddRightGroupbox(name) or tab:AddLeftGroupbox(name)
        end

        if #windowObject.Tabs == 1 then activate() end
        return tab
    end

    function windowObject:Toggle()
        window.Visible = not window.Visible
    end

    function windowObject:Destroy()
        if screen then screen:Destroy() end
        self.Screen = nil
    end

    self.Window = windowObject
    return windowObject
end

function Library:Destroy()
    if self.Screen then self.Screen:Destroy() end
    self.Screen = nil
end

return setmetatable({}, Library)
