// Añade la duración a un .webm grabado con MediaRecorder (que no la guarda).
// Sin duración, los navegadores no muestran bien la barra de progreso.
// Uso: node tools/fix_webm_duration.js <archivo.webm> <duración_en_segundos>
const fs = require("fs");

const [file, secondsArg] = process.argv.slice(2);
if (!file || !secondsArg) {
	console.error("Uso: node fix_webm_duration.js archivo.webm segundos");
	process.exit(1);
}
const buf = fs.readFileSync(file);

// Lee un entero de longitud variable (VINT) de EBML.
function vint(pos, keepMarker) {
	const first = buf[pos];
	let len = 1;
	while (len <= 8 && !(first & (0x80 >> (len - 1)))) len++;
	let value = keepMarker ? first : first & (0xff >> len);
	for (let i = 1; i < len; i++) value = value * 256 + buf[pos + i];
	const unknown = !keepMarker && value === Math.pow(2, 7 * len) - 1;
	return { len, value, unknown };
}

function encodeSize(n) {
	// Siempre 8 bytes: 0x01 + 7 bytes de valor.
	const out = Buffer.alloc(8);
	out[0] = 0x01;
	let v = n;
	for (let i = 7; i >= 1; i--) { out[i] = v % 256; v = Math.floor(v / 256); }
	return out;
}

const EBML = 0x1a45dfa3, SEGMENT = 0x18538067, INFO = 0x1549a966;
const TIMECODE_SCALE = 0x2ad7b1, DURATION = 0x4489;

let pos = 0;
const ebmlId = vint(pos, true); pos += ebmlId.len;
const ebmlSize = vint(pos); pos += ebmlSize.len + ebmlSize.value;
const segId = vint(pos, true);
if (ebmlId.value !== EBML || segId.value !== SEGMENT) throw new Error("No parece un archivo WebM");
const segSizePos = pos + segId.len;
const segSize = vint(segSizePos);
let p = segSizePos + segSize.len;

while (p < buf.length) {
	const id = vint(p, true);
	const size = vint(p + id.len);
	const dataStart = p + id.len + size.len;
	if (id.value === INFO) {
		// Buscar TimecodeScale (por defecto 1 ms) y si ya hay duración.
		let scale = 1000000, q = dataStart;
		const end = dataStart + size.value;
		while (q < end) {
			const cid = vint(q, true), csize = vint(q + cid.len);
			const cdata = q + cid.len + csize.len;
			if (cid.value === TIMECODE_SCALE) {
				scale = 0; for (let i = 0; i < csize.value; i++) scale = scale * 256 + buf[cdata + i];
			}
			if (cid.value === DURATION) { console.log("El archivo ya tiene duración."); process.exit(0); }
			q = cdata + csize.value;
		}
		const durationTicks = Number(secondsArg) * 1e9 / scale;
		const durEl = Buffer.alloc(11);
		durEl[0] = 0x44; durEl[1] = 0x89; durEl[2] = 0x88;  // ID Duration + tamaño 8
		durEl.writeDoubleBE(durationTicks, 3);
		const newInfo = Buffer.concat([
			buf.subarray(p, p + id.len),
			encodeSize(size.value + durEl.length),
			buf.subarray(dataStart, end),
			durEl,
		]);
		const growth = newInfo.length - (end - p);
		let head = buf.subarray(0, p);
		if (!segSize.unknown) {
			head = Buffer.from(head);
			encodeSize(segSize.value + growth).copy(head, segSizePos);  // solo si el tamaño ya era de 8 bytes
			if (segSize.len !== 8) throw new Error("Segmento con tamaño corto: no soportado");
		}
		fs.writeFileSync(file, Buffer.concat([head, newInfo, buf.subarray(end)]));
		console.log(`Duración añadida: ${secondsArg} s`);
		process.exit(0);
	}
	if (size.unknown) break;
	p = dataStart + size.value;
}
throw new Error("No se encontró la sección Info del WebM");
