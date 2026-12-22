extends RefCounted

# Cloth coordinates are measured along the unrolled textile. A shared bend
# around the mattress keeps the weave and the second blanket on the folds.
const RADIUS := 0.163
const HEAD := 0.55
const FOOT := -1.347
const THROW_WIDTH := 1.274
const THROW_ROWS := 36


static func _cloth_point(x: float, z: float, throw_layer: bool, arc := false) -> Vector3:
	var edge := Vector2(signf(x) * maxf(0.0, absf(x) - 0.814), minf(0.0, z + 0.965))
	var distance := edge.length()
	var angle := minf(distance / RADIUS, PI * 0.5)
	var fall := maxf(0.0, distance - PI * 0.5 * RADIUS)
	var ripple := 0.010 * sin(9.2*x - 6.0*z) * sin(7.0*z) + 0.006 * cos(15.0*z + 3.5*x)
	var gathers := sin(28.0*z + 1.4*sin(17.0*z) + x * 5.0) + 0.46 * sin(64.0*z + 7.0*x)
	ripple += 0.012 * smoothstep(0.46, 1.05, absf(x)) * gathers
	ripple += 0.012 * smoothstep(0.66, 1.13, -z) * sin(32.0*x + sin(12.0*x) + 5.0*z)
	ripple += 0.020 * exp(-pow((z - 0.315 - 0.042 * cos(5.0*x)) / 0.065, 2))
	ripple -= 0.127 * smoothstep(0.409, HEAD, z)
	if throw_layer:
		var ridge := z + 0.57 + 0.038 * sin(4.7*x) + 0.021 * cos(8.4*x)
		ripple += 0.022 + 0.030 * exp(-pow(ridge / 0.043, 2)) + 0.007 * sin(49.0*ridge)
		ripple += 0.006 * cos(17.0*x + 13.0*z) * sin(26.0*z)
	if arc:
		# Gather the foot at uneven intervals and let wrinkles fan across the top.
		var bias := x + 0.081*sin(3.6*x+0.7)*sin(4*z)+0.036*cos(9*x+2*z)
		var seam := z+1.334+0.051*sin(5.5*x)+0.058*x
		var tension := smoothstep(0.50,1.14,-z)
		ripple *= 0.78
		ripple += 0.019*sin(19*bias+4*z+1.8*sin(7*x))*tension
		ripple -= 0.014*pow(0.5+0.5*cos(68*bias+3*z),5)*tension
		ripple += 0.009*sin(45*bias+sin(9*z)*1.5+sin(x*37))*tension
		ripple += 0.018*exp(-pow((z-0.245+0.066*sin(x*3.5))/0.094,2))
		ripple += 0.011*exp(-pow(seam/0.035,2))-0.009*exp(-pow((seam+0.039)/0.018,2))
		ripple += 0.006*sin(76*z+sin(6*x)*2.3+sin(z*31))*smoothstep(0.55,1.2,absf(x))
		ripple += 0.014*sin(10*x+4*z)*sin(11*z+sin(8*x)) + 0.006*gathers*smoothstep(0.72,1.1,absf(x))
		if throw_layer:
			ripple += 0.031+0.014*sin(26*(z-x*0.22)+1.9*sin(5*x))+0.005*cos(52*z-11*x)
	if arc and not throw_layer:
		# A soft return under the mattress keeps the duvet hem from looking cut off.
		var rolled := smoothstep(0.435,0.535,distance)
		ripple = lerpf(ripple,0.32*ripple-0.028,rolled)
	var radius := RADIUS + ripple
	var projected := Vector2(x, z) - edge + edge.normalized() * (radius * sin(angle) + 0.074 * fall)
	var height := 0.741 - RADIUS + radius * cos(angle) - fall
	return Vector3(projected.x, height, projected.y)


static func _grid(vertices: PackedVector3Array, uv: PackedVector2Array, columns: int, close_ring := false) -> ArrayMesh:
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var rows := int(vertices.size() / float(columns))
	for row in range(rows):
		for col in range(columns):
			var i := row * columns + col
			var left := i - 1 if col > 0 else (i + columns - 1 if close_ring else i)
			var right := i + 1 if col < columns - 1 else (i - columns + 1 if close_ring else i)
			var previous := i - columns if row > 0 else i
			var next := i + columns if row < rows - 1 else i
			var along := vertices[right] - vertices[left]
			normals.append((vertices[next] - vertices[previous]).cross(along).normalized())
			if i != next and i != right:
				indices.append_array(PackedInt32Array([i, right, right + columns, i, right + columns, next]))
	if close_ring:
		for face in [0, rows - 1]:
			var start: int = face * columns
			var center := vertices.size()
			vertices.append(Vector3.UP * vertices[start].y)
			normals.append(Vector3.DOWN if face == 0 else Vector3.UP)
			uv.append(Vector2.ONE * 0.5)
			for col in range(columns):
				var a := start + col
				var b := start + (col + 1) % columns
				indices.append_array(PackedInt32Array([center, b, a] if face == 0 else [center, a, b]))
	return HavenGeometry._indexed_mesh(vertices, normals, uv, indices)


static func _throw_position(u: float, v: float, arc := false) -> Vector3:
	var x := u * THROW_WIDTH + 0.033 * sin(v * 6.9 + u)
	var z := -0.903 + 0.570 * v + 0.034 * sin(5.0*x + 0.6) - x * 0.031
	if arc:
		x = lerpf(-1.415,0.326,(u+1.0)*0.5)+0.026*sin(v*8.0+u)
		z = -1.19+0.62*v+x*0.214+0.061*sin(4.75*x+v)+0.026*sin(11*x+v*2)
	return _cloth_point(x, z, true, arc)


static func blanket(throw_layer: bool, arc := false) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var columns := 184 if arc else 96
	var rows := THROW_ROWS if throw_layer else 76
	if arc:
		rows *= 2
	for i in range(rows + 1):
		var v := float(i) / rows
		for j in range(columns + 1):
			var u := 2.0 * j / columns - 1.0
			if throw_layer:
				vertices.append(_throw_position(u, v, arc))
			else:
				var x := (1.34 if arc else 1.205) * u + 0.016 * sin(v * 10.0)
				var z := lerpf(-1.50 if arc else FOOT, HEAD, v) + 0.018 * sin(u * 10.5) * (1.0 - v)
				vertices.append(_cloth_point(x, z, false, arc))
			uv.append(Vector2(u * 0.5 + 0.5, v))
	return _grid(vertices, uv, columns + 1)


static func fringe(arc := false) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for side: float in [-1.0, 1.0]:
		for i in range(THROW_ROWS):
			var tip := _throw_position(side, float(i) / THROW_ROWS, arc)
			var length := (0.098 if arc else 0.059) + 0.012 * sin(i * 2.6)
			for j in range(4):
				var t := j / 3.0
				var p := tip + Vector3(side * (0.003 + 0.014 * t), -length * t, 0.010 * t * cos(i))
				if arc and side>0:
					p = _throw_position(side+t*0.068,float(i)/THROW_ROWS,arc)
					p.y -= t*0.024
					p.z += 0.006*sin(i*5.1)*t
				var start := vertices.size()
				for k in range(5):
					var angle := k * TAU / 5 + t * 1.7
					var normal := Vector3(cos(angle), 0, sin(angle))
					vertices.append(p + normal * (0.0043 - 0.0012 * t))
					normals.append(normal)
					uv.append(Vector2(float(k) / 5, t))
					if j < 3:
						var a := start + k
						var b := start + (k + 1) % 5
						indices.append_array(PackedInt32Array([a, a + 5, b, b, a + 5, b + 5]))
	return HavenGeometry._indexed_mesh(vertices, normals, uv, indices)


static func pillow(size: Vector3, phase: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	# Rounded face, pinched perimeter and a slightly twisted seam.
	var segments := 72
	for j in range(-9, 10):
		var t := absf(j / 10.0)
		var radius := cos(t * PI * 0.5)
		for i in range(segments):
			var a := TAU * i / segments
			var p := Vector2.from_angle(a)
			p /= pow(pow(absf(p.x), 7) + pow(absf(p.y), 7), 1.0 / 7.0)
			var gather := pow(0.5 + 0.5 * sin(a * 22.0 + phase + 1.4 * sin(7*a)), 3)
			var corner := pow(absf(p.x * p.y), 5)
			var r := radius * (1.0 + (0.145 * corner + 0.019 * sin(4*a + phase)) * radius * radius)
			var y := signf(j) * sin(t * PI * 0.5) * (1.0 - 0.40 * gather * exp(-pow((t-0.22)/0.15, 2)))
			y += radius * radius * (0.084 * sin(3*a + phase) + 0.13 * p.x * p.y)
			vertices.append(Vector3(p.x*r, y, p.y*r) * size * 0.5)
			uv.append(p * radius * 0.5 + Vector2.ONE * 0.5)
	return _grid(vertices, uv, segments, true)
