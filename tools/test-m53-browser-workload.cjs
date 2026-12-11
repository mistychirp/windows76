// Host-only DOM stand-in: validates fixture logic, not Firefox/Win7 execution.
'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const html = fs.readFileSync(path.join(__dirname, '../lab/m53-browser-workload.html'), 'utf8');
const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
assert.equal(scripts.length, 1);
class Element {
    constructor() { this.children = []; this.value = ''; this.textContent = ''; this.listeners = {}; }
    get firstChild() { return this.children[0]; }
    appendChild(child) { this.children.push(child); }
    removeChild(child) { this.children.splice(this.children.indexOf(child), 1); }
    addEventListener(name, callback) { this.listeners[name] = callback; }
    fire(name) { this.listeners[name].call(this); }
}
const nodes = Object.fromEntries(['rows', 'filter', 'run', 'notes', 'edit', 'result', 'environment'].map(id => [id, new Element()]));
vm.runInNewContext(scripts[0][1], {
    document: { getElementById: id => { assert.ok(nodes[id]); return nodes[id]; }, createElement: () => new Element() },
    navigator: { userAgent: 'host-test-only' }, window: { devicePixelRatio: 1.5 }
}, { timeout: 1000 });
assert.equal(nodes.rows.children.length, 4);
nodes.run.fire('click');
assert.equal(nodes.result.textContent, 'PASS: sum=500500 sorted=alpha,bravo,charlie,delta');
assert.deepEqual(nodes.rows.children.map(row => row.children[0].textContent), ['alpha', 'bravo', 'charlie', 'delta']);
nodes.filter.value = 'delta'; nodes.filter.fire('input');
assert.equal(nodes.rows.children.length, 1);
assert.equal(nodes.rows.children[0].children[0].textContent, 'delta');
nodes.filter.value = 'missing'; nodes.filter.fire('input');
assert.equal(nodes.rows.children.length, 0);
nodes.filter.value = ''; nodes.filter.fire('input');
assert.equal(nodes.rows.children.length, 4);
nodes.notes.value = 'café 日本語\nM53-SAVED'; nodes.notes.fire('input');
assert.equal(nodes.edit.textContent, 'Edit result: PASS');
nodes.notes.value = 'café 日本語'; nodes.notes.fire('input');
assert.equal(nodes.edit.textContent, 'Edit result: marker absent');
assert.ok(html.includes('M53-FIND-128'));
assert.ok(html.includes("connect-src 'none'"));
assert.ok(!/<(?:script|img|iframe|link)\b[^>]*(?:src|href)=/i.test(html));
console.log('PASS: workload logic, filter, edit, offline resource checks; real browser execution NOT RUN');
