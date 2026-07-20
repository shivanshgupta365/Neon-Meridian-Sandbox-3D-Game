import test from 'node:test';
import assert from 'node:assert/strict';
import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';

async function countGlbs(directory) {
  const entries = await readdir(directory, { withFileTypes: true });
  let count = 0;
  for (const entry of entries) {
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) count += await countGlbs(absolute);
    else if (entry.name.toLowerCase().endsWith('.glb')) count += 1;
  }
  return count;
}

test('every uploaded GLB has a documented role and city assignment', async () => {
  const root = process.cwd();
  const packNames = (await readdir(root, { withFileTypes: true }))
    .filter((entry) => entry.isDirectory() && entry.name.startsWith('kenney_'))
    .map((entry) => entry.name);
  let actualCount = 0;
  for (const packName of packNames) actualCount += await countGlbs(path.join(root, packName));
  const catalog = JSON.parse(await readFile(path.join(root, 'src/game/generated/AssetCatalog.generated.json'), 'utf8'));
  assert.equal(catalog.assetCount, actualCount);
  assert.ok(catalog.assets.every((entry) => entry.cityTags.length > 0));
  assert.ok(catalog.assets.every((entry) => entry.spawnRoles.length > 0));
});
