                    highlights[model]:Destroy()
                    highlights[model] = nil
                end
            end
            if isNamedBoss(model) then
                currentNamedBoss[model] = true
                local part = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model.PrimaryPart
                if part then
                    if getgenv().Tracers and Drawing then
                        if not tracers[model] then
                            local line = Drawing.new("Line")
                            line.Thickness = 1.5
                            line.Color = Color3.fromRGB(255, 60, 60)
                            line.Transparency = 0.2
                            tracers[model] = line
                        end
                        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            tracers[model].From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                            tracers[model].To = Vector2.new(screenPos.X, screenPos.Y)
                            tracers[model].Visible = true
                        else
                            tracers[model].Visible = false
                        end
                    else
                        if tracers[model] then
                            pcall(function() tracers[model]:Remove() end)
                            tracers[model] = nil
                        end
                    end
                    if getgenv().NameTags then
                        if not nametags[model] then
                            local bb = Instance.new("BillboardGui")
                            bb.Size = UDim2.new(0, 100, 0, 20)
                            bb.StudsOffset = Vector3.new(0, 3.2, 0)
                            bb.AlwaysOnTop = true
                            bb.MaxDistance = 400
                            bb.Adornee = part
                            bb.Parent = model
                            local label = Instance.new("TextLabel")
                            label.Size = UDim2.new(1, 0, 1, 0)
                            label.BackgroundTransparency = 1
                            label.Text = model.Name
                            label.TextColor3 = Color3.fromRGB(255, 80, 80)
                            label.Font = Enum.Font.SourceSansBold
                            label.TextSize = 12
                            label.TextStrokeTransparency = 0.5
                            label.Parent = bb
                            nametags[model] = bb
                        end
                    else
                        if nametags[model] then
                            nametags[model]:Destroy()
                            nametags[model] = nil
                        end
                    end
                end
            end
        end
    end
    for model, h in pairs(highlights) do
        if not currentESP[model] or not model.Parent then
            if h and h.Parent then h:Destroy() end
            highlights[model] = nil
        end
    end
    for model, t in pairs(tracers) do
        if not currentNamedBoss[model] or not model.Parent then
            if t then pcall(function() t:Remove() end) end
            tracers[model] = nil
        end
    end
    for model, n in pairs(nametags) do
        if not currentNamedBoss[model] or not model.Parent then
