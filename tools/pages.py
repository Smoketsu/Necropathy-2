"""Prepare a Godot 4.3 Web export for Pages. Run from the project root with
python3 tools/pages.py build/web ../web
The two content-addressed parts fit under 12 MiB each on this release.
Copy only the generated index.html and new parts if the engine is unchanged.
"""
import hashlib
import json
from pathlib import Path
import sys

src, dest = map(Path, sys.argv[1:])
dest.mkdir(parents=True, exist_ok=True)
data = (src / 'index.pck').read_bytes()
chunk_size = 11 * 1024 * 1024
parts = []
for start in range(0, len(data), chunk_size):
    chunk = data[start:start + chunk_size]
    key = hashlib.sha256(chunk).hexdigest()[:16]
    name = f'cast-{key}.bin'
    (dest / name).write_bytes(chunk)
    parts.append([name, start, len(chunk)])

shell = (src / 'index.html').read_text()
a = shell.index('engine.startGame({')
b = shell.index('setStatusMode(\'hidden\');', a)
loader = """// Load the same export as one virtual file, with cache-safe part names.
		const parts = PARTS;
		const pack = new Uint8Array(GODOT_CONFIG.fileSizes['index.pck']);
		const progress = parts.map(() => 0);
		const wasmBytes = GODOT_CONFIG.fileSizes['index.wasm'];
		let wasmLoaded = 0;
		function report() {
			statusProgress.max = pack.length + wasmBytes;
			statusProgress.value = wasmLoaded + progress.reduce((a, b) => a + b, 0);
		}
		async function readPart([url, offset, size], i) {
			const response = await fetch(url);
			if (!response.ok) throw new Error('Could not load ' + url + '. Reload to retry.');
			const reader = response.body.getReader();
			while (true) {
				const {value, done} = await reader.read();
				if (done) break;
				if (progress[i] + value.length > size) throw new Error('Invalid game data. Reload to retry.');
				pack.set(value, offset + progress[i]);
				progress[i] += value.length;
				report();
			}
			if (progress[i] !== size) throw new Error('Incomplete download. Reload to retry.');
		}
		const game = new Engine({...GODOT_CONFIG, onProgress: current => {
			wasmLoaded = current;
			report();
		}});
		Promise.all([game.init('index'), ...parts.map(readPart)]).then(async () => {
			await game.preloadFile(pack.buffer, 'index.pck');
			await game.start({args: ['--main-pack', 'index.pck', ...GODOT_CONFIG.args]});
			"""
shell = (shell[:a] + loader.replace('PARTS', json.dumps(parts)) + shell[b:])
shell = shell.replace('const engine = new Engine(GODOT_CONFIG);', '')
shell = shell.replace('engine.installServiceWorker()', 'new Engine(GODOT_CONFIG).installServiceWorker()')
shell = shell.replace('}, displayFailureNotice);\n	}', '}).catch(displayFailureNotice);\n	}')
(dest / 'index.html').write_text(shell)
print(parts)
