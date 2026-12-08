extends RefCounted
# Yol ağı (RoadNet; sahneden bağımsız saf hesap, headless test edilir): düğümler ve aralarındaki düz yollar. Arabanın
# yeri bir yol ve o yolun üstündeki oran t (0: ilk düğüm, 1: ikinci düğüm) ile tutulur: {"edge", "t", "point"}.
# nearest: bir noktaya en yakın yol noktası; route: iki yol noktası arasındaki en kısa yol (küçük grafta Dijkstra);
# advance: yol boyunca belli bir mesafe ilerler. Kapalı yollar (open[i] = false) kullanılmaz.

var nodes: Array[Vector2] = []
var edges: Array[Vector2i] = []
var open: Array[bool] = []


func setup(node_list: Array[Vector2], edge_list: Array[Vector2i], open_list: Array[bool] = []) -> void:
	nodes = node_list
	edges = edge_list
	open = open_list
	if open.size() != edges.size():
		open.resize(edges.size())
		open.fill(true)


func edge_length(i: int) -> float:
	return nodes[edges[i].x].distance_to(nodes[edges[i].y])


func point_on(i: int, t: float) -> Vector2:
	return nodes[edges[i].x].lerp(nodes[edges[i].y], t)


func at(i: int, t: float) -> Dictionary:
	return {"edge": i, "t": t, "point": point_on(i, t)}


## Düğümün yeri (düğüme bağlı açık yollardan birinin ucu)
func at_node(node: int) -> Dictionary:
	for i in edges.size():
		if open[i] and edges[i].x == node:
			return at(i, 0.0)
		if open[i] and edges[i].y == node:
			return at(i, 1.0)
	return {}


## Noktaya en yakın açık yol noktası
func nearest(p: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for i in edges.size():
		if not open[i]:
			continue
		var a := nodes[edges[i].x]
		var b := nodes[edges[i].y]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best_d:
			best_d = d
			best = at(i, t)
	return best


## from'dan to'ya en kısa yol: noktalar listesi [{"point", "edge"}]; ilk eleman from, her sonraki elemana giden parça
## o elemanın "edge" yolunun üstündedir. Ulaşılamazsa boş.
func route(from: Dictionary, to: Dictionary) -> Array:
	if from.is_empty() or to.is_empty():
		return []
	var start := [{"point": from["point"], "edge": from["edge"]}]
	if from["edge"] == to["edge"]:
		return start + [{"point": to["point"], "edge": to["edge"]}]
	# Dijkstra: from'un yolunun iki ucundan başlar
	var dist := {}
	var prev := {}
	var fe: Vector2i = edges[from["edge"]]
	var fl := edge_length(from["edge"])
	dist[fe.x] = from["t"] * fl
	dist[fe.y] = (1.0 - from["t"]) * fl
	prev[fe.x] = -1
	prev[fe.y] = -1
	var done := {}
	while true:
		var u := -1
		var best := INF
		for n: int in dist:
			if not done.has(n) and dist[n] < best:
				best = dist[n]
				u = n
		if u == -1:
			break
		done[u] = true
		for i in edges.size():
			if not open[i]:
				continue
			var e := edges[i]
			if e.x != u and e.y != u:
				continue
			var v := e.y if e.x == u else e.x
			var d: float = dist[u] + edge_length(i)
			if d < dist.get(v, INF):
				dist[v] = d
				prev[v] = u
	# to'nun yolunun hangi ucundan girilir
	var te: Vector2i = edges[to["edge"]]
	var tl := edge_length(to["edge"])
	var via_a: float = dist.get(te.x, INF) + to["t"] * tl
	var via_b: float = dist.get(te.y, INF) + (1.0 - to["t"]) * tl
	if via_a == INF and via_b == INF:
		return []
	var last: int = te.x if via_a <= via_b else te.y
	var chain: Array[int] = []
	var n := last
	while n != -1:
		chain.push_front(n)
		n = prev[n]
	var out := start
	var here: int = from["edge"]
	for k in chain.size():
		var node := chain[k]
		var edge := here if k == 0 else edge_between(chain[k - 1], node)
		out.append({"point": nodes[node], "edge": edge})
	out.append({"point": to["point"], "edge": to["edge"]})
	return out


func edge_between(a: int, b: int) -> int:
	for i in edges.size():
		if open[i] and ((edges[i].x == a and edges[i].y == b) or (edges[i].x == b and edges[i].y == a)):
			return i
	return -1


## Rota boyunca distance kadar ilerler; yeni yer (rotanın sonunu geçmez)
func advance(path: Array, distance: float) -> Dictionary:
	if path.is_empty():
		return {}
	var left := distance
	var p: Vector2 = path[0]["point"]
	for k in range(1, path.size()):
		var q: Vector2 = path[k]["point"]
		var seg := p.distance_to(q)
		if seg >= left:
			return locate(p.move_toward(q, left), path[k]["edge"])
		left -= seg
		p = q
	return locate(path[-1]["point"], path[-1]["edge"])


## Noktanın verilen yoldaki yeri
func locate(p: Vector2, edge: int) -> Dictionary:
	var a := nodes[edges[edge].x]
	var ab := nodes[edges[edge].y] - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return {"edge": edge, "t": t, "point": p}


static func length_of(path: Array) -> float:
	var total := 0.0
	for k in range(1, path.size()):
		total += (path[k - 1]["point"] as Vector2).distance_to(path[k]["point"])
	return total


## Başlangıç düğümünden ulaşılabilen düğümler (testler: her evin önü açık yoldan ulaşılabilir mi)
func reachable(start: int) -> Dictionary:
	var seen := {start: true}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var u: int = queue.pop_front()
		for i in edges.size():
			if not open[i]:
				continue
			var e := edges[i]
			if e.x == u or e.y == u:
				var v := e.y if e.x == u else e.x
				if not seen.has(v):
					seen[v] = true
					queue.append(v)
	return seen
