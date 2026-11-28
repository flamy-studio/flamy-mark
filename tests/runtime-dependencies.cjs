// SPDX-License-Identifier: MPL-2.0
// Run inside the app container, from /app, without npm.
const fs = require('node:fs');
const path = require('node:path');
const forbidden = new Set(['mocha', 'nodemon', 'rimraf', 'chai', 'supertest',
  'cross-env', 'concurrently', 'clean-css-cli']);
const seen = new Set();
function inspect(dir) {
  if (!fs.existsSync(dir)) return;
  const real = fs.realpathSync(dir);
  if (seen.has(real)) return;
  seen.add(real);
  for (const entry of fs.readdirSync(dir, {withFileTypes: true})) {
    if (!entry.isDirectory() || entry.name.startsWith('.')) continue;
    const location = path.join(dir, entry.name);
    if (entry.name.startsWith('@')) { inspect(location); continue; }
    const manifest = path.join(location, 'package.json');
    if (!fs.existsSync(manifest)) continue;
    const {name, version} = JSON.parse(fs.readFileSync(manifest, 'utf8'));
    if (forbidden.has(name)) {
      console.error('Unexpected development package:', name, location);
      process.exitCode = 1;
    }
    if (name === 'glob' || name === 'minimatch') console.log(`${name}@${version} ${location}`);
    inspect(path.join(location, 'node_modules'));
  }
}
const root = path.resolve('node_modules');
if (!fs.existsSync(root)) throw new Error('Missing application dependencies');
inspect(root);
for (const location of ['/usr/local/lib/node_modules/npm', '/usr/local/lib/node_modules/corepack']) {
  if (fs.existsSync(location)) {
    console.error('Unexpected global package manager:', location);
    process.exitCode = 1;
  }
}
if (!process.exitCode) console.log('Runtime dependency isolation PASS');
