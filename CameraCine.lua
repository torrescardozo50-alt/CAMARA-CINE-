-- CÁMARA DE CINE v11 - PARTE 1 de 2 (LocalScript en StarterPlayerScripts)
-- Pega la PARTE 2 justo debajo, en el MISMO script.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local jugador = Players.LocalPlayer
local controles
pcall(function()
	controles = require(jugador:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
end)

local activa, tercera, filtro = false, true, true
local velocidad, GIRO = 30, 0.006
local posicion, yaw, pitch = Vector3.zero, 0, 0
local subir, bajar = 0, 0
local miradas, raiz = {}, nil
local humano, velocidadAntes
local sitio, candado, giroAntes
local verYaw, verPitch, distancia = 0, 0, 9
local modoAngulo, suave = false, true
local zoom, inclinar, zoomDir, rollDir = 70, 0, 0, 0
local fovAntes = 70
local offA, offH, offD, offZ, offR = 0, 0, 1, 0, 0 -- tus ajustes sobre una toma
local objetivo, jugadorObjetivo, marcando, toma, tToma = nil, nil, false, 0, 0
local aim = false
local centro, frente -- punto y dirección suavizados del objetivo

---------------- CÁMARA ANTIGUA ----------------
local NEGRO, METAL, MADERA = Color3.fromRGB(25, 25, 25), Color3.fromRGB(150, 140, 120), Color3.fromRGB(90, 55, 30)
local modelo, piezas = nil, {}

local function pieza(tam, offset, color, cilindro, carrete)
	local p = Instance.new("Part")
	if cilindro then p.Shape = Enum.PartType.Cylinder end
	p.Size, p.Color, p.Material = tam, color, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = modelo
	table.insert(piezas, { p = p, offset = offset, carrete = carrete })
end

local function crearModelo()
	modelo, piezas = Instance.new("Model"), {}
	modelo.Name = "CamaraCine"
	local lente = CFrame.Angles(0, math.rad(90), 0)
	pieza(Vector3.new(0.9, 1.2, 1.8), CFrame.new(), NEGRO)
	pieza(Vector3.new(0.95, 0.2, 1.85), CFrame.new(0, -0.4, 0), MADERA)
	pieza(Vector3.new(0.8, 0.6, 0.6), CFrame.new(0, 0, -1.25) * lente, METAL, true)
	pieza(Vector3.new(0.3, 0.9, 0.9), CFrame.new(0, 0, -1.75) * lente, NEGRO, true)
	for _, z in ipairs({ -0.6, 0.7 }) do
		local eje = CFrame.new(0, 1.25, z)
		pieza(Vector3.new(0.3, 1.3, 1.3), eje, NEGRO, true, { eje, CFrame.new() })
		pieza(Vector3.new(0.34, 1, 0.16), eje, METAL, false, { eje, CFrame.new() })
		pieza(Vector3.new(0.34, 0.16, 1), eje, METAL, false, { eje, CFrame.new() })
	end
	pieza(Vector3.new(0.4, 0.4, 0.7), CFrame.new(-0.45, 0.25, 1.1), NEGRO)
	pieza(Vector3.new(0.6, 0.12, 0.12), CFrame.new(0.7, -0.1, 0.3), METAL)
	pieza(Vector3.new(0.12, 0.5, 0.12), CFrame.new(1, -0.3, 0.3), MADERA)
	modelo.Parent = workspace
end

---------------- INTERFAZ ----------------
local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn, gui.IgnoreGuiInset = false, true
gui.Parent = jugador:WaitForChild("PlayerGui")

local function nuevo(clase, padre, pos, tam, texto)
	local o = Instance.new(clase)
	o.Position, o.Size, o.BorderSizePixel = pos, tam, 0
	o.BackgroundColor3 = Color3.new(0, 0, 0)
	if texto then o.Text, o.TextColor3, o.TextSize, o.Font = texto, Color3.new(1, 1, 1), 14, Enum.Font.SpecialElite end
	o.Parent = padre
	return o
end

local function redondo(o, r)
	Instance.new("UICorner", o).CornerRadius = r or UDim.new(0, 10)
	return o
end

local marco = nuevo("Frame", gui, UDim2.new(), UDim2.fromScale(1, 1))
marco.BackgroundTransparency, marco.Visible = 1, false
nuevo("Frame", marco, UDim2.new(), UDim2.fromScale(1, 0.09))
nuevo("Frame", marco, UDim2.fromScale(0, 0.91), UDim2.fromScale(1, 0.09))
local rec = nuevo("TextLabel", marco, UDim2.fromScale(0.45, 0.11), UDim2.fromOffset(90, 22), "● REC")
rec.BackgroundTransparency, rec.TextColor3 = 1, Color3.fromRGB(255, 60, 60)
local sepia = Instance.new("ColorCorrectionEffect")
sepia.TintColor, sepia.Saturation, sepia.Contrast = Color3.fromRGB(250, 244, 230), -1, 0.25
sepia.Enabled, sepia.Parent = false, Lighting

local mandos = nuevo("Frame", gui, UDim2.new(), UDim2.fromScale(1, 1))
mandos.BackgroundTransparency, mandos.Visible = 1, false
local bSubir = redondo(nuevo("TextButton", mandos, UDim2.new(1, -80, 1, -170), UDim2.fromOffset(55, 55), "▲"))
local bBajar = redondo(nuevo("TextButton", mandos, UDim2.new(1, -80, 1, -105), UDim2.fromOffset(55, 55), "▼"))

local abrir = redondo(nuevo("TextButton", gui, UDim2.new(0, 12, 0.3, 0), UDim2.fromOffset(48, 48), "🎬"), UDim.new(1, 0))
local menu = redondo(nuevo("Frame", gui, UDim2.new(0, 70, 0.22, 0), UDim2.fromOffset(470, 241)))
menu.BackgroundTransparency, menu.Visible = 0.2, false
local function opcion(n, texto)
	local col, fila = (n - 1) % 3, math.floor((n - 1) / 3)
	local b = redondo(nuevo("TextButton", menu, UDim2.fromOffset(8 + col * 154, 8 + fila * 45), UDim2.fromOffset(148, 39), texto))
	b.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	return b
end
local bActiva, bVista = opcion(1, "Cámara: OFF"), opcion(2, "Vista: 3ra")
local bFiltro, bSuave = opcion(3, "Filtro: ON"), opcion(4, "Suavizado: ON")
local bDist, bCentrar = opcion(5, "Distancia: 9"), opcion(6, "Centrar ángulo")
local bMarcar, bToma, bQuitar = opcion(7, "Marcar objetivo"), opcion(8, "Toma: Libre"), opcion(9, "QUITAR TODO")
bQuitar.BackgroundColor3 = Color3.fromRGB(150, 35, 35)
local bAim = opcion(10, "Aim: OFF")
bAim.Size = UDim2.fromOffset(456, 39)

local function barra(x, ancho, color, texto)
	local b = redondo(nuevo("Frame", menu, UDim2.fromOffset(x, 190), UDim2.fromOffset(224, 42)))
	b.BackgroundColor3, b.Active = Color3.fromRGB(35, 35, 40), true
	local r = redondo(nuevo("Frame", b, UDim2.new(), UDim2.fromScale(ancho, 1)))
	r.BackgroundColor3 = color
	local t = nuevo("TextLabel", b, UDim2.new(), UDim2.fromScale(1, 1), texto)
	t.BackgroundTransparency = 1
	return b, r, t
end
local barraVel, relleno, textoVel = barra(8, 0.13, Color3.fromRGB(190, 140, 40), "Velocidad: 30")
local barraSen, rellenoSen, textoSen = barra(238, 0.45, Color3.fromRGB(60, 120, 190), "Sensibilidad: 5")

local function boton(x, y, texto)
	local b = redondo(nuevo("TextButton", mandos, UDim2.new(1, x, 1, y), UDim2.fromOffset(55, 55), texto))
	b.BackgroundTransparency = 0.25
	return b
end
local bMas, bMenos = boton(-145, -170, "Zoom +"), boton(-145, -105, "Zoom −")
local bIzq, bDer = boton(-145, -235, "⟲"), boton(-80, -235, "⟳")
local bAim2 = boton(-210, -105, "AIM")
local bModo = redondo(nuevo("TextButton", mandos, UDim2.new(1, -145, 1, -285), UDim2.fromOffset(120, 40), "Dedo: LENTE"))
local datos = nuevo("TextLabel", marco, UDim2.new(0, 16, 0.11, 0), UDim2.fromOffset(230, 20), "")
datos.BackgroundTransparency, datos.Font = 1, Enum.Font.Code
for _, e in ipairs({ { 0.05, 0.14 }, { 0.95, 0.14 }, { 0.05, 0.86 }, { 0.95, 0.86 } }) do
	for _, t in ipairs({ UDim2.fromOffset(28, 2), UDim2.fromOffset(2, 28) }) do
		local l = nuevo("Frame", marco, UDim2.fromScale(e[1], e[2]), t)
		l.AnchorPoint, l.BackgroundColor3 = Vector2.new(e[1] > 0.5 and 1 or 0, e[2] > 0.5 and 1 or 0), Color3.new(1, 1, 1)
	end
end

local function esToque(i)
	return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end
local function mismoDedo(a, i)
	return a and (i == a or (a.UserInputType == Enum.UserInputType.MouseButton1
		and i.UserInputType == Enum.UserInputType.MouseMovement))
end

-- botón movible: arrastrar lo mueve, toque corto abre el menú
local toqueBoton, origen, inicioBoton, movido
local menuMovido = false
abrir.InputBegan:Connect(function(i)
	if esToque(i) then toqueBoton, origen, inicioBoton, movido = i, i.Position, abrir.Position, false end
end)
UIS.InputChanged:Connect(function(i)
	if not mismoDedo(toqueBoton, i) then return end
	local d = i.Position - origen
	movido = movido or d.Magnitude > 8
	if movido then
		abrir.Position = UDim2.new(inicioBoton.X.Scale, inicioBoton.X.Offset + d.X,
			inicioBoton.Y.Scale, inicioBoton.Y.Offset + d.Y)
		menu.Visible = false
	end
end)
UIS.InputEnded:Connect(function(i)
	if not toqueBoton or i.UserInputType ~= toqueBoton.UserInputType then return end
	if i.UserInputType == Enum.UserInputType.Touch and i ~= toqueBoton then return end
	toqueBoton = nil
	if movido then return end
	menu.Visible = not menu.Visible
	if menu.Visible and not menuMovido then
		local v = workspace.CurrentCamera.ViewportSize
		local p = abrir.AbsolutePosition
		menu.Position = UDim2.fromOffset(math.clamp(p.X + 58, 4, math.max(4, v.X - 474)),
			math.clamp(p.Y + 58, 34, math.max(34, v.Y - 245)))
	end
end)

local asa = redondo(nuevo("TextButton", menu, UDim2.fromOffset(0, -30), UDim2.fromOffset(470, 26), "☰ arrastra para mover"))
local asaToque, asaOrigen, asaInicio
asa.InputBegan:Connect(function(i)
	if esToque(i) then asaToque, asaOrigen, asaInicio = i, i.Position, menu.Position end
end)
UIS.InputChanged:Connect(function(i)
	if not mismoDedo(asaToque, i) then return end
	local d = i.Position - asaOrigen
	menu.Position = UDim2.new(asaInicio.X.Scale, asaInicio.X.Offset + d.X,
		asaInicio.Y.Scale, asaInicio.Y.Offset + d.Y)
	menuMovido = true
end)
UIS.InputEnded:Connect(function(i)
	if asaToque and (i == asaToque or i.UserInputType == Enum.UserInputType.MouseButton1) then asaToque = nil end
end)

---------------- OBJETIVO ----------------
local ponerToma
local marca
local TOMAS = { "Órbita", "Seguimiento", "Frontal", "Travelling", "Heroico",
	"Cenital", "Grúa", "Primer plano", "Vértigo", "Holandés" }

-- solo partes del cuerpo: nunca se engancha a accesorios ni herramientas
local function raizDe(m)
	if not m or not m:IsDescendantOf(workspace) then return nil end
	for _, nombre in ipairs({ "UpperTorso", "Torso", "Head" }) do
		local p = m:FindFirstChild(nombre)
		if p and p:IsA("BasePart") and p.Transparency < 1 then return p end
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	return (h and h.RootPart) or m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		or m:FindFirstChildWhichIsA("BasePart")
end

UIS.TouchTapInWorld:Connect(function(punto, enInterfaz)
	if not marcando or enInterfaz then return end
	local camara, mejor, cerca = workspace.CurrentCamera, nil, 150
	for _, h in ipairs(workspace:GetDescendants()) do
		local m = h:IsA("Humanoid") and h.Parent
		local r = m and raizDe(m)
		if r and h.Health > 0 then
			for _, alto in ipairs({ -2, 0, 2 }) do
				local p, visible = camara:WorldToViewportPoint(r.Position + Vector3.new(0, alto, 0))
				local dist = (Vector2.new(p.X, p.Y) - punto).Magnitude
				if m == jugador.Character then dist += 60 end
				if visible and dist < cerca then mejor, cerca = m, dist end
			end
		end
	end
	if not mejor then
		bMarcar.Text = "Toca más cerca"
		return
	end
	objetivo, jugadorObjetivo, marcando = mejor, Players:GetPlayerFromCharacter(mejor), false
	centro, frente = nil, nil
	bMarcar.Text = "Objetivo: " .. mejor.Name
	if marca then marca:Destroy() end
	marca = Instance.new("BillboardGui")
	marca.Size, marca.AlwaysOnTop = UDim2.fromOffset(120, 22), true
	marca.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	marca.Adornee = raizDe(mejor)
	local t = nuevo("TextLabel", marca, UDim2.new(), UDim2.fromScale(1, 1), "🎯 " .. mejor.Name)
	t.BackgroundTransparency = 0.5
	marca.ResetOnSpawn = false
	marca.Parent = jugador.PlayerGui
	tercera = false
	bVista.Text = "Vista: 1ra"
	ponerToma(1)
end)

---------------- 10 TOMAS CON MOVIMIENTO ----------------
local function calcularToma(n, c, f, t)
	local d = f:Cross(Vector3.yAxis)
	local arriba = Vector3.yAxis
	local function lado(a) return f * math.cos(a) + d * math.sin(a) end
	local pos, mira, fov, giro = nil, c, 70, 0
	if n == 1 then -- da vueltas subiendo y bajando
		pos = c + lado(t * 0.6) * 10 + arriba * (2 + math.sin(t * 0.5) * 2)
	elseif n == 2 then -- se acerca desde atrás
		pos = c - f * (9 + math.cos(t * 0.5) * 4) + d * (math.sin(t * 0.7) * 2) + arriba * (3 + math.sin(t))
	elseif n == 3 then -- de frente, va y viene
		pos = c + f * (9 + math.sin(t * 0.6) * 4) + d * (math.sin(t * 0.4) * 3) + arriba
	elseif n == 4 then -- pasa de un lado al otro
		pos = c + d * 9 + f * (math.sin(t * 0.6) * 10) + arriba
	elseif n == 5 then -- sube desde el suelo
		pos = c + f * 7 + d * (math.sin(t * 0.4) * 4) + arriba * (-2.5 + (1 - math.cos(t * 0.6)) * 2)
		mira, fov = c + arriba * 0.8, 80
	elseif n == 6 then -- baja girando desde arriba
		pos, fov = c + arriba * (12 + math.cos(t * 0.5) * 4) + lado(t * 0.4) * 3, 60
	elseif n == 7 then -- grúa
		pos = c + lado(math.pi + t * 0.3) * 11 + arriba * (1 + (1 - math.cos(t * 0.45)) * 5)
	elseif n == 8 then -- arco alrededor de la cara
		mira, fov = c + arriba * 0.8, 35
		pos = mira + lado(math.sin(t * 0.5) * 0.9) * (6 - math.sin(t * 0.3))
	elseif n == 9 then -- vértigo
		local lejos = 13 + math.sin(t * 0.6) * 7
		pos, fov = c + f * lejos, math.deg(2 * math.atan(6 / lejos))
	else -- holandés
		pos = c + lado(t * 0.35) * 8 - arriba * 0.5
		giro = math.sin(t * 0.8) * 0.35
	end
	pos = mira + CFrame.Angles(0, offA, 0):VectorToWorldSpace(pos - mira) * offD + arriba * offH
	return pos, mira, math.clamp(fov + offZ, 15, 100), giro + offR
end

-- que la cámara no atraviese paredes, techos ni suelo
local function sinParedes(mira, pos, personaje)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personaje, jugador.Character, modelo }
	params.RespectCanCollide = true
	local v = pos - mira
	local golpe = workspace:Raycast(mira, v, params)
	if golpe then return mira + v.Unit * math.max(golpe.Distance - 0.5, 1.5) end
	return pos
end
---------------- PARTE 2 de 2: pegar justo debajo de la PARTE 1 ----------------
local StarterGui = game:GetService("StarterGui")
local Prompts = game:GetService("ProximityPromptService")
local ocultos, coreAntes, conexionNueva, promptsAntes = {}, {}, nil, true

local function esconder(g)
	if g == gui or g.Name == "TouchGui" or not g:IsA("ScreenGui") or ocultos[g] then return end
	local info = { antes = g.Enabled }
	ocultos[g] = info
	g.Enabled = false
	info.conexion = g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if g.Enabled then info.antes = true g.Enabled = false end
	end)
end

local function limpiarPantalla()
	for _, tipo in ipairs(Enum.CoreGuiType:GetEnumItems()) do
		if tipo ~= Enum.CoreGuiType.All then
			pcall(function()
				coreAntes[tipo] = StarterGui:GetCoreGuiEnabled(tipo)
				StarterGui:SetCoreGuiEnabled(tipo, false)
			end)
		end
	end
	pcall(function() StarterGui:SetCore("TopbarEnabled", false) end)
	promptsAntes = Prompts.Enabled
	Prompts.Enabled = false
	local pg = jugador.PlayerGui
	for _, g in ipairs(pg:GetChildren()) do esconder(g) end
	conexionNueva = pg.ChildAdded:Connect(function(g) task.defer(esconder, g) end)
end

local function devolverPantalla()
	if conexionNueva then conexionNueva:Disconnect() conexionNueva = nil end
	for g, info in pairs(ocultos) do
		info.conexion:Disconnect()
		if g.Parent then g.Enabled = info.antes end
	end
	ocultos = {}
	for tipo, estaba in pairs(coreAntes) do
		pcall(function() StarterGui:SetCoreGuiEnabled(tipo, estaba) end)
	end
	pcall(function() StarterGui:SetCore("TopbarEnabled", true) end)
	Prompts.Enabled = promptsAntes
end

---------------- LÓGICA ----------------
local function verFiltro()
	marco.Visible, sepia.Enabled = activa and filtro, activa and filtro
end

local function apagar()
	if not activa then return end
	activa = false
	devolverPantalla()
	RunService:UnbindFromRenderStep("CineCam")
	if modelo then modelo:Destroy() end
	if raiz and raiz.Parent then raiz.Anchored = false end
	if candado then candado:Disconnect() candado = nil end
	if humano and humano.Parent then
		humano.WalkSpeed, humano.AutoRotate = velocidadAntes, giroAntes
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	workspace.CurrentCamera.FieldOfView = fovAntes
	zoomDir, rollDir = 0, 0
	subir, bajar, miradas = 0, 0, {}
	mandos.Visible = false
	bActiva.Text = "Cámara: OFF"
	verFiltro()
end

local function encender()
	local char = jugador.Character
	raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not raiz then return end
	activa = true
	limpiarPantalla()
	humano = char:FindFirstChildOfClass("Humanoid")
	if humano then
		velocidadAntes, giroAntes = humano.WalkSpeed, humano.AutoRotate
		humano.WalkSpeed, humano.AutoRotate = 0, false
	end
	raiz.Anchored = true
	sitio = raiz.CFrame
	candado = RunService.Heartbeat:Connect(function()
		if not raiz.Parent then return end
		raiz.Anchored = true
		raiz.CFrame = sitio
		raiz.AssemblyLinearVelocity = Vector3.zero
	end)
	local camara = workspace.CurrentCamera
	pitch, yaw = camara.CFrame:ToEulerAnglesYXZ()
	posicion = (raiz.CFrame * CFrame.new(3, 2, -5)).Position
	crearModelo()
	fovAntes = camara.FieldOfView
	zoom = fovAntes
	centro, frente = nil, nil
	local actualPos, actualRot, tiempo = posicion, CFrame.fromEulerAnglesYXZ(pitch, yaw, 0), 0
	mandos.Visible, menu.Visible = true, false
	bActiva.Text = "Cámara: ON"
	verFiltro()
	local giro = 0
	RunService:BindToRenderStep("CineCam", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if humano then humano:Move(Vector3.zero) end
		camara.CameraType = Enum.CameraType.Scriptable
		local palanca = controles and controles:GetMoveVector() or Vector3.zero
		if jugadorObjetivo and jugadorObjetivo.Character and not (objetivo and objetivo:IsDescendantOf(workspace)) then
			objetivo = jugadorObjetivo.Character
		end
		local blanco = raizDe(objetivo)
		local enToma = toma > 0 and blanco ~= nil

		-- centro y dirección suavizados: sin temblores ni saltos
		local antes = centro
		if blanco then
			local meta = blanco.Position + Vector3.new(0, 1, 0)
			local cuerpo = objetivo:FindFirstChild("HumanoidRootPart") or blanco
			local f = cuerpo.CFrame.LookVector * Vector3.new(1, 0, 1)
			f = f.Magnitude > 0.1 and f.Unit or frente or Vector3.zAxis
			if not centro or (meta - centro).Magnitude > 40 then
				centro, antes = meta, nil
			else
				centro = centro:Lerp(meta, 1 - math.exp(-10 * dt))
			end
			local nf = (frente or f):Lerp(f, 1 - math.exp(-2 * dt))
			frente = nf.Magnitude > 0.1 and nf.Unit or f
		end

		if enToma then
			offA += palanca.X * 1.5 * dt
			offD = math.clamp(offD + palanca.Z * dt, 0.5, 2)
			offH = math.clamp(offH + (subir - bajar) * 6 * dt, -3, 8)
			offZ = math.clamp(offZ - zoomDir * 35 * dt, -55, 60)
			offR = math.clamp(offR + rollDir * 0.8 * dt, -1.2, 1.2)
			tToma += dt * math.clamp(velocidad / 30, 0.3, 4)
			local pos, mira, fov, giroToma = calcularToma(toma, centro, frente, tToma)
			posicion, zoom, inclinar = sinParedes(mira, pos, objetivo), fov, giroToma
			pitch, yaw = CFrame.lookAt(posicion, mira):ToEulerAnglesYXZ()
		else
			local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
			posicion += (rot:VectorToWorldSpace(palanca)
				+ Vector3.yAxis * (subir - bajar)) * velocidad * dt
			zoom = math.clamp(zoom - zoomDir * 35 * dt, 15, 100)
			inclinar = math.clamp(inclinar + rollDir * 0.8 * dt, -1.2, 1.2)
			-- AIM: la cámara se queda mirando al objetivo
			if aim and blanco and (centro - posicion).Magnitude > 0.5 then
				pitch, yaw = CFrame.lookAt(posicion, centro):ToEulerAnglesYXZ()
			end
		end
		if marca then marca.Adornee, marca.Enabled = blanco, not (enToma or aim) end

		local t = suave and 1 - math.exp(-6 * dt) or 1
		local meta = CFrame.fromEulerAnglesYXZ(pitch, yaw, inclinar)
		if enToma and antes then
			-- se suaviza respecto al objetivo, así no se queda atrás
			actualPos = centro + (actualPos - antes):Lerp(posicion - centro, t)
		else
			actualPos = actualPos:Lerp(posicion, t)
		end
		actualRot = actualRot:Lerp(meta, t)
		local cine = CFrame.new(actualPos) * actualRot
		giro += dt * 4
		for _, d in ipairs(piezas) do
			if d.carrete then
				d.p.CFrame = cine * d.carrete[1] * CFrame.Angles(giro, 0, 0)
			else
				d.p.CFrame = cine * d.offset
			end
			d.p.LocalTransparencyModifier = tercera and 0 or 1
		end
		if tercera then
			camara.CFrame = cine * CFrame.fromEulerAnglesYXZ(verPitch, verYaw, 0) * CFrame.new(0, 0, distancia)
		else
			camara.CFrame = cine * CFrame.new(0, 0, -2)
		end
		camara.FieldOfView = zoom
		tiempo += dt
		local info = ""
		if enToma then
			info = TOMAS[toma] .. "  a " .. math.floor((blanco.Position - raiz.Position).Magnitude) .. " studs  "
		elseif aim and blanco then
			info = "AIM  "
		end
		datos.Text = info .. string.format("%02d:%02d  ZOOM %.1fx  VEL %d", math.floor(tiempo / 60), math.floor(tiempo % 60), 70 / zoom, velocidad)
		rec.Visible = os.clock() % 1 < 0.6
	end)
end

bActiva.Activated:Connect(function() if activa then apagar() else encender() end end)
bVista.Activated:Connect(function()
	tercera = not tercera
	bVista.Text = tercera and "Vista: 3ra" or "Vista: 1ra"
end)
bFiltro.Activated:Connect(function()
	filtro = not filtro
	bFiltro.Text = filtro and "Filtro: ON" or "Filtro: OFF"
	verFiltro()
end)
bSuave.Activated:Connect(function()
	suave = not suave
	bSuave.Text = suave and "Suavizado: ON" or "Suavizado: OFF"
end)
bDist.Activated:Connect(function()
	distancia = distancia >= 25 and 5 or distancia + 4
	bDist.Text = "Distancia: " .. distancia
end)
bCentrar.Activated:Connect(function()
	verYaw, verPitch, inclinar = 0, 0, 0
	offA, offH, offD, offZ, offR = 0, 0, 1, 0, 0
end)
bModo.Activated:Connect(function()
	modoAngulo = not modoAngulo
	bModo.Text = modoAngulo and "Dedo: ÁNGULO" or "Dedo: LENTE"
end)

function ponerToma(n)
	toma, tToma = n, 0
	offA, offH, offD, offZ, offR = 0, 0, 1, 0, 0
	bToma.Text = "Toma: " .. (n == 0 and "Libre" or n .. " " .. TOMAS[n])
	if n == 0 then zoom, inclinar = 70, 0 end
end

local function ponerAim(v)
	aim = v
	bAim.Text = v and "Aim: ON" or "Aim: OFF"
	bAim2.Text = v and "AIM ✔" or "AIM"
end
local function cambiarAim()
	if aim then ponerAim(false) return end
	if not raizDe(objetivo) then bAim.Text = "Marca primero" return end
	if not activa then encender() end
	ponerToma(0) -- el aim funciona en modo libre
	ponerAim(true)
end
bAim.Activated:Connect(cambiarAim)
bAim2.Activated:Connect(cambiarAim)

bMarcar.Activated:Connect(function()
	if objetivo or marcando then
		objetivo, jugadorObjetivo, marcando = nil, nil, false
		centro, frente = nil, nil
		if marca then marca:Destroy() marca = nil end
		ponerToma(0)
		ponerAim(false)
		bMarcar.Text = "Marcar objetivo"
		return
	end
	if not activa then encender() end
	marcando = true
	menu.Visible = false
	bMarcar.Text = "Toca al objetivo..."
end)
bToma.Activated:Connect(function()
	if not raizDe(objetivo) then bToma.Text = "Marca primero" return end
	if not activa then encender() menu.Visible = true end
	ponerToma((toma + 1) % 11)
	if toma > 0 then
		ponerAim(false)
		tercera = false
		bVista.Text = "Vista: 1ra"
	end
end)

local function deslizar(barraUI, poner)
	local dedo
	local function mover(i)
		poner(math.clamp((i.Position.X - barraUI.AbsolutePosition.X) / barraUI.AbsoluteSize.X, 0, 1))
	end
	barraUI.InputBegan:Connect(function(i)
		if esToque(i) then dedo = i mover(i) end
	end)
	UIS.InputChanged:Connect(function(i)
		if mismoDedo(dedo, i) then mover(i) end
	end)
	UIS.InputEnded:Connect(function(i)
		if dedo and (i == dedo or i.UserInputType == Enum.UserInputType.MouseButton1) then dedo = nil end
	end)
end
deslizar(barraVel, function(t)
	velocidad = math.floor(5 + t * 195 + 0.5)
	relleno.Size = UDim2.fromScale(t, 1)
	textoVel.Text = "Velocidad: " .. velocidad
end)
deslizar(barraSen, function(t)
	local nivel = math.floor(1 + t * 9 + 0.5)
	GIRO = 0.0012 * nivel
	rellenoSen.Size = UDim2.fromScale(t, 1)
	textoSen.Text = "Sensibilidad: " .. nivel
end)

bQuitar.Activated:Connect(function()
	apagar()
	gui:Destroy()
	if marca then marca:Destroy() end
	sepia:Destroy()
	script:Destroy()
end)

local function mantener(b, poner)
	b.InputBegan:Connect(function(i) if esToque(i) then poner(1) end end)
	b.InputEnded:Connect(function(i) if esToque(i) then poner(0) end end)
end
mantener(bSubir, function(v) subir = v end)
mantener(bBajar, function(v) bajar = v end)
mantener(bMas, function(v) zoomDir = v end)
mantener(bMenos, function(v) zoomDir = -v end)
mantener(bIzq, function(v) rollDir = v end)
mantener(bDer, function(v) rollDir = -v end)

UIS.InputBegan:Connect(function(i, enInterfaz)
	if activa and not enInterfaz
		and (i.UserInputType ~= Enum.UserInputType.Touch or i.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.4)
		and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton2) then
		miradas[i.UserInputType == Enum.UserInputType.Touch and i or "raton"] = true
	end
end)
UIS.InputChanged:Connect(function(i)
	if not activa then return end
	if miradas[i] or (miradas.raton and i.UserInputType == Enum.UserInputType.MouseMovement) then
		if modoAngulo and tercera then
			verYaw -= i.Delta.X * GIRO
			verPitch = math.clamp(verPitch - i.Delta.Y * GIRO, -1.4, 1.4)
		elseif toma > 0 then
			offA -= i.Delta.X * GIRO
			offH = math.clamp(offH + i.Delta.Y * GIRO * 5, -3, 8)
		else
			yaw -= i.Delta.X * GIRO
			pitch = math.clamp(pitch - i.Delta.Y * GIRO, -1.4, 1.4)
		end
	end
end)
UIS.InputEnded:Connect(function(i)
	miradas[i] = nil
	if i.UserInputType == Enum.UserInputType.MouseButton2 then miradas.raton = nil end
end)

jugador.CharacterAdded:Connect(apagar)
---------------- PARTE 3 de 4: MENÚ EN PANTALLA COMPLETA (pegar debajo de la PARTE 2) ----------------
do
local GuiService = game:GetService("GuiService")
local FIJAS, TOTAL = 9, 10
local camaras, pantallas, personajes = {}, {}, {}
local enVivo, saliendo, guardado = nil, false, nil

gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 1000

local fondo = nuevo("Frame", gui, UDim2.new(), UDim2.fromScale(1, 1))
fondo.BackgroundColor3, fondo.Active, fondo.Visible, fondo.ZIndex = Color3.fromRGB(15, 15, 18), true, false, 20
local scroll = nuevo("ScrollingFrame", fondo, UDim2.fromOffset(0, 100), UDim2.new(1, 0, 1, -100))
scroll.BackgroundTransparency, scroll.ScrollBarThickness = 1, 10
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
local bX = redondo(nuevo("TextButton", fondo, UDim2.new(1, -64, 0, 52), UDim2.fromOffset(52, 42), "✕"))
bX.BackgroundColor3, bX.TextSize = Color3.fromRGB(180, 35, 35), 24
asa.Visible = false
menu.Parent, menu.BackgroundTransparency = scroll, 1

local function nuevoBoton(texto, color)
	local b = redondo(nuevo("TextButton", menu, UDim2.new(), UDim2.new(), texto))
	b.BackgroundColor3 = color
	return b
end
local VERDE, AZUL = Color3.fromRGB(35, 90, 70), Color3.fromRGB(40, 60, 110)
local bDejar, bRecoger = nuevoBoton("Dejar cámara 0/9", VERDE), nuevoBoton("Recoger todas", VERDE)
local bMonitor = nuevoBoton("📺 Ver cámaras ▼", VERDE)
local MODOS = { "Arriba", "Atrás", "Al frente", "Al lado" }
local bModos = {}
for i, nombre in ipairs(MODOS) do bModos[i] = nuevoBoton("Cam 10: " .. nombre, AZUL) end

local normales = { bActiva, bVista, bFiltro, bSuave, bDist, bCentrar, bMarcar, bToma, bAim, bDejar, bRecoger, bMonitor }
local inicioPantallas = 500

local function acomodar()
	local ancho = math.max(scroll.AbsoluteSize.X, 300)
	local cols = ancho >= 700 and 4 or 3
	local w = (ancho - 24) / cols
	local function poner(b, n, y, porFila, anchoCelda)
		b.Position = UDim2.fromOffset(12 + ((n - 1) % porFila) * anchoCelda, y + math.floor((n - 1) / porFila) * 62)
		b.Size = UDim2.fromOffset(anchoCelda - 8, 54)
		b.TextSize = 16
		b.TextWrapped = true
	end
	for n, b in ipairs(normales) do poner(b, n, 4, cols, w) end
	local y = 4 + math.ceil(#normales / cols) * 62
	for n, b in ipairs(bModos) do poner(b, n, y, 4, (ancho - 24) / 4) end
	y += 62
	local mitad = (ancho - 24) / 2
	barraVel.Position, barraVel.Size = UDim2.fromOffset(12, y), UDim2.fromOffset(mitad - 8, 48)
	barraSen.Position, barraSen.Size = UDim2.fromOffset(12 + mitad, y), UDim2.fromOffset(mitad - 8, 48)
	y += 62
	poner(bQuitar, 1, y, 1, ancho - 24)
	y += 70
	menu.Position, menu.Size = UDim2.new(), UDim2.fromOffset(ancho, y)
	inicioPantallas = y
	local h = math.floor((mitad - 8) * 9 / 16)
	for n, p in ipairs(pantallas) do
		p.marco.Position = UDim2.fromOffset(12 + ((n - 1) % 2) * mitad, y + math.floor((n - 1) / 2) * (h + 10))
		p.marco.Size = UDim2.fromOffset(mitad - 8, h)
	end
	scroll.CanvasSize = UDim2.fromOffset(0, y + math.ceil(TOTAL / 2) * (h + 10) + 20)
end

for _, b in ipairs({ barraVel, barraSen }) do
	b.InputBegan:Connect(function(i) if esToque(i) then scroll.ScrollingEnabled = false end end)
end
UIS.InputEnded:Connect(function(i) if esToque(i) then scroll.ScrollingEnabled = true end end)

local function ocultarRoblox()
	if guardado or saliendo then return end
	guardado = { tactil = GuiService.TouchControlsEnabled, core = {} }
	for _, tipo in ipairs(Enum.CoreGuiType:GetEnumItems()) do
		if tipo ~= Enum.CoreGuiType.All then
			pcall(function()
				guardado.core[tipo] = StarterGui:GetCoreGuiEnabled(tipo)
				StarterGui:SetCoreGuiEnabled(tipo, false)
			end)
		end
	end
	GuiService.TouchControlsEnabled = false
	pcall(function() StarterGui:SetCore("TopbarEnabled", false) end)
end
local function mostrarRoblox()
	if not guardado then return end
	for tipo, estaba in pairs(guardado.core) do
		pcall(function() StarterGui:SetCoreGuiEnabled(tipo, estaba) end)
	end
	GuiService.TouchControlsEnabled = guardado.tactil
	if not activa then pcall(function() StarterGui:SetCore("TopbarEnabled", true) end) end
	guardado = nil
end
bQuitar.MouseButton1Down:Connect(function()
	saliendo = true
	mostrarRoblox()
end)
local limpiarAntes, devolverAntes = limpiarPantalla, devolverPantalla
limpiarPantalla = function()
	mostrarRoblox()
	limpiarAntes()
end
devolverPantalla = function()
	devolverAntes()
	if menu.Visible or enVivo then ocultarRoblox() end
end

for n = 1, TOTAL do
	local m = redondo(nuevo("TextButton", scroll, UDim2.new(), UDim2.new(), ""))
	m.BackgroundColor3, m.AutoButtonColor = Color3.fromRGB(30, 30, 36), false
	local vista = nuevo("ViewportFrame", m, UDim2.new(), UDim2.fromScale(1, 1))
	vista.BackgroundColor3 = Color3.fromRGB(135, 190, 240)
	vista.Ambient, vista.LightColor = Color3.fromRGB(140, 140, 150), Color3.fromRGB(255, 245, 230)
	vista.LightDirection = Vector3.new(-0.5, -1, -0.3)
	vista.Visible = false
	local lente = Instance.new("Camera")
	lente.Parent, vista.CurrentCamera = vista, lente
	local nombre = nuevo("TextLabel", m, UDim2.new(), UDim2.fromOffset(150, 20), "CAM " .. n .. " vacía")
	nombre.BackgroundTransparency = 0.4
	pantallas[n] = { marco = m, vista = vista, lente = lente, nombre = nombre }
end

menu:GetPropertyChangedSignal("Visible"):Connect(function()
	task.defer(function()
		fondo.Visible = menu.Visible
		if menu.Visible then
			saliendo = false
			ocultarRoblox()
			acomodar()
		elseif not enVivo then
			mostrarRoblox()
		end
	end)
end)
bX.Activated:Connect(function() menu.Visible = false end)
bMonitor.Activated:Connect(function()
	scroll.CanvasPosition = Vector2.new(0, inicioPantallas - 6)
end)
---------------- PARTE 4 de 4: LAS 10 CÁMARAS (pegar debajo de la PARTE 3) ----------------
local RADIO, MAX_PIEZAS = 150, 400 -- más piezas = más detalle, pero más lag
local gente, actualizarBucle = {}, nil

local function contar()
	local c = 0
	for n = 1, FIJAS do if camaras[n] then c += 1 end end
	bDejar.Text = "Dejar cámara " .. c .. "/9"
end

local function colocar(lista, cf)
	for _, d in ipairs(lista) do
		d.p.CFrame = cf * (d.carrete and d.carrete[1] or d.offset)
	end
end

local function limpiar(copia)
	for _, x in ipairs(copia:GetDescendants()) do
		if x:IsA("LuaSourceContainer") or x:IsA("JointInstance") or x:IsA("WeldConstraint") or x:IsA("Sound") then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored = true
		elseif x:IsA("Humanoid") then
			x.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
end

local function copiarMapa(punto, mundo)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = gente
	local partes = workspace:GetPartBoundsInRadius(punto, RADIO, params)
	table.sort(partes, function(a, b)
		return (a.Position - punto).Magnitude - a.Size.Magnitude / 2 < (b.Position - punto).Magnitude - b.Size.Magnitude / 2
	end)
	local total = 0
	for _, p in ipairs(partes) do
		if total >= MAX_PIEZAS then break end
		if p.Transparency < 1 and not p:IsA("Terrain") then
			local antes = p.Archivable
			p.Archivable = true
			local copia = p:Clone()
			p.Archivable = antes
			for _, hijo in ipairs(copia:GetChildren()) do
				if not (hijo:IsA("DataModelMesh") or hijo:IsA("Decal") or hijo:IsA("SurfaceAppearance")) then hijo:Destroy() end
			end
			copia.Anchored = true
			copia.Parent = mundo
			total += 1
		end
	end
end

---------------- VER EN VIVO (cámaras 1-9 se pueden mover) ----------------
local vivo = nuevo("Frame", gui, UDim2.new(), UDim2.fromScale(1, 1))
vivo.BackgroundTransparency, vivo.Visible, vivo.ZIndex = 1, false, 30
local bVolver = redondo(nuevo("TextButton", vivo, UDim2.new(1, -112, 0, 56), UDim2.fromOffset(100, 40), "✕ Volver"))
local bSacar = redondo(nuevo("TextButton", vivo, UDim2.fromOffset(12, 56), UDim2.fromOffset(130, 40), "Quitar esta"))
bVolver.BackgroundColor3, bSacar.BackgroundColor3 = Color3.fromRGB(180, 35, 35), Color3.fromRGB(90, 35, 35)
local titulo = nuevo("TextLabel", vivo, UDim2.new(0.5, -60, 0, 62), UDim2.fromOffset(120, 28), "")
titulo.BackgroundTransparency = 0.4
local fovGuardado = 70

-- mandos para mover la cámara mientras la ves (al salir vuelve como estaba)
local mover = nuevo("Frame", vivo, UDim2.new(), UDim2.fromScale(1, 1))
mover.BackgroundTransparency = 1
local pulsados, dedoMirar = {}, nil
local librePos, libreYaw, librePitch = Vector3.zero, 0, 0
local function flecha(x, y, escalaX, texto, dir)
	local b = redondo(nuevo("TextButton", mover, UDim2.new(escalaX, x, 1, y), UDim2.fromOffset(58, 58), texto))
	b.BackgroundTransparency = 0.3
	b.InputBegan:Connect(function(i) if esToque(i) then pulsados[i] = dir end end)
end
flecha(84, -190, 0, "▲", Vector3.new(0, 0, -1))
flecha(84, -64 - 62, 0, "▼", Vector3.new(0, 0, 1))
flecha(20, -126, 0, "◀", Vector3.new(-1, 0, 0))
flecha(148, -126, 0, "▶", Vector3.new(1, 0, 0))
flecha(-78, -190, 1, "Subir", Vector3.new(0, 1, 0))
flecha(-78, -126, 1, "Bajar", Vector3.new(0, -1, 0))

UIS.InputBegan:Connect(function(i, enInterfaz)
	if enVivo and enVivo <= FIJAS and not enInterfaz and esToque(i) then dedoMirar = i end
end)
UIS.InputChanged:Connect(function(i)
	if mismoDedo(dedoMirar, i) then
		libreYaw -= i.Delta.X * GIRO
		librePitch = math.clamp(librePitch - i.Delta.Y * GIRO, -1.4, 1.4)
	end
end)
UIS.InputEnded:Connect(function(i)
	pulsados[i] = nil
	if i == dedoMirar or i.UserInputType == Enum.UserInputType.MouseButton1 then
		dedoMirar = nil
		for k in pairs(pulsados) do
			if k.UserInputType == Enum.UserInputType.MouseButton1 then pulsados[k] = nil end
		end
	end
end)

local function cerrarVivo(alMenu)
	if not enVivo then return end
	enVivo, vivo.Visible, abrir.Visible = nil, false, true
	pulsados, dedoMirar = {}, nil
	RunService:UnbindFromRenderStep("CineVivo")
	local cam = workspace.CurrentCamera
	cam.FieldOfView = fovGuardado
	cam.CameraType = Enum.CameraType.Custom
	if alMenu then menu.Visible = true else mostrarRoblox() end
	actualizarBucle()
end

local function verVivo(n)
	if not camaras[n] then return end
	apagar() -- la cámara de cine se apaga: menos procesos
	enVivo = n
	fovGuardado = workspace.CurrentCamera.FieldOfView
	menu.Visible, abrir.Visible, vivo.Visible = false, false, true
	bSacar.Visible, mover.Visible = n <= FIJAS, n <= FIJAS
	titulo.Text = "● CAM " .. n
	local inicio = camaras[n].cf
	librePos = inicio.Position
	librePitch, libreYaw = inicio:ToEulerAnglesYXZ()
	RunService:BindToRenderStep("CineVivo", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local c = camaras[enVivo]
		if not c then cerrarVivo(true) return end
		local cf = c.cf
		if enVivo <= FIJAS then
			local rot = CFrame.fromEulerAnglesYXZ(librePitch, libreYaw, 0)
			for _, dir in pairs(pulsados) do librePos += rot:VectorToWorldSpace(dir) * 20 * dt end
			cf = CFrame.new(librePos) * rot
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = cf * CFrame.new(0, 0, -2.3)
		cam.FieldOfView = 70
	end)
	actualizarBucle()
end

---------------- CREAR Y QUITAR ----------------
local function quitar(n)
	local c = camaras[n]
	if not c then return end
	c.modelo:Destroy()
	c.mundo:Destroy()
	camaras[n], personajes[n] = nil, nil
	local p = pantallas[n]
	p.vista.Visible, p.nombre.Text = false, "CAM " .. n .. " vacía"
	contar()
end

local function crear(n, cf)
	local modeloAntes, piezasAntes = modelo, piezas
	crearModelo()
	local c = { modelo = modelo, piezas = piezas, cf = cf, copiadoEn = cf.Position }
	modelo, piezas = modeloAntes, piezasAntes
	colocar(c.piezas, cf)
	c.mundo = Instance.new("WorldModel")
	c.mundo.Parent = pantallas[n].vista
	camaras[n], personajes[n] = c, {}
	pantallas[n].lente.CFrame = cf * CFrame.new(0, 0, -2.3)
	pantallas[n].vista.Visible, pantallas[n].nombre.Text = true, "● CAM " .. n
	return c
end

bDejar.Activated:Connect(function()
	local libre
	for n = 1, FIJAS do
		if not camaras[n] then libre = n break end
	end
	local char = jugador.Character
	local cabeza = char and char:FindFirstChild("Head")
	if not libre or not cabeza then return end
	local cf = (activa and piezas[1]) and piezas[1].p.CFrame or cabeza.CFrame * CFrame.new(0, 0.5, -3)
	menu.Visible = false
	crear(libre, cf)
	contar()
end)
bRecoger.Activated:Connect(function()
	for n = 1, FIJAS do quitar(n) end
end)
bVolver.Activated:Connect(function() cerrarVivo(true) end)
bSacar.Activated:Connect(function()
	local n = enVivo
	cerrarVivo(true)
	if n then quitar(n) end
end)
abrir.Activated:Connect(function() cerrarVivo(false) end)
for n, p in ipairs(pantallas) do
	p.marco.Activated:Connect(function() verVivo(n) end)
end

---------------- CÁMARA 10: PERSIGUE AL SELECCIONADO ----------------
local modo = 2
local function marcarModo(i)
	modo = i
	for n, b in ipairs(bModos) do
		b.BackgroundColor3 = n == i and Color3.fromRGB(60, 140, 230) or AZUL
	end
end
marcarModo(2)
for i, b in ipairs(bModos) do
	b.Activated:Connect(function()
		marcarModo(i)
		if not raizDe(objetivo) then b.Text = "Marca primero" return end
		b.Text = "Cam 10: " .. MODOS[i]
	end)
end

local centro10
local function perseguir(dt)
	if jugadorObjetivo and jugadorObjetivo.Character and not (objetivo and objetivo:IsDescendantOf(workspace)) then
		objetivo = jugadorObjetivo.Character
	end
	local blanco = raizDe(objetivo)
	if not blanco then
		if not objetivo and camaras[TOTAL] then quitar(TOTAL) centro10 = nil end
		return
	end
	local meta = blanco.Position + Vector3.new(0, 1, 0)
	local cuerpo = objetivo:FindFirstChild("HumanoidRootPart") or blanco
	local f = cuerpo.CFrame.LookVector * Vector3.new(1, 0, 1)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.zAxis
	local arriba = Vector3.yAxis
	local desde = {
		arriba * 14 - f * 2,
		-f * 10 + arriba * 3,
		f * 10 + arriba * 1.5,
		f:Cross(arriba) * 10 + arriba * 1.5,
	}
	local salto = not centro10 or (meta - centro10).Magnitude > 40
	centro10 = salto and meta or centro10:Lerp(meta, 1 - math.exp(-10 * dt))
	local pos = sinParedes(centro10, centro10 + desde[modo], objetivo)
	local c = camaras[TOTAL]
	if not c then
		c = crear(TOTAL, CFrame.lookAt(pos, centro10))
	end
	local rel = c.cf.Position - (c.centro or centro10)
	local suavePos = salto and pos or centro10 + rel:Lerp(pos - centro10, 1 - math.exp(-5 * dt))
	c.cf, c.centro = CFrame.lookAt(suavePos, centro10), centro10
	colocar(c.piezas, c.cf)
	pantallas[TOTAL].lente.CFrame = c.cf * CFrame.new(0, 0, -2.3)
	pantallas[TOTAL].nombre.Text = "● CAM 10 → " .. objetivo.Name
	if c.copiado and (suavePos - c.copiadoEn).Magnitude > 80 then
		c.copiado, c.copiadoEn = false, suavePos
		c.mundo:ClearAllChildren()
		personajes[TOTAL] = {}
	end
end

---------------- JUGADORES EN LAS PANTALLAS ----------------
local function actualizarGente(n, c, lista)
	local vistos = {}
	for _, m in ipairs(lista) do
		local r = raizDe(m)
		if r and (r.Position - c.cf.Position).Magnitude < RADIO then
			local d = personajes[n][m]
			local originales = {}
			for _, x in ipairs(m:GetDescendants()) do
				if x:IsA("BasePart") then table.insert(originales, x) end
			end
			if not d or d.cuantas ~= #originales then
				if d then d.copia:Destroy() end
				d = nil
				local antes = m.Archivable
				m.Archivable = true
				local copia = m:Clone()
				m.Archivable = antes
				if copia then
					local pares, clonadas = {}, {}
					for _, x in ipairs(copia:GetDescendants()) do
						if x:IsA("BasePart") then table.insert(clonadas, x) end
					end
					if #clonadas == #originales then
						for i, x in ipairs(originales) do pares[x] = clonadas[i] end
					end
					limpiar(copia)
					copia.Parent = c.mundo
					d = { copia = copia, pares = pares, cuantas = #originales }
				end
				personajes[n][m] = d
			end
			if d then
				for original, clon in pairs(d.pares) do clon.CFrame = original.CFrame end
				vistos[m] = true
			end
		end
	end
	for m, d in pairs(personajes[n]) do
		if not vistos[m] then
			d.copia:Destroy()
			personajes[n][m] = nil
		end
	end
end

local bucle
local reloj, relojLista = 0, 3
local function paso(dt)
	perseguir(dt)
	if not menu.Visible then return end
	reloj += dt
	relojLista += dt
	if relojLista >= 3 then
		relojLista = 0
		table.clear(gente)
		for _, h in ipairs(workspace:GetDescendants()) do
			if h:IsA("Humanoid") then table.insert(gente, h.Parent) end
		end
	end
	if reloj < 0.2 then return end
	reloj = 0
	local alto, yaCopio = gui.AbsoluteSize.Y, false
	for n, c in pairs(camaras) do -- solo trabajan las que se ven
		local m = pantallas[n].marco
		local seVe = m.AbsolutePosition.Y < alto and m.AbsolutePosition.Y + m.AbsoluteSize.Y > 0
		pantallas[n].vista.Visible = seVe
		if seVe then
			if not c.copiado and not yaCopio then -- un mapa a la vez, sin tirones
				c.copiado, yaCopio = true, true
				copiarMapa(c.cf.Position, c.mundo)
			end
			actualizarGente(n, c, gente)
		end
	end
end

-- con el menú cerrado no corre nada
function actualizarBucle()
	local hace_falta = menu.Visible or enVivo == TOTAL
	if hace_falta and not bucle then
		reloj, relojLista, centro10 = 0, 3, nil
		if camaras[TOTAL] then camaras[TOTAL].modelo.Parent = workspace end
		bucle = RunService.Heartbeat:Connect(paso)
	elseif not hace_falta and bucle then
		bucle:Disconnect()
		bucle = nil
		for n, copias in pairs(personajes) do
			for _, d in pairs(copias) do d.copia:Destroy() end
			personajes[n] = {}
		end
		if camaras[TOTAL] then camaras[TOTAL].modelo.Parent = nil end
		table.clear(gente)
	end
end
menu:GetPropertyChangedSignal("Visible"):Connect(function() task.defer(actualizarBucle) end)

gui.Destroying:Connect(function()
	mostrarRoblox()
	if bucle then bucle:Disconnect() end
	RunService:UnbindFromRenderStep("CineVivo")
	if enVivo then workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end
	for _, c in pairs(camaras) do c.modelo:Destroy() end
end)
---------------- PARTE 5: PESTAÑAS, GRABACIÓN Y ALMACÉN (pegar debajo de la PARTE 4) ----------------
;(function()
local MAX_SEG, PASO, REP = 60, 1 / 15, 99
local fotos, videos = {}, {}
local grabando, conexion, viendo = nil, nil, nil
local pestana, siguienteId = 1, 0
local ROJO, GRIS = Color3.fromRGB(180, 35, 35), Color3.fromRGB(35, 35, 42)
local MORADO = Color3.fromRGB(90, 55, 140)

local function btn(padre, pos, tam, texto, color)
	local b = redondo(nuevo("TextButton", padre, pos, tam, texto))
	b.BackgroundColor3, b.TextWrapped = color or GRIS, true
	return b
end

---------------- ESTILO FORMAL ----------------
local BLANCO, CLARO = Color3.fromRGB(12, 12, 12), Color3.fromRGB(28, 27, 25) -- BLANCO = letra sobre crema
local TEXTO, MARINO = Color3.fromRGB(236, 228, 206), Color3.fromRGB(226, 216, 190) -- MARINO = crema
local GRANATE = Color3.fromRGB(75, 72, 66)
local function estilo(b, fondoColor, letra)
	b.BackgroundColor3, b.TextColor3 = fondoColor or CLARO, letra or TEXTO
	b.TextWrapped, b.Font = true, Enum.Font.SpecialElite
	if not b:FindFirstChildOfClass("UIStroke") then
		local borde = Instance.new("UIStroke")
		borde.Color, borde.Thickness, borde.ApplyStrokeMode = Color3.fromRGB(150, 142, 122), 1.5, Enum.ApplyStrokeMode.Border
		borde.Parent = b
	end
end
fondo.BackgroundColor3, scroll.ScrollBarImageColor3 = Color3.fromRGB(9, 9, 9), MARINO
for _, x in ipairs({ 0, 1 }) do -- perforaciones de cinta de película
	for n = 0, 40 do
		local hueco = nuevo("Frame", fondo, UDim2.new(x, x == 0 and 2 or -8, 0, n * 26 + 6), UDim2.fromOffset(6, 12))
		hueco.BackgroundColor3 = Color3.fromRGB(190, 182, 160)
	end
end
estilo(bX, MARINO, BLANCO)
local marcaTitulo = nuevo("TextLabel", fondo, UDim2.fromOffset(16, 52), UDim2.new(1, -96, 0, 42), "Cámara de Cine")
marcaTitulo.BackgroundTransparency, marcaTitulo.TextColor3, marcaTitulo.TextSize = 1, MARINO, 28
marcaTitulo.Font, marcaTitulo.TextXAlignment = Enum.Font.Antique, Enum.TextXAlignment.Left
for _, b in ipairs({ bActiva, bVista, bFiltro, bSuave, bDist, bCentrar, bMarcar, bToma, bAim, bDejar, bRecoger }) do
	estilo(b)
end
estilo(bQuitar, GRANATE, BLANCO)
for _, par in ipairs({ { barraVel, relleno, textoVel }, { barraSen, rellenoSen, textoSen } }) do
	par[1].BackgroundColor3, par[2].BackgroundColor3 = CLARO, Color3.fromRGB(100, 94, 80)
	par[3].TextColor3 = TEXTO
end
marcarModo = function(i)
	modo = i
	for n, b in ipairs(bModos) do
		estilo(b, n == i and MARINO or CLARO, n == i and BLANCO or TEXTO)
	end
end
marcarModo(modo)

---------------- PESTAÑAS ----------------
local tabs = {}
for i, nombre in ipairs({ "Cámara", "Tomas", "Monitores", "Almacén", "Ajustes" }) do
	tabs[i] = btn(fondo, UDim2.new((i - 1) / 5, 3, 0, 100), UDim2.new(1 / 5, -6, 0, 40), nombre)
	tabs[i].TextSize = 13
end
scroll.Position, scroll.Size = UDim2.fromOffset(0, 148), UDim2.new(1, 0, 1, -148)

local bGrabar = btn(menu, UDim2.new(), UDim2.new(), "● Grabar todas")
local bFoto = btn(menu, UDim2.new(), UDim2.new(), "Foto de todas")
estilo(bGrabar, GRANATE, BLANCO)
estilo(bFoto, MARINO, BLANCO)

local titulos = {}
local function seccion(texto)
	local t = nuevo("TextLabel", menu, UDim2.new(), UDim2.new(), texto)
	t.BackgroundTransparency, t.TextColor3, t.Font = 1, MARINO, Enum.Font.Antique
	t.TextXAlignment, t.TextSize, t.TextWrapped = Enum.TextXAlignment.Left, 16, true
	table.insert(titulos, t)
	return t
end
local sControl, sObjetivo = seccion("Control de cámara"), seccion("Objetivo")
local sTomas, sFijas = seccion("Elige una toma"), seccion("Cámaras fijas")
local sDiez, sGrabar = seccion("Cámara 10 (persigue)"), seccion("Grabación")
local info, sImagen = seccion(""), seccion("Imagen y movimiento")
local sSalir = seccion("Salir")

local bTomas = {}
for n = 0, #TOMAS do
	local b = btn(menu, UDim2.new(), UDim2.new(), n == 0 and "Libre" or n .. ". " .. TOMAS[n])
	estilo(b)
	bTomas[#bTomas + 1] = b
	b.Activated:Connect(function()
		if n > 0 and not raizDe(objetivo) then sTomas.Text = "Primero marca un objetivo" return end
		if not activa then encender() end
		if not activa then return end
		sTomas.Text = "Elige una toma"
		ponerAim(false)
		ponerToma(n)
		if n > 0 then
			tercera = false
			bVista.Text = "Vista: 1ra"
		end
		menu.Visible = false
	end)
end

local elementos = {}
bMonitor.Visible, bToma.Visible = false, false

acomodar = function()
	local ancho = math.max(scroll.AbsoluteSize.X, 300)
	local mitad = (ancho - 24) / 2
	local y = 4
	for _, x in ipairs(menu:GetChildren()) do
		if x:IsA("GuiObject") then x.Visible = false end
	end
	local function fila(lista, cols, alto)
		local w = (ancho - 24) / cols
		for n, b in ipairs(lista) do
			b.Visible = true
			b.Position = UDim2.fromOffset(12 + ((n - 1) % cols) * w, y + math.floor((n - 1) / cols) * (alto + 8))
			b.Size = UDim2.fromOffset(w - 8, alto)
		end
		y += math.ceil(#lista / cols) * (alto + 8)
	end
	local function titulo(t)
		y += 6
		fila({ t }, 1, 26)
	end
	if pestana == 1 then
		titulo(sControl)
		fila({ bActiva, bVista, bAim }, 3, 56)
		titulo(sObjetivo)
		fila({ bMarcar }, 1, 56)
	elseif pestana == 2 then
		titulo(sObjetivo)
		fila({ bMarcar }, 1, 48)
		titulo(sTomas)
		fila(bTomas, 3, 50)
	elseif pestana == 3 then
		titulo(sFijas)
		fila({ bDejar, bRecoger }, 2, 48)
		titulo(sDiez)
		fila(bModos, 4, 44)
		titulo(sGrabar)
		fila({ bGrabar, bFoto }, 2, 48)
		y += 8
	elseif pestana == 4 then
		titulo(info)
		fila(elementos, 3, 64)
	else
		titulo(sImagen)
		fila({ bFiltro, bSuave, bDist, bCentrar }, 2, 50)
		fila({ barraVel, barraSen }, 2, 48)
		titulo(sSalir)
		fila({ bQuitar }, 1, 46)
	end
	local h = math.floor((mitad - 8) * 9 / 16)
	for n, p in ipairs(pantallas) do -- fuera de la vista si no es su pestaña
		p.marco.Visible = pestana == 3
		p.marco.Position = pestana == 3
			and UDim2.fromOffset(12 + ((n - 1) % 2) * mitad, y + math.floor((n - 1) / 2) * (h + 10))
			or UDim2.fromOffset(0, -5000)
		p.marco.Size = UDim2.fromOffset(mitad - 8, h)
	end
	menu.Position, menu.Size = UDim2.new(), UDim2.fromOffset(ancho, y)
	scroll.CanvasSize = UDim2.fromOffset(0, y + (pestana == 3 and 5 * (h + 10) or 0) + 20)
	for i, t in ipairs(tabs) do
		estilo(t, i == pestana and MARINO or CLARO, i == pestana and BLANCO or TEXTO)
	end
end

---------------- GRABAR ----------------
local parar, ver

local function personajes()
	local t = {}
	for _, h in ipairs(workspace:GetDescendants()) do
		if h:IsA("Humanoid") and not h:FindFirstAncestor("Repeticion") then table.insert(t, h.Parent) end
	end
	return t
end

local function copiarActor(m)
	local cambiados, todo = {}, m:GetDescendants()
	table.insert(todo, m)
	for _, x in ipairs(todo) do
		if not x.Archivable then
			x.Archivable = true
			table.insert(cambiados, x)
		end
		if x:IsA("BasePart") and not x:GetAttribute("gid") then
			siguienteId += 1
			x:SetAttribute("gid", siguienteId)
		end
	end
	local c = m:Clone()
	for _, x in ipairs(cambiados) do x.Archivable = false end
	for _, x in ipairs(c:GetDescendants()) do
		if x:IsA("LuaSourceContainer") or x:IsA("JointInstance") or x:IsA("WeldConstraint")
			or x:IsA("Constraint") or x:IsA("Sound") then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored, x.CanCollide, x.CanTouch, x.CanQuery = true, false, false, false
			x.LocalTransparencyModifier = 0
		elseif x:IsA("Humanoid") then
			x.RequiresNeck, x.BreakJointsOnDeath, x.EvaluateStateMachine = false, false, false
			x.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	return c
end

local function cuadro(toma)
	local f = { cams = {}, partes = {} }
	for n, c in pairs(camaras) do f.cams[n] = c.cf * CFrame.new(0, 0, -2.3) end
	if enVivo and camaras[enVivo] then f.cams[enVivo] = workspace.CurrentCamera.CFrame end
	for _, m in ipairs(toma.gente) do
		local r = m.Parent and m:FindFirstChild("HumanoidRootPart")
		local cerca = false
		for _, cf in pairs(f.cams) do
			if r and (r.Position - cf.Position).Magnitude < 250 then cerca = true break end
		end
		if cerca then
			if not toma.actores[m] then toma.actores[m] = copiarActor(m) end
			for _, x in ipairs(m:GetDescendants()) do
				local id = x:IsA("BasePart") and x:GetAttribute("gid")
				if id then f.partes[id] = x.CFrame end
			end
		end
	end
	table.insert(toma.cuadros, f)
end

local function nuevaToma()
	if not next(camaras) then
		bGrabar.Text = "Deja una cámara primero"
		return nil
	end
	return { gente = personajes(), actores = {}, cuadros = {} }
end

local flotante = btn(gui, UDim2.new(0.5, -70, 0, 56), UDim2.fromOffset(140, 36), "■ Parar", ROJO)
flotante.Visible, flotante.ZIndex = false, 50

---------------- BOTONES AL VER UNA CÁMARA ----------------
local vGrabar = btn(vivo, UDim2.new(0.5, -105, 0, 104), UDim2.fromOffset(100, 36), "● Grabar", ROJO)
local vFoto = btn(vivo, UDim2.new(0.5, 5, 0, 104), UDim2.fromOffset(100, 36), "📷 Foto", MORADO)

parar = function()
	if conexion then conexion:Disconnect() conexion = nil end
	if grabando and #grabando.cuadros > 1 then
		table.insert(videos, grabando)
		if #videos > 5 then table.remove(videos, 1) end
	end
	grabando, flotante.Visible = nil, false
	bGrabar.Text, vGrabar.Text = "● Grabar todas", "● Grabar"
end

local function alternar()
	if grabando then parar() return end
	grabando = nuevaToma()
	if not grabando then return end
	flotante.Visible, vGrabar.Text, bGrabar.Text = true, "■ Parar", "■ Parar"
	local reloj = PASO
	conexion = RunService.Heartbeat:Connect(function(dt)
		if camaras[TOTAL] and not menu.Visible and enVivo ~= TOTAL then perseguir(dt) end
		reloj += dt
		if reloj < PASO then return end
		reloj = math.min(reloj - PASO, PASO)
		cuadro(grabando)
		local seg = #grabando.cuadros * PASO
		flotante.Text = string.format("■ Parar %.0f s", seg)
		if seg >= MAX_SEG then parar() end
	end)
end

local function tomarFoto(boton)
	local foto = nuevaToma()
	if not foto then return end
	cuadro(foto)
	table.insert(fotos, foto)
	if #fotos > 15 then table.remove(fotos, 1) end
	local antes = boton.Text
	boton.Text = "✔ Guardada"
	task.delay(1, function() boton.Text = antes end)
end

---------------- VISOR CON FILTROS ----------------
local FILTROS = {
	{ "Cine 1928", Color3.fromRGB(250, 244, 230), -1, 0.35, 0 },
	{ "Normal", Color3.new(1, 1, 1), 0, 0, 0 },
	{ "Sepia", Color3.fromRGB(255, 232, 195), -0.6, 0.15, 0 },
	{ "Blanco y negro", Color3.new(1, 1, 1), -1, 0.2, 0 },
	{ "Noche", Color3.fromRGB(120, 150, 255), -0.3, 0.2, -0.2 },
	{ "Terror", Color3.fromRGB(255, 130, 130), -0.5, 0.4, -0.15 },
	{ "VHS", Color3.fromRGB(210, 255, 230), 0.4, -0.15, 0.05 },
}
local filtroActual = 1
local efecto = Instance.new("ColorCorrectionEffect")
efecto.Enabled, efecto.Parent = false, Lighting

local visor = nuevo("Frame", gui, UDim2.new(), UDim2.fromScale(1, 1))
visor.BackgroundTransparency, visor.Visible, visor.ZIndex = 1, false, 45
local bVolver2 = btn(visor, UDim2.new(1, -112, 0, 56), UDim2.fromOffset(100, 40), "✕ Volver", ROJO)
local bBorrar = btn(visor, UDim2.fromOffset(12, 56), UDim2.fromOffset(100, 40), "Borrar")
local bFil = btn(visor, UDim2.new(0.5, -165, 1, -60), UDim2.fromOffset(160, 44), "Filtro: Normal", MORADO)
local bLimpio = btn(visor, UDim2.new(0.5, 5, 1, -60), UDim2.fromOffset(160, 44), "👁 Visualizar", Color3.fromRGB(40, 90, 160))
local barraCams = nuevo("Frame", visor, UDim2.new(0, 8, 1, -108), UDim2.new(1, -16, 0, 40))
barraCams.BackgroundTransparency = 1
local orden = Instance.new("UIListLayout", barraCams)
orden.FillDirection, orden.Padding = Enum.FillDirection.Horizontal, UDim.new(0, 4)
orden.HorizontalAlignment, orden.SortOrder = Enum.HorizontalAlignment.Center, Enum.SortOrder.LayoutOrder
local tocar = btn(visor, UDim2.new(), UDim2.fromScale(1, 1), "")
tocar.BackgroundTransparency, tocar.Visible = 1, false

local function botones(si)
	for _, b in ipairs({ bVolver2, bBorrar, bFil, bLimpio, barraCams }) do b.Visible = si end
	tocar.Visible = not si
end

local function ponerFiltro(i)
	filtroActual = i
	local f = FILTROS[i]
	efecto.TintColor, efecto.Saturation, efecto.Contrast, efecto.Brightness = f[2], f[3], f[4], f[5]
	bFil.Text = "Filtro: " .. f[1]
end

local function cerrar()
	if not viendo then return end
	local v = viendo
	viendo = nil
	RunService:UnbindFromRenderStep("VerGrabacion")
	v.carpeta:Destroy()
	efecto.Enabled = false
	for x in pairs(v.ocultas) do
		if x.Parent then x.LocalTransparencyModifier = 0 end
	end
	for h, tipo in pairs(v.nombres) do
		if h.Parent then h.DisplayDistanceType = tipo end
	end
	for _, g in ipairs(v.guis) do g.Enabled = true end
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, v.fovAntes
	visor.Visible, abrir.Visible, enVivo = false, true, nil
	menu.Visible = true
end

ver = function(tabla, i)
	local toma = tabla[i]
	parar()
	apagar()
	local cam = workspace.CurrentCamera
	local v = { tabla = tabla, i = i, ocultas = {}, nombres = {}, actores = {}, guis = {}, fovAntes = cam.FieldOfView }
	v.carpeta = Instance.new("Folder")
	v.carpeta.Name = "Repeticion"
	for _, plantilla in pairs(toma.actores) do
		local c, partes = plantilla:Clone(), {}
		for _, x in ipairs(c:GetDescendants()) do
			if x:IsA("BasePart") then partes[x] = x:GetAttribute("gid") end
		end
		table.insert(v.actores, { modelo = c, partes = partes })
	end
	v.carpeta.Parent = workspace
	local reales = personajes()
	for _, m in ipairs(reales) do
		local h = m:FindFirstChildOfClass("Humanoid")
		if h then
			v.nombres[h] = h.DisplayDistanceType
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	for _, g in ipairs(jugador.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
			g.Enabled = false
			table.insert(v.guis, g)
		end
	end
	-- botones para cambiar de cámara
	for _, x in ipairs(barraCams:GetChildren()) do
		if x:IsA("TextButton") then x:Destroy() end
	end
	local elegida
	for n = 1, TOTAL do
		if toma.cuadros[1].cams[n] then
			elegida = elegida or n
			local b = btn(barraCams, UDim2.new(), UDim2.fromOffset(58, 40), "CAM " .. n)
			b.LayoutOrder = n
			b.Activated:Connect(function() elegida = n end)
		end
	end
	viendo, enVivo = v, REP
	menu.Visible, abrir.Visible, visor.Visible = false, false, true
	botones(true)
	ocultarRoblox()
	efecto.Enabled = true
	local reloj = 0
	RunService:BindToRenderStep("VerGrabacion", Enum.RenderPriority.Last.Value, function(dt)
		local total = #toma.cuadros
		reloj = (reloj + dt) % (total * PASO)
		local k = math.clamp(math.floor(reloj / PASO) + 1, 1, total)
		local a, b = toma.cuadros[k], toma.cuadros[math.min(k + 1, total)]
		local t = math.clamp(reloj / PASO - (k - 1), 0, 1)
		local ca = a.cams[elegida]
		if ca then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame, cam.FieldOfView = ca:Lerp(b.cams[elegida] or ca, t), 70
		end
		for _, actor in ipairs(v.actores) do
			local presente = false
			for parte, id in pairs(actor.partes) do
				local pa = a.partes[id]
				if pa then
					presente = true
					parte.CFrame = pa:Lerp(b.partes[id] or pa, t)
				end
			end
			actor.modelo.Parent = presente and v.carpeta or nil
		end
		for _, m in ipairs(reales) do
			for _, x in ipairs(m:GetDescendants()) do
				if x:IsA("BasePart") then
					x.LocalTransparencyModifier = 1
					v.ocultas[x] = true
				end
			end
		end
		if marca then marca.Enabled = false end
	end)
end

---------------- ALMACÉN ----------------
local function refrescar()
	for _, b in ipairs(elementos) do b:Destroy() end
	elementos = {}
	for i, t in ipairs(videos) do
		local b = btn(menu, UDim2.new(), UDim2.new(), string.format("▶ Video %d\n%.0f s", i, #t.cuadros * PASO), MARINO)
		b.TextColor3 = BLANCO
		b.Activated:Connect(function() ver(videos, i) end)
		table.insert(elementos, b)
	end
	for i in ipairs(fotos) do
		local b = btn(menu, UDim2.new(), UDim2.new(), "Foto " .. i, CLARO)
		b.TextColor3 = TEXTO
		b.Activated:Connect(function() ver(fotos, i) end)
		table.insert(elementos, b)
	end
	if pestana == 4 then task.defer(acomodar) end
	info.Text = #elementos == 0 and "Todavía no grabaste nada" or ("Videos: " .. #videos .. "   Fotos: " .. #fotos)
end

local function abrirPestana(i)
	pestana = i
	if i == 4 then refrescar() end
	scroll.CanvasPosition = Vector2.zero
	acomodar()
end
for i, t in ipairs(tabs) do t.Activated:Connect(function() abrirPestana(i) end) end
menu:GetPropertyChangedSignal("Visible"):Connect(function()
	if menu.Visible and pestana == 4 then refrescar() end
end)

bGrabar.Activated:Connect(function()
	alternar()
	if grabando then menu.Visible = false end -- se cierra para que actúes
end)
vGrabar.Activated:Connect(alternar)
flotante.Activated:Connect(parar)
bFoto.Activated:Connect(function() tomarFoto(bFoto) end)
vFoto.Activated:Connect(function() tomarFoto(vFoto) end)
bFil.Activated:Connect(function() ponerFiltro(filtroActual % #FILTROS + 1) end)
bLimpio.Activated:Connect(function() botones(false) end)
tocar.Activated:Connect(function() botones(true) end)
bVolver2.Activated:Connect(function()
	pestana = 4
	cerrar()
end)
bBorrar.Activated:Connect(function()
	if viendo then table.remove(viendo.tabla, viendo.i) end
	pestana = 4
	cerrar()
end)
gui.Destroying:Connect(function()
	parar()
	RunService:UnbindFromRenderStep("VerGrabacion")
	if viendo then
		viendo.carpeta:Destroy()
		for _, g in ipairs(viendo.guis) do g.Enabled = true end
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	efecto:Destroy()
end)
end)()
end
