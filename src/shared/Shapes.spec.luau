--!strict
-- Pruebas de Shared/Shapes: las zonas con forma de los jefes en difícil.

local Shapes = require(script.Parent.Shapes)

return function(t: any)
	local expect = t.expect
	local origin = Vector3.zero
	local north = Vector3.new(0, 0, -1)

	t.test("el anillo no pega en el hueco ni afuera", function()
		expect.equal(Shapes.InRing(origin, 7, 30, Vector3.new(5, 0, 0), 0), false)
		expect.equal(Shapes.InRing(origin, 7, 30, Vector3.new(15, 0, 0), 0), true)
		expect.equal(Shapes.InRing(origin, 7, 30, Vector3.new(0, 0, 31), 0), false)
		-- La altura no cuenta.
		expect.equal(Shapes.InRing(origin, 7, 30, Vector3.new(15, 40, 0), 0), true)
		-- El borde del personaje toca el anillo desde el hueco.
		expect.equal(Shapes.InRing(origin, 7, 30, Vector3.new(6.5, 0, 0), 1), true)
	end)

	t.test("el cono de 180 grados es la media sala de adelante", function()
		expect.equal(Shapes.InCone(origin, north, 30, 180, Vector3.new(0, 0, -20), 0), true)
		expect.equal(Shapes.InCone(origin, north, 30, 180, Vector3.new(20, 0, -1), 0), true)
		expect.equal(Shapes.InCone(origin, north, 30, 180, Vector3.new(0, 0, 10), 0), false)
		expect.equal(Shapes.InCone(origin, north, 30, 180, Vector3.new(0, 0, -31), 0), false)
		-- Uno de 60 grados no llega al costado.
		expect.equal(Shapes.InCone(origin, north, 30, 60, Vector3.new(20, 0, -5), 0), false)
	end)

	t.test("las franjas dejan pasillos y la segunda tanda cae sobre ellos", function()
		local stripes = {
			Origin = origin,
			Direction = north,
			Count = 4,
			Width = 6,
			Lane = 6,
			Length = 60,
			Offset = 0,
		}
		local centers = Shapes.StripeCenters(stripes)
		expect.equal(#centers, 4)
		expect.equal(centers[1], -18)
		local side = Shapes.Side(north)
		local onBand = side * centers[2]
		local onLane = side * (centers[2] + 6)
		expect.equal(Shapes.InStripes(stripes, onBand, 0), true)
		expect.equal(Shapes.InStripes(stripes, onLane, 0), false)
		-- Fuera del largo no pega.
		expect.equal(Shapes.InStripes(stripes, onBand + north * 31, 0), false)
		local next = table.clone(stripes)
		next.Offset = Shapes.NextOffset(stripes)
		expect.equal(Shapes.InStripes(next, onLane, 0), true)
		expect.equal(Shapes.InStripes(next, onBand, 0), false)
	end)
end
