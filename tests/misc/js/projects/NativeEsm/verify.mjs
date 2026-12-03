import assert from 'node:assert/strict';
import {readFileSync, readdirSync} from 'node:fs';

const files = readdirSync(new URL('./bin/', import.meta.url));
const modules = files.filter(file => /^main entry\.chunk-\d+\.mjs$/.test(file));
assert.ok(modules.length >= 3);
for (const file of ['main entry.mjs', ...modules]) {
	const code = readFileSync(new URL(`./bin/${file}`, import.meta.url), 'utf8');
	assert.doesNotMatch(code, /unusedMethodMustBeEliminated/);
	const map = JSON.parse(readFileSync(new URL(`./bin/${file}.map`, import.meta.url), 'utf8'));
	assert.equal(map.version, 3);
	assert.equal(map.file, file);
	assert.ok(map.mappings.length > 0);
}
await import('./bin/main entry.mjs');
