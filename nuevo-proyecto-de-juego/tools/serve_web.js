// Servidor local mínimo para probar la página y la versión web.
// Uso (desde la carpeta del proyecto):  node tools/serve_web.js [puerto]
// Sirve la carpeta ../build/web  →  http://localhost:8086/
// Envía las cabeceras COOP/COEP por si en el futuro se exporta con hilos.
const http = require("http");
const fs = require("fs");
const path = require("path");

const root = path.resolve(__dirname, "..", "..", "build", "web");
const port = Number(process.argv[2] || process.env.PORT || 8086);
const types = {
	".html": "text/html; charset=utf-8", ".js": "text/javascript", ".wasm": "application/wasm",
	".pck": "application/octet-stream", ".png": "image/png", ".css": "text/css",
	".json": "application/json", ".zip": "application/zip", ".exe": "application/octet-stream",
	".ico": "image/x-icon", ".svg": "image/svg+xml", ".txt": "text/plain; charset=utf-8",
	".webm": "video/webm", ".mp4": "video/mp4", ".jpg": "image/jpeg", ".webp": "image/webp",
};

http.createServer((req, res) => {
	let rel = decodeURIComponent(req.url.split("?")[0]);
	if (rel.endsWith("/")) rel += "index.html";
	const file = path.join(root, rel);
	if (!file.startsWith(root)) { res.writeHead(403); return res.end(); }
	fs.stat(file, (err, st) => {
		if (err || !st.isFile()) { res.writeHead(404); return res.end("No encontrado"); }
		const headers = {
			"Content-Type": types[path.extname(file).toLowerCase()] || "application/octet-stream",
			"Accept-Ranges": "bytes",
			"Cross-Origin-Opener-Policy": "same-origin",
			"Cross-Origin-Embedder-Policy": "require-corp",
		};
		// Peticiones parciales (Range): necesarias para saltar a otro punto del vídeo.
		const m = /bytes=(\d*)-(\d*)/.exec(req.headers.range || "");
		if (m) {
			const start = m[1] ? Number(m[1]) : Math.max(st.size - Number(m[2]), 0);
			const end = m[1] && m[2] ? Math.min(Number(m[2]), st.size - 1) : st.size - 1;
			headers["Content-Range"] = `bytes ${start}-${end}/${st.size}`;
			headers["Content-Length"] = end - start + 1;
			res.writeHead(206, headers);
			return fs.createReadStream(file, { start, end }).pipe(res);
		}
		headers["Content-Length"] = st.size;
		res.writeHead(200, headers);
		fs.createReadStream(file).pipe(res);
	});
}).listen(port, () => console.log(`Sirviendo ${root} en http://localhost:${port}/`));
